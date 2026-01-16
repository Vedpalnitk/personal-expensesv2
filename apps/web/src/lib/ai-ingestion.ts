import { z } from "zod";
import { Buffer } from "node:buffer";
import { PDFParse } from "pdf-parse";
import path from "node:path";
import { Prisma, Currency, ExpenseType, AccountTransactionType } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { ensureMetadataBootstrap, createMetadataCategory } from "@/lib/metadata";
import { requireActiveFolio } from "@/lib/folio";
import { getOrCreateUserSettings } from "@/lib/settings";

const MODEL_PRIMARY = process.env.AI_MODEL_PRIMARY?.trim() ?? "";
const MODEL_FALLBACK = process.env.AI_MODEL_FALLBACK?.trim() ?? "";
const PROVIDER_BASE_URL = process.env.AI_PROVIDER_BASE_URL ?? "https://api.anthropic.com";
const PROVIDER_FALLBACK_BASE_URL =
  process.env.AI_PROVIDER_FALLBACK_BASE_URL ?? process.env.AI_PROVIDER_BASE_URL ?? PROVIDER_BASE_URL;

export const ingestionPayloadSchema = z.object({
  sourceType: z.enum(["pdf", "csv", "ofx", "text"]),
  content: z.string().min(1, "content is required"),
  accountHint: z.string().trim().optional(),
  currency: z.nativeEnum(Currency).optional(),
  dryRun: z.boolean().default(true),
});

export type BankStatementIngestionRequest = z.infer<typeof ingestionPayloadSchema>;

export type ParsedStatement = {
  accountName?: string | null;
  accountNumber?: string | null;
  currency?: Currency;
  transactions: ParsedTransaction[];
};

export type ParsedTransaction = {
  date: string;
  description: string;
  amount: number;
  reference?: string | null;
  currency?: Currency;
};

export type ClassifiedTransaction = ParsedTransaction & {
  category: "INCOME" | "INVESTMENT" | "EXPENSE";
  categoryName: string;
  tags?: string[];
  notes?: string;
  accountId?: string | null;
  confidence: number;
};

export type IngestionSummary = {
  accountId: string | null;
  createdCount: number;
  dryRun: boolean;
  model: string;
  warnings: string[];
};

type ClassificationResult = {
  items: ClassifiedTransaction[];
  warnings: string[];
  modelUsed: string;
};

const classificationSchema = z.object({
  date: z.string(),
  description: z.string(),
  amount: z.number(),
  reference: z.string().optional(),
  currency: z.nativeEnum(Currency).optional(),
  category: z.enum(["INCOME", "INVESTMENT", "EXPENSE"]),
  categoryName: z.string().min(1),
  tags: z.array(z.string()).optional(),
  notes: z.string().optional(),
  accountId: z.string().nullable().optional(),
  confidence: z.number().min(0).max(1),
});

/**
 * Main orchestrator for the AI ingestion pipeline:
 * parse → map account → classify → persist.
 * The heavy-lift LLM call is abstracted so we can swap providers.
 */
export async function ingestBankStatement(
  payload: BankStatementIngestionRequest,
  userId?: string,
  folioId?: string,
): Promise<IngestionSummary> {
  let resolvedUserId = userId ?? null;
  let resolvedFolioId = folioId ?? null;
  if (!resolvedUserId || !resolvedFolioId) {
    const { user, active } = await requireActiveFolio();
    resolvedUserId = user.id;
    resolvedFolioId = active.folioId;
  }
  if (!resolvedUserId || !resolvedFolioId) {
    throw new Error("Missing folio context for ingestion");
  }
  await ensureMetadataBootstrap(resolvedUserId, resolvedFolioId);
  const userSettings = await getOrCreateUserSettings(resolvedUserId);

  const parsed = await parseStatement(payload, userSettings.primaryCurrency);
  const account = await mapAccountForStatement(parsed, resolvedUserId, resolvedFolioId, payload.accountHint);
  const classification = await classifyTransactionsWithLlm(parsed.transactions, {
    currency: payload.currency ?? parsed.currency ?? userSettings.primaryCurrency,
    accountId: account?.id ?? null,
  });
  const classified = classification.items;

  const warnings: string[] = [...classification.warnings];
  if (!classified.length) {
    warnings.push("No transactions detected in the statement content.");
  }

  if (payload.dryRun) {
    return {
      accountId: account?.id ?? null,
      createdCount: 0,
      dryRun: true,
      model: classification.modelUsed ?? MODEL_PRIMARY,
      warnings,
    };
  }

  const { createdCount, warnings: persistWarnings } = await persistClassifiedTransactions(
    classified,
    resolvedUserId,
    resolvedFolioId,
    account?.id ?? null,
    payload.currency ?? parsed.currency ?? userSettings.primaryCurrency,
  );
  warnings.push(...persistWarnings);

  return {
    accountId: account?.id ?? null,
    createdCount,
    dryRun: false,
    model: classification.modelUsed ?? MODEL_PRIMARY,
    warnings,
  };
}

function safeDate(value: string) {
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
}

async function parseStatement(payload: BankStatementIngestionRequest, defaultCurrency: Currency): Promise<ParsedStatement> {
  const currency = payload.currency ?? defaultCurrency;

  if (payload.sourceType === "csv" || payload.sourceType === "text") {
    const lines = payload.content.split(/\r?\n/).map((line) => line.trim());
    return {
      accountName: payload.accountHint,
      transactions: parseLinesToTransactions(lines, currency),
      currency,
    };
  }

  if (payload.sourceType === "pdf") {
    try {
      const pdfBuffer = decodePdfContent(payload.content);
      const pdfText = await extractTextFromPdf(pdfBuffer);
      const parsedPdf = parsePdfStatement(pdfText, currency);
      return {
        accountName: parsedPdf.accountName ?? payload.accountHint,
        accountNumber: parsedPdf.accountNumber,
        transactions: parsedPdf.transactions,
        currency: parsedPdf.currency ?? currency,
      };
    } catch (error) {
      console.error("Failed to parse PDF statement", error);
      return { accountName: payload.accountHint, transactions: [], currency };
    }
  }

  // OFX and other formats: treat content as plain text lines for now.
  const lines = payload.content.split(/\r?\n/).map((line) => line.trim());
  return {
    accountName: payload.accountHint,
    transactions: parseLinesToTransactions(lines, currency),
    currency,
  };
}

async function mapAccountForStatement(
  statement: ParsedStatement,
  userId: string,
  folioId: string,
  accountHint?: string,
) {
  const orFilters: Array<{ name: string }> = [];
  if (accountHint) orFilters.push({ name: accountHint });
  if (statement.accountName) orFilters.push({ name: statement.accountName });

  const account = await prisma.userAccount.findFirst({
    where: {
      folioId,
      ...(orFilters.length ? { OR: orFilters } : {}),
    },
  });
  return account;
}

async function classifyTransactionsWithLlm(
  transactions: ParsedTransaction[],
  options: { currency?: Currency; accountId?: string | null },
): Promise<ClassificationResult> {
  const warnings: string[] = [];
  if (!transactions.length) return { items: [], warnings, modelUsed: MODEL_PRIMARY };

  const apiKey = process.env.AI_API_KEY ?? process.env.ANTHROPIC_API_KEY ?? process.env.OPENAI_API_KEY;
  console.debug("ingestion: models", {
    primary: MODEL_PRIMARY || "(unset)",
    fallback: MODEL_FALLBACK || "(unset)",
    baseUrl: PROVIDER_BASE_URL,
    fallbackBaseUrl: PROVIDER_FALLBACK_BASE_URL,
  });
  const defaultCurrency = options.currency;
  const defaultAccountId = options.accountId ?? null;
  const chunks = chunkTransactions(transactions, 10);

  if (!apiKey) {
    warnings.push("LLM disabled: missing AI_API_KEY; used heuristic classifier.");
    const heuristic = transactions.map((transaction) =>
      classificationSchema.parse({
        ...transaction,
        category: inferCategory(transaction),
        categoryName: inferCategoryName(transaction),
        tags: [],
        notes: "LLM unavailable; heuristic classification applied",
        accountId: defaultAccountId,
        currency: transaction.currency ?? defaultCurrency,
        confidence: 0.4,
      }),
    );
    return { items: heuristic, warnings, modelUsed: "heuristic" };
  }

  const all: ClassifiedTransaction[] = [];
  let modelUsed = MODEL_PRIMARY || "(unset)";

  for (const chunk of chunks) {
    if (MODEL_PRIMARY) {
      try {
        const llmResult = await classifyChunkWithModel(chunk, {
          apiKey,
          model: MODEL_PRIMARY,
          baseUrl: PROVIDER_BASE_URL,
          defaultCurrency,
          defaultAccountId,
        });
        all.push(...llmResult);
        modelUsed = MODEL_PRIMARY;
        continue;
      } catch (primaryError) {
        warnings.push(`Primary model ${MODEL_PRIMARY} failed; ${getErrorMessage(primaryError)}. Trying fallback.`);
      }
    } else {
      warnings.push("Primary model not set; skipping to fallback/heuristic.");
    }

    if (MODEL_FALLBACK) {
      try {
        const fallbackResult = await classifyChunkWithModel(chunk, {
          apiKey,
          model: MODEL_FALLBACK,
          baseUrl: PROVIDER_FALLBACK_BASE_URL,
          defaultCurrency,
          defaultAccountId,
        });
        all.push(...fallbackResult);
        modelUsed = MODEL_FALLBACK;
        continue;
      } catch (fallbackError) {
        warnings.push(
          `Fallback model ${MODEL_FALLBACK} failed; using heuristic for this chunk. (${getErrorMessage(fallbackError)})`,
        );
      }
    } else {
      warnings.push("Fallback model not set; using heuristic for this chunk.");
    }

    const heuristic = chunk.map((transaction) =>
      classificationSchema.parse({
        ...transaction,
        category: inferCategory(transaction),
        categoryName: inferCategoryName(transaction),
        tags: [],
        notes: "LLM unavailable; heuristic classification applied",
        accountId: defaultAccountId,
        currency: transaction.currency ?? defaultCurrency,
        confidence: 0.35,
      }),
    );
    all.push(...heuristic);
  }

  return { items: all.map((item) => classificationSchema.parse(item)), warnings, modelUsed };
}

function inferCategory(transaction: ParsedTransaction): ClassifiedTransaction["category"] {
  const text = `${transaction.description} ${transaction.reference ?? ""}`.toLowerCase();
  const isInvestment = ["sip", "mf", "equity", "stock", "demat", "portfolio"].some((token) =>
    text.includes(token),
  );
  if (isInvestment) return "INVESTMENT";
  return transaction.amount >= 0 ? "INCOME" : "EXPENSE";
}

function inferCategoryName(transaction: ParsedTransaction) {
  const text = `${transaction.description} ${transaction.reference ?? ""}`.toLowerCase();
  if (text.includes("salary") || text.includes("payroll") || transaction.amount > 0) return "Salary";
  if (text.includes("grocery") || text.includes("market")) return "Groceries";
  if (text.includes("rent")) return "Rent";
  if (text.includes("emi") || text.includes("loan")) return "Loan Payment";
  if (text.includes("sip") || text.includes("mf") || text.includes("fund")) return "Mutual Fund";
  return "General";
}

async function classifyChunkWithModel(
  transactions: ParsedTransaction[],
  params: {
    apiKey: string;
    model: string;
    baseUrl: string;
    defaultCurrency?: Currency;
    defaultAccountId?: string | null;
  },
): Promise<ClassifiedTransaction[]> {
  const prompt = buildClassificationPrompt(transactions, params.defaultCurrency, params.defaultAccountId);
  const resolvedModel = resolveModelName(params.model);
  const isAnthropic =
    params.baseUrl.includes("anthropic") || resolvedModel.toLowerCase().includes("claude");

  if (isAnthropic) {
    console.debug("ingestion: using anthropic", resolvedModel);
    const makeBody = (useJsonFormat: boolean) =>
      JSON.stringify({
        model: resolvedModel,
        max_tokens: 1024,
        temperature: 0,
        ...(useJsonFormat ? { response_format: { type: "json_object" } } : {}),
        system:
          "You are a strict JSON generator. Respond ONLY with a JSON array, no prose, no Markdown. " +
          "Each item: { date: string(ISO), description: string, amount: number, reference?: string, currency?: string, " +
          'category: "INCOME"|"EXPENSE"|"INVESTMENT", categoryName: string, tags?: string[], notes?: string, ' +
          "accountId?: string|null, confidence: number }. Preserve the signed amount exactly. " +
          "Do not wrap the JSON in code fences. Do not include any keys other than the array items.",
        messages: [
          {
            role: "user",
            content: [{ type: "text", text: prompt }],
          },
        ],
      });

    let lastError: unknown;
    for (const useJsonFormat of [true, false]) {
      try {
        const response = await fetch(`${params.baseUrl.replace(/\/$/, "")}/v1/messages`, {
          method: "POST",
          headers: {
            "content-type": "application/json",
            "x-api-key": params.apiKey,
            "anthropic-version": "2023-06-01",
          },
          body: makeBody(useJsonFormat),
        });

        if (!response.ok) {
          const errorText = await response.text().catch(() => response.statusText);
          const isFormatError =
            response.status === 400 && /response_format/i.test(errorText ?? "") && useJsonFormat;
          if (isFormatError) {
            lastError = new Error(`Anthropic JSON format unsupported: ${errorText}`);
            continue; // retry without response_format
          }
          throw new Error(`Anthropic API ${response.status}: ${errorText}`);
        }

        const json = await response.json();
        const text = json?.content?.[0]?.text;
        if (!text || typeof text !== "string") throw new Error("Anthropic response missing text content");
        const parsed = parseLlmJson(text);
        return normalizeClassifications(parsed, params.defaultCurrency, params.defaultAccountId);
      } catch (error) {
        lastError = error;
        if (!useJsonFormat) throw error;
      }
    }
    throw lastError;
  }

  // Assume OpenAI-compatible chat/completions API
  console.debug("ingestion: using openai-compatible", resolvedModel);
  const response = await fetch(`${params.baseUrl.replace(/\/$/, "")}/v1/chat/completions`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      authorization: `Bearer ${params.apiKey}`,
    },
    body: JSON.stringify({
      model: resolvedModel,
      temperature: 0,
      messages: [
        {
          role: "system",
          content:
            "You are a strict JSON generator. Respond ONLY with a JSON array, no prose, no Markdown. " +
            "Each item: { date: string(ISO), description: string, amount: number, reference?: string, currency?: string, " +
            'category: "INCOME"|"EXPENSE"|"INVESTMENT", categoryName: string, tags?: string[], notes?: string, ' +
            "accountId?: string|null, confidence: number }. Preserve the signed amount exactly. " +
            "Do not wrap the JSON in code fences. Do not include any keys other than the array items.",
        },
        { role: "user", content: prompt },
      ],
    }),
  });
  if (!response.ok) {
    const errorText = await response.text().catch(() => response.statusText);
    throw new Error(`OpenAI API ${response.status}: ${errorText}`);
  }
  const json = await response.json();
  const content = json?.choices?.[0]?.message?.content;
  if (!content || typeof content !== "string") throw new Error("OpenAI response missing message content");
  const parsed = parseLlmJson(content);
  return normalizeClassifications(parsed, params.defaultCurrency, params.defaultAccountId);
}

function buildClassificationPrompt(
  transactions: ParsedTransaction[],
  currency?: Currency,
  accountId?: string | null,
): string {
  const instruction = [
    "Return ONLY a JSON array (no prose, no markdown, no leading/trailing text) where each item is:",
    "{ date: string(ISO), description: string, amount: number, reference?: string, currency?: string,",
    '  category: "INCOME"|"EXPENSE"|"INVESTMENT", categoryName: string, tags?: string[], notes?: string,',
    "  accountId?: string|null, confidence: number }",
    `Default currency to "${currency ?? "INR"}" if missing.`,
    accountId ? `Use accountId "${accountId}" for every item unless the data implies otherwise.` : "If accountId is missing, set it to null.",
    "Preserve the signed amount exactly; do not change signs.",
    "Do not include any other keys. Do not wrap in code fences. Do not add explanations.",
  ].join(" ");

  return `${instruction}\nTransactions:\n${JSON.stringify(transactions, null, 2)}`;
}

function parseLlmJson(raw: string): unknown {
  const trimmed = raw.trim();
  const candidates: string[] = [];

  if (trimmed.startsWith("```")) {
    const withoutFence = trimmed.replace(/```json|```/g, "").trim();
    candidates.push(withoutFence);
  }

  candidates.push(trimmed);

  const arrayMatch = trimmed.match(/\[[\s\S]*\]/);
  if (arrayMatch) candidates.push(arrayMatch[0]);

  const extracted = extractFirstJsonArray(trimmed);
  if (extracted) candidates.push(extracted);

  for (const candidate of candidates) {
    try {
      return JSON.parse(sanitizeJson(candidate));
    } catch {
      // try next candidate
    }
  }

  const repaired = repairLooseJson(trimmed);
  if (repaired) {
    return JSON.parse(repaired);
  }

  throw new Error("LLM response was not valid JSON");
}

function extractFirstJsonArray(text: string): string | null {
  const start = text.indexOf("[");
  if (start === -1) return null;
  let depth = 0;
  for (let i = start; i < text.length; i += 1) {
    const char = text[i];
    if (char === "[") depth += 1;
    if (char === "]") {
      depth -= 1;
      if (depth === 0) {
        return text.slice(start, i + 1);
      }
    }
  }
  return null;
}

function sanitizeJson(text: string): string {
  // Remove trailing commas before object/array closure
  return normalizeSmartQuotes(text).replace(/,\s*([}\]])/g, "$1");
}

function normalizeSmartQuotes(text: string) {
  return text.replace(/[“”]/g, '"').replace(/[‘’]/g, "'");
}

function repairLooseJson(text: string): string | null {
  const start = text.indexOf("[");
  const end = text.lastIndexOf("]");
  if (start === -1 || end === -1 || end <= start) return null;
  const slice = text.slice(start, end + 1);
  try {
    return sanitizeJson(slice);
  } catch {
    return null;
  }
}

function normalizeClassifications(
  parsed: unknown,
  defaultCurrency?: Currency,
  defaultAccountId?: string | null,
): ClassifiedTransaction[] {
  const itemsArray = Array.isArray(parsed)
    ? parsed
    : Array.isArray((parsed as { transactions?: unknown })?.transactions)
      ? ((parsed as { transactions?: unknown }).transactions as unknown[])
      : [];

  return itemsArray.map((item) =>
    classificationSchema.parse({
      ...item,
      currency: (item as ClassifiedTransaction)?.currency ?? defaultCurrency,
      accountId:
        (item as ClassifiedTransaction)?.accountId === undefined
          ? defaultAccountId ?? null
          : (item as ClassifiedTransaction).accountId,
      confidence: (item as ClassifiedTransaction)?.confidence ?? 0.65,
    }),
  );
}

function chunkTransactions<T>(items: T[], size: number): T[][] {
  const chunks: T[][] = [];
  for (let i = 0; i < items.length; i += size) {
    chunks.push(items.slice(i, i + size));
  }
  return chunks;
}

function getErrorMessage(error: unknown) {
  if (error instanceof Error) return error.message;
  if (typeof error === "string") return error;
  try {
    return JSON.stringify(error);
  } catch {
    return "Unknown error";
  }
}

function resolveModelName(model: string) {
  const trimmed = model.trim();
  if (trimmed === "claude-3.5-sonnet") return "claude-3-5-sonnet-20241022";
  if (trimmed === "claude-3.5-haiku") return "claude-3-5-haiku-20241022";
  return trimmed;
}

async function persistClassifiedTransactions(
  transactions: ClassifiedTransaction[],
  userId: string,
  folioId: string,
  accountId: string | null,
  currencyFallback: Currency,
) {
  if (!transactions.length) return { createdCount: 0, warnings: [] as string[] };

  const warnings: string[] = [];
  let createdCount = 0;

  for (const txn of transactions) {
    const amountAbs = Math.abs(txn.amount);
    const currency = txn.currency ?? currencyFallback ?? Currency.INR;
    const effectiveAccountId = await resolveAccountId(folioId, accountId);

    if (txn.category === "INVESTMENT") {
      await prisma.investment.create({
        data: {
          userId,
          folioId,
          accountId: effectiveAccountId,
          amount: new Prisma.Decimal(amountAbs.toFixed(2)),
          currency,
          date: new Date(txn.date),
          description: txn.description,
          note: txn.notes ?? null,
          recurrence: "NONE",
        },
      });
      if (effectiveAccountId) {
        await prisma.accountTransaction.create({
          data: {
            userId,
            folioId,
            accountId: effectiveAccountId,
            amount: new Prisma.Decimal(amountAbs.toFixed(2)),
            type: AccountTransactionType.DEBIT,
            description: txn.description,
            reference: txn.reference ?? null,
            postedAt: new Date(txn.date),
          },
        });
      }
      createdCount += 1;
      continue;
    }

    if (txn.category === "EXPENSE") {
      const expenseCategory = await ensureExpenseCategory(userId, folioId, txn.categoryName);
      const expense = await prisma.expense.create({
        data: {
          userId,
          folioId,
          categoryId: expenseCategory.id,
          accountId: effectiveAccountId,
          date: new Date(txn.date),
          description: txn.description,
          amount: new Prisma.Decimal(amountAbs.toFixed(2)),
          type: ExpenseType.OTHER,
          notes: txn.notes ?? null,
          attachmentKeys: [],
        },
      });
      await prisma.ledgerEntry.create({
        data: {
          userId,
          folioId,
          expenseId: expense.id,
          date: new Date(txn.date),
          description: txn.description,
          category: expenseCategory.name,
          amount: new Prisma.Decimal(amountAbs.toFixed(2)),
          notes: txn.notes ?? null,
        },
      });
      if (effectiveAccountId) {
        await prisma.accountTransaction.create({
          data: {
            userId,
            folioId,
            accountId: effectiveAccountId,
            amount: new Prisma.Decimal(amountAbs.toFixed(2)),
            type: AccountTransactionType.DEBIT,
            description: txn.description,
            reference: txn.reference ?? null,
            postedAt: new Date(txn.date),
          },
        });
      }
      createdCount += 1;
      continue;
    }

    if (txn.category === "INCOME") {
      const incomeCategory = await ensureIncomeCategory(userId, folioId, txn.categoryName);
      const incomeAccountId = effectiveAccountId;
      await prisma.income.create({
        data: {
          userId,
          folioId,
          categoryId: incomeCategory.id,
          accountId: incomeAccountId,
          amount: new Prisma.Decimal(amountAbs.toFixed(2)),
          currency,
          receivedDate: new Date(txn.date),
          description: txn.description,
          notes: txn.notes ?? null,
          recurrence: "NONE",
        },
      });
      if (incomeAccountId) {
        await prisma.accountTransaction.create({
          data: {
            userId,
            folioId,
            accountId: incomeAccountId,
            amount: new Prisma.Decimal(amountAbs.toFixed(2)),
            type: AccountTransactionType.CREDIT,
            description: txn.description,
            reference: txn.reference ?? null,
            postedAt: new Date(txn.date),
          },
        });
      }
      createdCount += 1;
      continue;
    }
  }

  return { createdCount, warnings };
}

export const aiModelConfig = {
  primary: MODEL_PRIMARY,
  fallback: MODEL_FALLBACK,
  providerBaseUrl: PROVIDER_BASE_URL,
};

async function resolveAccountId(folioId: string, preferred?: string | null) {
  if (preferred) {
    const account = await prisma.userAccount.findFirst({ where: { id: preferred, folioId } });
    if (account) return account.id;
  }
  const fallback = await prisma.userAccount.findFirst({ where: { folioId }, orderBy: { createdAt: "asc" } });
  return fallback?.id ?? null;
}

function parseDelimitedLine(line: string) {
  const delimiters = [",", ";", "\t", "|"];
  for (const delimiter of delimiters) {
    const cols = line
      .split(new RegExp(`${delimiter}(?=(?:[^"]*"[^"]*")*[^"]*$)`))
      .map((c) => c.replace(/^"|"$/g, "").trim());
    if (cols.length >= 3) {
      const [dateRaw, description, amountRaw, reference] = cols;
      return { date: dateRaw, description, amount: amountRaw, reference };
    }
  }
  // Fallback: attempt "date description amount"
  const parts = line.split(/\s+/);
  if (parts.length >= 3) {
    const amountRaw = parts.pop() as string;
    const dateRaw = parts.shift() as string;
    const description = parts.join(" ");
    return { date: dateRaw, description, amount: amountRaw, reference: undefined };
  }
  return null;
}

function parseLinesToTransactions(lines: string[], currency: Currency) {
  const normalized = lines.map((line) => line.trim()).filter(Boolean);
  if (!normalized.length) return [];

  const [headerCandidate] = normalized;
  const looksLikeHeader = /date/i.test(headerCandidate) && /amount/i.test(headerCandidate);
  const startIndex = looksLikeHeader ? 1 : 0;

  const transactions: ParsedTransaction[] = [];
  for (let i = startIndex; i < normalized.length; i += 1) {
    const parsed = parseDelimitedLine(normalized[i]);
    if (!parsed) continue;
    const parsedDate = safeDate(parsed.date);
    if (!parsedDate) continue;
    const amount = Number(parsed.amount.replace(/[^0-9.-]/g, ""));
    if (!Number.isFinite(amount)) continue;
    transactions.push({
      date: parsedDate.toISOString(),
      description: parsed.description,
      amount,
      reference: parsed.reference,
      currency,
    });
  }
  return transactions;
}

function parsePdfStatement(text: string, defaultCurrency: Currency): ParsedStatement {
  const normalizedLines = text
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean);
  const lowerText = normalizedLines.join(" ").toLowerCase();

  if (lowerText.includes("chase total checking") || lowerText.includes("checking summary")) {
    return parseChaseCheckingPdf(normalizedLines, defaultCurrency);
  }

  if (lowerText.includes("account activity") && lowerText.includes("merchant name or transaction description")) {
    return parseChaseCreditCardPdf(normalizedLines, defaultCurrency);
  }

  if (lowerText.includes("transactions list") && lowerText.includes("(inr")) {
    return parseIciciStatementPdf(normalizedLines, Currency.INR);
  }

  return {
    transactions: parseLinesToTransactions(normalizedLines, defaultCurrency),
    currency: defaultCurrency,
  };
}

function parseChaseCheckingPdf(lines: string[], currency: Currency): ParsedStatement {
  const year = inferYearFromText(lines.join(" ")) ?? new Date().getFullYear();
  const transactions: ParsedTransaction[] = [];
  const rowRegex = /^(\d{2}\/\d{2})(?:\s+\d{2}\/\d{2})?\s+(.+)$/;

  for (const line of lines) {
    const match = line.match(rowRegex);
    if (!match) continue;
    const [, datePart, restRaw] = match;
    const rest = restRaw.trim();
    const amountMatch = rest.match(/(-?\d[\d,]*\.\d{2})(?:\s+[-\d,]*\.\d{2})?$/);
    if (!amountMatch || amountMatch.index === undefined) continue;

    const description = rest.slice(0, amountMatch.index).trim();
    const amountValue = parseAmount(amountMatch[1]);
    if (!description || amountValue === null) continue;

    const parsedDate = parseMonthDayDate(datePart, year);
    if (!parsedDate) continue;

    transactions.push({
      date: parsedDate.toISOString(),
      description,
      amount: amountValue,
      currency,
    });
  }

  return { transactions, currency };
}

function parseChaseCreditCardPdf(lines: string[], currency: Currency): ParsedStatement {
  const year = inferYearFromText(lines.join(" ")) ?? new Date().getFullYear();
  const transactions: ParsedTransaction[] = [];
  const rowRegex = /^(\d{2}\/\d{2})\s+(.+)$/;

  for (const line of lines) {
    const match = line.match(rowRegex);
    if (!match) continue;
    const [, datePart, restRaw] = match;
    const rest = restRaw.trim();
    const amountMatch = rest.match(/(-?\d[\d,]*\.\d{2})$/);
    if (!amountMatch || amountMatch.index === undefined) continue;

    const description = rest.slice(0, amountMatch.index).trim();
    if (!description) continue;
    const amountParsed = parseAmount(amountMatch[1]);
    if (amountParsed === null) continue;

    const parsedDate = parseMonthDayDate(datePart, year);
    if (!parsedDate) continue;

    const isPayment = /payment/i.test(description);
    const signedAmount = isPayment || amountParsed < 0 ? amountParsed : -Math.abs(amountParsed);

    transactions.push({
      date: parsedDate.toISOString(),
      description,
      amount: signedAmount,
      currency,
    });
  }

  return { transactions, currency };
}

function parseIciciStatementPdf(lines: string[], currency: Currency): ParsedStatement {
  const transactions: ParsedTransaction[] = [];
  const rowStartRegex = /^(?:\d+\s+)?(\d{2}\/\d{2}\/\d{4})\s+(\d{2}\/\d{2}\/\d{4})\s+-\s*(.*)$/;
  const amountLineRegex = /(-?\d[\d,]*\.\d{1,2})\s+(-?\d[\d,]*\.\d{1,2})\s+(-?\d[\d,]*\.\d{1,2})$/;

  type InFlight = { date: string; descriptionParts: string[]; withdrawal?: number; deposit?: number };
  let current: InFlight | null = null;

  function flushCurrent() {
    if (!current) return;
    const description = current.descriptionParts.join(" ").replace(/\s+/g, " ").trim();
    const amount =
      current.deposit && current.deposit > 0
        ? current.deposit
        : current.withdrawal && current.withdrawal > 0
          ? -current.withdrawal
          : null;
    const parsedDate = parseDayMonthDate(current.date);
    if (description && amount !== null && parsedDate) {
      transactions.push({
        date: parsedDate.toISOString(),
        description,
        amount,
        currency,
      });
    }
    current = null;
  }

  for (const line of lines) {
    const startMatch = line.match(rowStartRegex);
    if (startMatch) {
      flushCurrent();
      const inlineRemainder = startMatch[3] ?? "";
      const inlineAmountMatch = inlineRemainder.match(amountLineRegex);
      if (inlineAmountMatch && inlineAmountMatch.index !== undefined) {
        current = {
          date: startMatch[2] ?? startMatch[1],
          descriptionParts: [inlineRemainder.slice(0, inlineAmountMatch.index).trim()],
          withdrawal: parseAmount(inlineAmountMatch[1]) ?? undefined,
          deposit: parseAmount(inlineAmountMatch[2]) ?? undefined,
        };
        flushCurrent();
        continue;
      }

      current = {
        date: startMatch[2] ?? startMatch[1],
        descriptionParts: inlineRemainder ? [inlineRemainder] : [],
      };
      continue;
    }

    if (!current) continue;
    const amountMatch = line.match(amountLineRegex);
    if (amountMatch && amountMatch.index !== undefined) {
      const [withdrawalRaw, depositRaw] = [amountMatch[1], amountMatch[2]];
      const descriptionPortion = line.slice(0, amountMatch.index).trim();
      if (descriptionPortion) current.descriptionParts.push(descriptionPortion);
      current.withdrawal = parseAmount(withdrawalRaw) ?? undefined;
      current.deposit = parseAmount(depositRaw) ?? undefined;
      flushCurrent();
      continue;
    }

    current.descriptionParts.push(line);
  }

  flushCurrent();
  return { transactions, currency };
}

function parseAmount(raw?: string | null): number | null {
  if (!raw) return null;
  const cleaned = raw.replace(/,/g, "");
  const value = Number(cleaned);
  return Number.isFinite(value) ? value : null;
}

function parseMonthDayDate(dateLike: string, year: number): Date | null {
  const [monthStr, dayStr, yearPart] = dateLike.split("/");
  const month = Number(monthStr);
  const day = Number(dayStr);
  const resolvedYear = yearPart ? normalizeYear(yearPart) : year;
  if (!month || !day || !resolvedYear) return null;
  const result = new Date(Date.UTC(resolvedYear, month - 1, day));
  return Number.isNaN(result.getTime()) ? null : result;
}

function parseDayMonthDate(dateLike: string): Date | null {
  const [dayStr, monthStr, yearPart] = dateLike.split("/");
  const day = Number(dayStr);
  const month = Number(monthStr);
  const year = normalizeYear(yearPart);
  if (!day || !month || !year) return null;
  const result = new Date(Date.UTC(year, month - 1, day));
  return Number.isNaN(result.getTime()) ? null : result;
}

function normalizeYear(raw?: string) {
  if (!raw) return null;
  const numeric = Number(raw);
  if (!Number.isFinite(numeric)) return null;
  if (numeric < 100) return 2000 + numeric;
  return numeric;
}

function inferYearFromText(text: string): number | null {
  const fourDigit = text.match(/20\d{2}/);
  if (fourDigit) return Number(fourDigit[0]);
  const twoDigit = text.match(/(?:\b|\/)(\d{2})(?:\b|\/)/);
  if (twoDigit) {
    const value = Number(twoDigit[1]);
    if (Number.isFinite(value)) return 2000 + value;
  }
  return null;
}

function decodePdfContent(content: string) {
  const trimmed = content.trim();
  const dataUrlMatch = trimmed.match(/^data:application\/pdf;base64,(.+)$/i);
  const base64 = dataUrlMatch ? dataUrlMatch[1] : trimmed;
  try {
    const buffer = Buffer.from(base64, "base64");
    if (buffer.length && buffer.slice(0, 4).toString() === "%PDF") {
      return buffer;
    }
  } catch {
    // fall through
  }
  return Buffer.from(trimmed, "binary");
}

async function extractTextFromPdf(buffer: Buffer) {
  configurePdfWorker();
  const parser = new PDFParse({ data: buffer });
  try {
    const textResult = await parser.getText();
    return textResult?.text ?? "";
  } finally {
    await parser.destroy();
  }
}

let workerConfigured = false;
function configurePdfWorker() {
  if (workerConfigured) return;
  const workerPath = path.join(process.cwd(), "node_modules", "pdf-parse", "dist", "worker", "pdf.worker.mjs");
  try {
    PDFParse.setWorker(workerPath);
    workerConfigured = true;
  } catch (error) {
    console.warn("Failed to configure PDF worker, falling back to default worker resolution", error);
  }
}

async function ensureExpenseCategory(userId: string, folioId: string, name: string) {
  const normalizedName = name.trim() || "General";
  const existingMetadata = await prisma.transactionCategory.findFirst({
    where: { folioId, kind: "EXPENSE", name: normalizedName },
  });
  let metadata = existingMetadata;
  if (!metadata) {
    metadata = await createMetadataCategory(userId, folioId, "EXPENSE", normalizedName);
  }
  const existingExpenseCategory = await prisma.expenseCategory.findFirst({
    where: { folioId, name: metadata.name },
  });
  if (existingExpenseCategory) return existingExpenseCategory;
  return prisma.expenseCategory.create({
    data: {
      userId,
      folioId,
      name: metadata.name,
      description: `${metadata.name} (via AI ingestion)`,
      type: ExpenseType.OTHER,
    },
  });
}

async function ensureIncomeCategory(userId: string, folioId: string, name: string) {
  const normalizedName = name.trim() || "Income";
  const existing = await prisma.transactionCategory.findFirst({
    where: { folioId, kind: "INCOME", name: normalizedName },
  });
  if (existing) return existing;
  return createMetadataCategory(userId, folioId, "INCOME", normalizedName);
}
