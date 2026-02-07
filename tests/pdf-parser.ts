import Anthropic from '@anthropic-ai/sdk';
import * as dotenv from 'dotenv';
import * as path from 'path';
import * as fs from 'fs';

// Load environment variables
dotenv.config({ path: path.resolve(__dirname, '../.env') });

const client = new Anthropic({
  apiKey: process.env.AI_API_KEY
});

// Use models from env or defaults
const PRIMARY_MODEL = process.env.AI_MODEL_PRIMARY || 'claude-sonnet-4-20250514';
const FALLBACK_MODEL = process.env.AI_MODEL_FALLBACK || 'claude-haiku-4-5';

interface Transaction {
  date: string;
  description: string;
  amount: number;
  type: 'credit' | 'debit';
  category?: string;
  balance?: number;
}

interface ParsedStatement {
  accountType: string;
  accountNumber?: string;
  statementPeriod: {
    start: string;
    end: string;
  };
  openingBalance?: number;
  closingBalance?: number;
  transactions: Transaction[];
  summary?: {
    totalCredits: number;
    totalDebits: number;
  };
}

async function parsePDF(pdfPath: string, useModel?: string): Promise<ParsedStatement> {
  const model = useModel || PRIMARY_MODEL;

  // Read PDF file as base64
  const pdfBuffer = fs.readFileSync(pdfPath);
  const pdfBase64 = pdfBuffer.toString('base64');

  const fileName = path.basename(pdfPath);
  console.log(`\nParsing: ${fileName}`);
  console.log(`Using model: ${model}`);

  const systemPrompt = `You are a bank statement parser. Extract all transaction data from the provided bank statement PDF.

Return a valid JSON object with this exact structure:
{
  "accountType": "checking" | "credit_card" | "savings" | "other",
  "accountNumber": "last 4 digits if visible",
  "statementPeriod": {
    "start": "YYYY-MM-DD",
    "end": "YYYY-MM-DD"
  },
  "openingBalance": number or null,
  "closingBalance": number or null,
  "transactions": [
    {
      "date": "YYYY-MM-DD",
      "description": "merchant/payee name",
      "amount": positive number (absolute value),
      "type": "credit" | "debit",
      "category": "optional category guess",
      "balance": running balance if shown
    }
  ],
  "summary": {
    "totalCredits": sum of all credits,
    "totalDebits": sum of all debits
  }
}

Important:
- Extract ALL transactions from the statement
- Use positive numbers for amounts (the "type" field indicates credit/debit)
- For credit cards: purchases are "debit", payments are "credit"
- For checking: deposits are "credit", withdrawals/payments are "debit"
- Parse dates carefully, use the statement year for context
- Return ONLY valid JSON, no markdown or explanation`;

  try {
    const response = await client.messages.create({
      model: model,
      max_tokens: 8000,
      messages: [
        {
          role: 'user',
          content: [
            {
              type: 'document',
              source: {
                type: 'base64',
                media_type: 'application/pdf',
                data: pdfBase64
              }
            },
            {
              type: 'text',
              text: 'Parse this bank statement and extract all transactions. Return only valid JSON.'
            }
          ]
        }
      ],
      system: systemPrompt
    });

    const textContent = response.content[0] as { type: string; text: string };
    let jsonText = textContent.text.trim();

    // Clean up response if wrapped in markdown code blocks
    if (jsonText.startsWith('```')) {
      jsonText = jsonText.replace(/^```(?:json)?\n?/, '').replace(/\n?```$/, '');
    }

    const parsed: ParsedStatement = JSON.parse(jsonText);
    console.log(`SUCCESS - Found ${parsed.transactions.length} transactions`);

    return parsed;

  } catch (error: unknown) {
    const err = error as Error;
    console.log(`FAILED with ${model}: ${err.message}`);

    // Try fallback model if primary fails
    if (model === PRIMARY_MODEL && FALLBACK_MODEL !== model) {
      console.log(`Retrying with fallback model: ${FALLBACK_MODEL}`);
      return parsePDF(pdfPath, FALLBACK_MODEL);
    }

    throw error;
  }
}

function printSummary(result: ParsedStatement, fileName: string) {
  console.log('\n' + '='.repeat(60));
  console.log(`Statement: ${fileName}`);
  console.log('='.repeat(60));
  console.log(`Account Type: ${result.accountType}`);
  console.log(`Account Number: ${result.accountNumber || 'N/A'}`);
  console.log(`Period: ${result.statementPeriod.start} to ${result.statementPeriod.end}`);

  if (result.openingBalance !== null && result.openingBalance !== undefined) {
    console.log(`Opening Balance: $${result.openingBalance.toFixed(2)}`);
  }
  if (result.closingBalance !== null && result.closingBalance !== undefined) {
    console.log(`Closing Balance: $${result.closingBalance.toFixed(2)}`);
  }

  console.log(`\nTransactions (${result.transactions.length} total):`);
  console.log('-'.repeat(60));

  // Show first 10 transactions
  const displayTxns = result.transactions.slice(0, 10);
  for (const txn of displayTxns) {
    const sign = txn.type === 'credit' ? '+' : '-';
    console.log(`${txn.date} | ${sign}$${txn.amount.toFixed(2).padStart(10)} | ${txn.description.substring(0, 35)}`);
  }

  if (result.transactions.length > 10) {
    console.log(`... and ${result.transactions.length - 10} more transactions`);
  }

  if (result.summary) {
    console.log('\nSummary:');
    console.log(`  Total Credits: $${result.summary.totalCredits.toFixed(2)}`);
    console.log(`  Total Debits:  $${result.summary.totalDebits.toFixed(2)}`);
  }
}

async function main() {
  const args = process.argv.slice(2);
  const stmntDir = path.resolve(__dirname, '../apps/web/docs/stmnt_pdf');

  let filesToProcess: string[] = [];
  const files = fs.readdirSync(stmntDir).filter(f => f.endsWith('.pdf'));

  if (files.length === 0) {
    console.log('No PDF files found in apps/web/docs/stmnt_pdf/');
    process.exit(1);
  }

  if (args.includes('--all')) {
    // Process all PDFs
    console.log(`Processing all ${files.length} PDF files...`);
    filesToProcess = files.map(f => path.join(stmntDir, f));
  } else if (args.length > 0 && !args[0].startsWith('--')) {
    // Process specific file(s) passed as arguments
    filesToProcess = args.filter(a => !a.startsWith('--')).map(arg => {
      if (path.isAbsolute(arg)) return arg;
      if (fs.existsSync(path.join(stmntDir, arg))) return path.join(stmntDir, arg);
      return arg;
    });
  } else {
    // Default: process first PDF found
    console.log(`Found ${files.length} PDF files. Processing first one.`);
    console.log('To process a specific file: npx tsx pdf-parser.ts <filename.pdf>');
    console.log('To process all files: npx tsx pdf-parser.ts --all\n');
    filesToProcess = [path.join(stmntDir, files[0])];
  }

  console.log(`\nUsing Primary Model: ${PRIMARY_MODEL}`);
  console.log(`Fallback Model: ${FALLBACK_MODEL}\n`);

  for (const filePath of filesToProcess) {
    if (!fs.existsSync(filePath)) {
      console.log(`File not found: ${filePath}`);
      continue;
    }

    try {
      const result = await parsePDF(filePath);
      printSummary(result, path.basename(filePath));

      // Save parsed result to JSON
      const outputPath = filePath.replace('.pdf', '-parsed.json');
      fs.writeFileSync(outputPath, JSON.stringify(result, null, 2));
      console.log(`\nSaved parsed data to: ${path.basename(outputPath)}`);

    } catch (error: unknown) {
      const err = error as Error;
      console.error(`Failed to parse ${path.basename(filePath)}: ${err.message}`);
    }
  }
}

main();
