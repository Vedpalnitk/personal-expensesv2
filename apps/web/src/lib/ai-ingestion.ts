import { z } from "zod";
import { Buffer } from "node:buffer";
import { PDFParse } from "pdf-parse";
import fs from "node:fs";
import path from "node:path";
import { Prisma, Currency, ExpenseType, AccountTransactionType } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { ensureMetadataBootstrap } from "@/lib/metadata";
import { requireActiveFolio } from "@/lib/folio";
import { getOrCreateUserSettings } from "@/lib/settings";
import { recordAuditEvent } from "@/lib/audit";

const MODEL_PRIMARY = process.env.AI_MODEL_PRIMARY?.trim() ?? "";
const MODEL_FALLBACK = process.env.AI_MODEL_FALLBACK?.trim() ?? "";
const PROVIDER_BASE_URL = process.env.AI_PROVIDER_BASE_URL ?? "https://api.anthropic.com";
const PROVIDER_FALLBACK_BASE_URL =
  process.env.AI_PROVIDER_FALLBACK_BASE_URL ?? process.env.AI_PROVIDER_BASE_URL ?? PROVIDER_BASE_URL;

const manualTransactionSchema = z.object({
  date: z.string(),
  description: z.string(),
  amount: z.number(),
  reference: z.string().optional(),
  currency: z.nativeEnum(Currency).optional(),
  category: z.enum(["INCOME", "INVESTMENT", "EXPENSE"]),
  categoryName: z.string().min(1),
});

export const ingestionPayloadSchema = z
  .object({
    sourceType: z.enum(["pdf", "csv", "ofx", "text"]),
    content: z.string().optional(),
    accountId: z.string().optional(),
    currency: z.nativeEnum(Currency).optional(),
    dryRun: z.boolean().default(true),
    transactions: z.array(manualTransactionSchema).optional(),
  })
  .refine(
    (payload) => Boolean(payload.transactions?.length || payload.content?.trim()),
    { message: "content is required" },
  );

export type BankStatementIngestionRequest = z.infer<typeof ingestionPayloadSchema>;

export type ParsedStatement = {
  accountName?: string | null;
  accountNumber?: string | null;
  accountType?: "SAVINGS" | "CREDIT_CARD" | "INVESTMENT" | "DEPOSIT" | null;
  bankName?: string | null;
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
  ingestionRunId?: string | null;
  createdCount: number;
  dryRun: boolean;
  model: string;
  warnings: string[];
  transactions?: ClassifiedTransaction[];
  detectedAccount?: {
    name?: string | null;
    number?: string | null;
    type?: "SAVINGS" | "CREDIT_CARD" | "INVESTMENT" | "DEPOSIT" | null;
    bankName?: string | null;
  };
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
  const recordIngestionRun = async (data: {
    accountId: string | null;
    sourceType: string;
    currency: Currency;
    dryRun: boolean;
    createdCount: number;
    modelUsed: string;
    usedLlm: boolean;
    warnings: string[];
  }) => {
    try {
      const run = await prisma.ingestionRun.create({
        data: {
          userId: resolvedUserId,
          folioId: resolvedFolioId,
          accountId: data.accountId,
          sourceType: data.sourceType,
          currency: data.currency,
          dryRun: data.dryRun,
          createdCount: data.createdCount,
          modelUsed: data.modelUsed,
          usedLlm: data.usedLlm,
          warnings: data.warnings,
        },
      });
      await recordAuditEvent({
        userId: resolvedUserId,
        folioId: resolvedFolioId,
        action: "ingestion.run",
        entityType: "ingestionRun",
        entityId: run.id,
        metadata: {
          sourceType: data.sourceType,
          createdCount: data.createdCount,
          modelUsed: data.modelUsed,
          usedLlm: data.usedLlm,
          dryRun: data.dryRun,
        },
      });
      return run.id;
    } catch (error) {
      console.error("Failed to record ingestion run", error);
      return null;
    }
  };

  if (payload.transactions?.length) {
    const manualTransactions = payload.transactions.map((txn) => ({
      ...txn,
      confidence: 1,
      accountId: payload.accountId ?? null,
    }));
    const resolvedCurrency = payload.currency ?? userSettings.primaryCurrency;
    if (payload.dryRun) {
      const ingestionRunId = await recordIngestionRun({
        accountId: payload.accountId ?? null,
        sourceType: payload.sourceType,
        currency: resolvedCurrency,
        dryRun: true,
        createdCount: manualTransactions.length,
        modelUsed: "manual",
        usedLlm: false,
        warnings: [],
      });
      return {
        accountId: payload.accountId ?? null,
        ingestionRunId,
        createdCount: manualTransactions.length,
        dryRun: true,
        model: "manual",
        warnings: [],
        transactions: manualTransactions,
      };
    }
    const { createdCount, warnings: persistWarnings } = await persistClassifiedTransactions(
      manualTransactions,
      resolvedUserId,
      resolvedFolioId,
      payload.accountId ?? null,
      resolvedCurrency,
    );
    const ingestionRunId = await recordIngestionRun({
      accountId: payload.accountId ?? null,
      sourceType: payload.sourceType,
      currency: resolvedCurrency,
      dryRun: false,
      createdCount,
      modelUsed: "manual",
      usedLlm: false,
      warnings: persistWarnings,
    });
    return {
      accountId: payload.accountId ?? null,
      ingestionRunId,
      createdCount,
      dryRun: false,
      model: "manual",
      warnings: persistWarnings,
    };
  }

  const parsed = await parseStatement(payload, userSettings.primaryCurrency);

  // Validate that the content looks like a financial statement
  const validationResult = validateStatementContent(payload.content, parsed);
  if (!validationResult.isValid) {
    throw new Error(validationResult.error ?? "The uploaded content does not appear to be a valid bank or credit card statement.");
  }

  const account = await mapAccountForStatement(parsed, resolvedUserId, resolvedFolioId, payload.accountId);
  const classification = await classifyTransactionsWithLlm(parsed.transactions, {
    currency: payload.currency ?? parsed.currency ?? userSettings.primaryCurrency,
    accountId: account?.id ?? null,
  });
  const classified = classification.items;

  const warnings: string[] = [...classification.warnings];
  if (!classified.length) {
    warnings.push("No transactions detected in the statement content.");
  }

  const detectedAccount = {
    name: parsed.accountName,
    number: parsed.accountNumber,
    type: parsed.accountType,
    bankName: parsed.bankName,
  };

  const resolvedCurrency =
    payload.currency ?? parsed.currency ?? userSettings.primaryCurrency;
  if (payload.dryRun) {
    const modelUsed = (classification.modelUsed ?? MODEL_PRIMARY) || "heuristic";
    const ingestionRunId = await recordIngestionRun({
      accountId: account?.id ?? null,
      sourceType: payload.sourceType,
      currency: resolvedCurrency,
      dryRun: true,
      createdCount: classified.length,
      modelUsed,
      usedLlm: modelUsed !== "heuristic" && modelUsed !== "manual",
      warnings,
    });
    return {
      accountId: account?.id ?? null,
      ingestionRunId,
      createdCount: classified.length,
      dryRun: true,
      model: modelUsed,
      warnings,
      transactions: classified,
      detectedAccount,
    };
  }

  const { createdCount, warnings: persistWarnings } = await persistClassifiedTransactions(
    classified,
    resolvedUserId,
    resolvedFolioId,
    account?.id ?? null,
    resolvedCurrency,
  );
  warnings.push(...persistWarnings);

  const modelUsed = (classification.modelUsed ?? MODEL_PRIMARY) || "heuristic";
  const ingestionRunId = await recordIngestionRun({
    accountId: account?.id ?? null,
    sourceType: payload.sourceType,
    currency: resolvedCurrency,
    dryRun: false,
    createdCount,
    modelUsed,
    usedLlm: modelUsed !== "heuristic" && modelUsed !== "manual",
    warnings,
  });
  return {
    accountId: account?.id ?? null,
    ingestionRunId,
    createdCount,
    dryRun: false,
    model: modelUsed,
    warnings,
    detectedAccount,
  };
}

function safeDate(value: string) {
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
}

/**
 * Validates that uploaded content appears to be a financial statement.
 * Checks for common statement indicators and transaction patterns.
 */
function validateStatementContent(
  rawContent: string,
  parsed: ParsedStatement,
): { isValid: boolean; error?: string } {
  // Check if we found any valid transactions first - if yes, it's a valid statement
  const hasTransactions = parsed.transactions.length > 0;
  if (hasTransactions) {
    const validTransactions = parsed.transactions.filter(
      (txn) => txn.date && txn.description && typeof txn.amount === "number",
    );
    if (validTransactions.length > 0) {
      return { isValid: true };
    }
  }

  // Skip content validation for base64 PDF data (raw bytes can match text patterns)
  const isBase64Pdf = rawContent.startsWith("data:application/pdf;base64,");
  if (isBase64Pdf) {
    // For PDFs without extracted transactions, just fail with a generic message
    return {
      isValid: false,
      error: "Could not extract any transactions from this PDF. Please ensure it's a valid bank or credit card statement.",
    };
  }

  const content = rawContent.toLowerCase();

  // Check for non-statement document types (only for text/CSV content)
  const nonStatementIndicators = [
    { pattern: /\bresume\b|curriculum vitae|\bcv\b|work experience|education.*skills/i, type: "resume" },
    { pattern: /invoice\s*#|bill\s*to|ship\s*to|subtotal.*tax/i, type: "invoice" },
    { pattern: /\bcontract\b|hereby agree|terms and conditions|party of the first/i, type: "contract" },
    { pattern: /dear\s+(sir|madam|customer)|sincerely yours|thank you for your inquiry/i, type: "letter" },
    { pattern: /chapter\s+\d|table of contents|bibliography/i, type: "document/book" },
    { pattern: /\brecipe\b|ingredients|preheat|tablespoon|teaspoon/i, type: "recipe" },
    { pattern: /\bpatient\b|diagnosis|prescription|medication|dosage/i, type: "medical document" },
  ];

  for (const indicator of nonStatementIndicators) {
    if (indicator.pattern.test(content)) {
      return {
        isValid: false,
        error: `This appears to be a ${indicator.type}, not a bank or credit card statement. Please upload a valid financial statement.`,
      };
    }
  }

  // Check for statement indicators
  const statementIndicators = [
    /statement|account\s*(number|summary|activity|balance)/i,
    /transaction|debit|credit|payment|purchase|withdrawal|deposit/i,
    /balance|previous\s*balance|new\s*balance|available\s*(credit|balance)/i,
    /bank|chase|citi|wells\s*fargo|bofa|hdfc|icici|axis|sbi/i,
    /visa|mastercard|amex|american\s*express|discover/i,
  ];

  const hasStatementIndicator = statementIndicators.some((pattern) => pattern.test(content));

  if (!hasStatementIndicator) {
    return {
      isValid: false,
      error: "No financial transactions detected. Please upload a valid bank or credit card statement with transaction history.",
    };
  }

  return {
    isValid: false,
    error: "Could not extract any transactions from this document. Please ensure the statement contains transaction details.",
  };
}

async function parseStatement(payload: BankStatementIngestionRequest, defaultCurrency: Currency): Promise<ParsedStatement> {
  const currency = payload.currency ?? defaultCurrency;
  const content = payload.content ?? "";

  if (payload.sourceType === "csv" || payload.sourceType === "text") {
    const lines = content.split(/\r?\n/).map((line) => line.trim());
    const accountInfo = detectAccountInfo(content);
    return {
      accountName: accountInfo.accountName,
      accountNumber: accountInfo.accountNumber,
      accountType: accountInfo.accountType,
      bankName: accountInfo.bankName,
      transactions: parseLinesToTransactions(lines, currency),
      currency,
    };
  }

  if (payload.sourceType === "pdf") {
    try {
      const pdfBuffer = decodePdfContent(content);
      const pdfText = await extractTextFromPdf(pdfBuffer);
      const parsedPdf = parsePdfStatement(pdfText, currency);
      return {
        accountName: parsedPdf.accountName,
        accountNumber: parsedPdf.accountNumber,
        accountType: parsedPdf.accountType,
        bankName: parsedPdf.bankName,
        transactions: parsedPdf.transactions,
        currency: parsedPdf.currency ?? currency,
      };
    } catch (error) {
      console.error("Failed to parse PDF statement", error);
      return { accountName: null, transactions: [], currency };
    }
  }

  // OFX and other formats: treat content as plain text lines for now.
  const lines = content.split(/\r?\n/).map((line) => line.trim());
  const accountInfo = detectAccountInfo(content);
  return {
    accountName: accountInfo.accountName,
    accountNumber: accountInfo.accountNumber,
    accountType: accountInfo.accountType,
    bankName: accountInfo.bankName,
    transactions: parseLinesToTransactions(lines, currency),
    currency,
  };
}

async function mapAccountForStatement(
  statement: ParsedStatement,
  userId: string,
  folioId: string,
  accountId?: string,
) {
  if (accountId) {
    const exact = await prisma.userAccount.findFirst({
      where: { id: accountId, folioId },
    });
    if (exact) return exact;
  }
  const orFilters: Array<{ name: string }> = [];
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
        max_tokens: 4096,
        temperature: 0,
        ...(useJsonFormat ? { response_format: { type: "json" } } : {}),
        system:
          "You are a strict JSON generator. Respond ONLY with a JSON object, no prose, no Markdown. " +
          'Return: { "transactions": [ ... ] } where each item is ' +
          "{ date: string(ISO), description: string, amount: number, reference?: string, currency?: string, " +
          '"category": "INCOME"|"EXPENSE"|"INVESTMENT", categoryName: string, tags?: string[], notes?: string, ' +
          "accountId?: string|null, confidence: number }. Preserve the signed amount exactly. " +
          "Do not wrap the JSON in code fences. Do not include any keys other than transactions and its items.",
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
        try {
          const parsed = parseLlmJson(text);
          return normalizeClassifications(parsed, params.defaultCurrency, params.defaultAccountId);
        } catch (parseError) {
          console.error("ingestion: LLM JSON parse failed, raw response:", text.slice(0, 500));
          throw parseError;
        }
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
            "You are a strict JSON generator. Respond ONLY with a JSON object, no prose, no Markdown. " +
            'Return: { "transactions": [ ... ] } where each item is ' +
            "{ date: string(ISO), description: string, amount: number, reference?: string, currency?: string, " +
            '"category": "INCOME"|"EXPENSE"|"INVESTMENT", categoryName: string, tags?: string[], notes?: string, ' +
            "accountId?: string|null, confidence: number }. Preserve the signed amount exactly. " +
            "Do not wrap the JSON in code fences. Do not include any keys other than transactions and its items.",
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
    'Return ONLY a JSON object (no prose, no markdown, no leading/trailing text) in the form { "transactions": [ ... ] }.',
    "Each transaction item is:",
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
  let sanitized = normalizeSmartQuotes(text);
  // Remove trailing commas before object/array closure
  sanitized = sanitized.replace(/,\s*([}\]])/g, "$1");
  // Escape unescaped newlines inside strings (heuristic: replace actual newlines with \n)
  sanitized = sanitized.replace(/\r\n/g, "\\n").replace(/\r/g, "\\n");
  // Fix common LLM issue: unescaped quotes in string values
  // This is a heuristic - replace \" that might have been missed
  sanitized = sanitized.replace(/:\s*"([^"]*?)(?<!\\)"([^"]*?)"/g, (match, before, after) => {
    // If there's content after a quote but before the closing quote, escape internal quotes
    if (after && !after.match(/^\s*[,}\]]/)) {
      return `: "${before}\\"${after}"`;
    }
    return match;
  });
  return sanitized;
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
  let skippedCount = 0;

  // Date validation bounds: 10 years ago to 1 year in future
  const now = new Date();
  const minDate = new Date(now.getFullYear() - 10, 0, 1);
  const maxDate = new Date(now.getFullYear() + 1, 11, 31);

  for (const txn of transactions) {
    // Validate date is reasonable
    const txnDate = new Date(txn.date);
    if (Number.isNaN(txnDate.getTime()) || txnDate < minDate || txnDate > maxDate) {
      warnings.push(`Skipped transaction "${txn.description.slice(0, 30)}..." - invalid date: ${txn.date}`);
      skippedCount++;
      continue;
    }

    // Validate amount is reasonable (not zero, not absurdly large)
    const amountAbs = Math.abs(txn.amount);
    if (amountAbs === 0 || amountAbs > 100_000_000) {
      warnings.push(`Skipped transaction "${txn.description.slice(0, 30)}..." - invalid amount: ${txn.amount}`);
      skippedCount++;
      continue;
    }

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

  if (skippedCount > 0) {
    warnings.unshift(`${skippedCount} transaction(s) skipped due to invalid date or amount.`);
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

function detectColumnIndices(headerRow: string) {
  const cols = splitDelimitedRow(headerRow);
  if (!cols) return null;

  const indices: { date?: number; description?: number; amount?: number; reference?: number } = {};

  cols.forEach((col, i) => {
    const lower = col.toLowerCase().trim();
    // Date column
    if (/^(date|transaction\s*date|posted\s*date|txn\s*date|value\s*date)$/i.test(lower)) {
      indices.date = i;
    }
    // Description column
    else if (/^(description|details|particulars|narration|memo|transaction\s*details)$/i.test(lower)) {
      indices.description = i;
    }
    // Amount column - be specific to avoid matching "Balance"
    else if (/^(amount|debit|credit|transaction\s*amount|txn\s*amount|dr\/cr|withdrawal|deposit)$/i.test(lower)) {
      if (indices.amount === undefined) indices.amount = i;
    }
    // Reference column
    else if (/^(reference|ref|ref\s*no|transaction\s*id|txn\s*id|cheque\s*no)$/i.test(lower)) {
      indices.reference = i;
    }
  });

  // Only return if we have at least date and amount
  if (indices.date !== undefined && indices.amount !== undefined) {
    return indices;
  }
  return null;
}

function splitDelimitedRow(line: string): string[] | null {
  const delimiters = [",", ";", "\t", "|"];
  for (const delimiter of delimiters) {
    const cols = line
      .split(new RegExp(`${delimiter}(?=(?:[^"]*"[^"]*")*[^"]*$)`))
      .map((c) => c.replace(/^"|"$/g, "").trim());
    if (cols.length >= 3) {
      return cols;
    }
  }
  return null;
}

function parseLinesToTransactions(lines: string[], currency: Currency) {
  const normalized = lines.map((line) => line.trim()).filter(Boolean);
  if (!normalized.length) return [];

  const [headerCandidate] = normalized;
  const looksLikeHeader = /date/i.test(headerCandidate) && (/amount/i.test(headerCandidate) || /debit|credit/i.test(headerCandidate));

  // Try to detect column positions from header
  const columnIndices = looksLikeHeader ? detectColumnIndices(headerCandidate) : null;
  const startIndex = looksLikeHeader ? 1 : 0;

  const transactions: ParsedTransaction[] = [];
  for (let i = startIndex; i < normalized.length; i += 1) {
    const cols = splitDelimitedRow(normalized[i]);
    if (!cols) continue;

    let dateRaw: string;
    let description: string;
    let amountRaw: string;
    let reference: string | undefined;

    if (columnIndices) {
      // Use detected column positions
      dateRaw = cols[columnIndices.date!] ?? "";
      description = cols[columnIndices.description ?? 1] ?? "";
      amountRaw = cols[columnIndices.amount!] ?? "";
      reference = columnIndices.reference !== undefined ? cols[columnIndices.reference] : undefined;
    } else {
      // Fallback: assume date, description, amount, reference order
      [dateRaw, description, amountRaw, reference] = cols;
    }

    const parsedDate = safeDate(dateRaw);
    if (!parsedDate) continue;
    const amount = Number((amountRaw ?? "").replace(/[^0-9.-]/g, ""));
    if (!Number.isFinite(amount)) continue;

    transactions.push({
      date: parsedDate.toISOString(),
      description: description ?? "",
      amount,
      reference,
      currency,
    });
  }
  return transactions;
}

function detectAccountInfo(text: string): {
  accountType?: "SAVINGS" | "CREDIT_CARD" | "INVESTMENT" | "DEPOSIT";
  bankName?: string;
  accountNumber?: string;
  accountName?: string;
} {
  const lower = text.toLowerCase();
  const result: ReturnType<typeof detectAccountInfo> = {};

  // Detect bank name
  const bankPatterns: [RegExp, string][] = [
    [/chase/i, "Chase"],
    [/bank of america|bofa/i, "Bank of America"],
    [/wells fargo/i, "Wells Fargo"],
    [/citi(?:bank)?/i, "Citibank"],
    [/capital one/i, "Capital One"],
    [/hdfc/i, "HDFC"],
    [/icici/i, "ICICI"],
    [/sbi|state bank/i, "SBI"],
    [/axis/i, "Axis"],
    [/kotak/i, "Kotak"],
    [/amex|american express/i, "American Express"],
    [/discover/i, "Discover"],
    [/barclays/i, "Barclays"],
    [/hsbc/i, "HSBC"],
  ];
  for (const [pattern, name] of bankPatterns) {
    if (pattern.test(text)) {
      result.bankName = name;
      break;
    }
  }

  // Detect account type
  if (/credit\s*card|card\s*statement|visa|mastercard|amex/i.test(lower)) {
    result.accountType = "CREDIT_CARD";
  } else if (/checking|current\s*account|chequing/i.test(lower)) {
    result.accountType = "SAVINGS";
  } else if (/saving|savings/i.test(lower)) {
    result.accountType = "SAVINGS";
  } else if (/fixed\s*deposit|fd\s*statement|term\s*deposit/i.test(lower)) {
    result.accountType = "DEPOSIT";
  } else if (/brokerage|investment|trading|demat|portfolio/i.test(lower)) {
    result.accountType = "INVESTMENT";
  }

  // Extract account number (last 4 digits pattern)
  const acctNumMatch = text.match(/(?:account|acct|a\/c)[\s#:]*(?:no\.?|number)?[\s:]*[*xX\d]*(\d{4})\b/i);
  if (acctNumMatch) {
    result.accountNumber = `****${acctNumMatch[1]}`;
  }

  // Build account name
  if (result.bankName || result.accountType) {
    const typeName = result.accountType === "CREDIT_CARD" ? "Card" :
      result.accountType === "SAVINGS" ? "Account" :
      result.accountType === "DEPOSIT" ? "Deposit" :
      result.accountType === "INVESTMENT" ? "Investment" : "Account";
    result.accountName = [result.bankName, typeName, result.accountNumber].filter(Boolean).join(" ");
  }

  return result;
}

function parsePdfStatement(text: string, defaultCurrency: Currency): ParsedStatement {
  const normalizedLines = text
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean);
  const lowerText = normalizedLines.join(" ").toLowerCase();
  const fullText = normalizedLines.join(" ");

  // Detect account info
  const accountInfo = detectAccountInfo(fullText);

  if (lowerText.includes("chase total checking") || lowerText.includes("checking summary")) {
    const parsed = parseChaseCheckingPdf(normalizedLines, defaultCurrency);
    return {
      ...parsed,
      bankName: "Chase",
      accountType: "SAVINGS",
      accountName: accountInfo.accountName ?? "Chase Checking",
      accountNumber: accountInfo.accountNumber,
    };
  }

  if (lowerText.includes("account activity") && lowerText.includes("merchant name or transaction description")) {
    const parsed = parseChaseCreditCardPdf(normalizedLines, defaultCurrency);
    return {
      ...parsed,
      bankName: "Chase",
      accountType: "CREDIT_CARD",
      accountName: accountInfo.accountName ?? "Chase Credit Card",
      accountNumber: accountInfo.accountNumber,
    };
  }

  if (lowerText.includes("transactions list") && lowerText.includes("(inr")) {
    const parsed = parseIciciStatementPdf(normalizedLines, Currency.INR);
    return {
      ...parsed,
      bankName: "ICICI",
      accountType: accountInfo.accountType ?? "SAVINGS",
      accountName: accountInfo.accountName ?? "ICICI Account",
      accountNumber: accountInfo.accountNumber,
    };
  }

  return {
    transactions: parseLinesToTransactions(normalizedLines, defaultCurrency),
    currency: defaultCurrency,
    ...accountInfo,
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
  // Look for 4-digit years like 2024, 2025, 2026
  const fourDigit = text.match(/\b(20[12]\d)\b/);
  if (fourDigit) return Number(fourDigit[1]);

  // Look for 2-digit years in date patterns like MM/DD/YY or DD/MM/YY
  const datePatternYY = text.match(/\d{1,2}\/\d{1,2}\/(\d{2})\b/);
  if (datePatternYY) {
    const value = Number(datePatternYY[1]);
    // Only accept reasonable years (20-30 for 2020-2030)
    if (value >= 20 && value <= 35) return 2000 + value;
  }

  // Look for year mentions like "Year 25" or similar
  const yearMention = text.match(/\byear\s*['"]?(\d{2})\b/i);
  if (yearMention) {
    const value = Number(yearMention[1]);
    if (value >= 20 && value <= 35) return 2000 + value;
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
  const workerCandidates = [
    path.join(process.cwd(), "node_modules", "pdf-parse", "dist", "worker", "pdf.worker.mjs"),
    path.join(process.cwd(), "..", "..", "node_modules", "pdf-parse", "dist", "worker", "pdf.worker.mjs"),
  ];
  const workerPath = workerCandidates.find((candidate) => fs.existsSync(candidate));
  try {
    if (workerPath) {
      PDFParse.setWorker(workerPath);
    } else {
      throw new Error("pdf.worker.mjs not found in expected locations");
    }
    workerConfigured = true;
  } catch (error) {
    console.warn("Failed to configure PDF worker, falling back to default worker resolution", error);
  }
}

async function resolveMetadataCategory(
  folioId: string,
  kind: "EXPENSE" | "INCOME",
  preferredName: string,
  fallbackName: string,
) {
  const normalizedName = preferredName.trim();
  const preferredActive = normalizedName
    ? await prisma.transactionCategory.findFirst({
        where: { folioId, kind, name: normalizedName, isActive: true },
      })
    : null;
  if (preferredActive) return preferredActive;

  const fallbackActive = await prisma.transactionCategory.findFirst({
    where: { folioId, kind, name: fallbackName, isActive: true },
  });
  if (fallbackActive) return fallbackActive;

  const anyActive = await prisma.transactionCategory.findFirst({
    where: { folioId, kind, isActive: true },
    orderBy: { name: "asc" },
  });
  if (anyActive) return anyActive;

  return prisma.transactionCategory.findFirst({
    where: { folioId, kind },
    orderBy: { name: "asc" },
  });
}

async function ensureExpenseCategory(userId: string, folioId: string, name: string) {
  const metadata = await resolveMetadataCategory(folioId, "EXPENSE", name, "Other");
  if (!metadata) {
    throw new Error("No expense categories available for ingestion.");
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

async function ensureIncomeCategory(_userId: string, folioId: string, name: string) {
  const metadata = await resolveMetadataCategory(folioId, "INCOME", name, "Other income");
  if (!metadata) {
    throw new Error("No income categories available for ingestion.");
  }
  return metadata;
}
