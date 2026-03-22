# Sparrow Expenses

Glassmorphic private console for tracking household expenses, income, transfers, goals, and vendor payables. Built with the Next.js App Router, Tailwind v4, Prisma, and PostgreSQL so it can stay on your machine and still be shared securely through Cloudflare Tunnel.

## Mobile Status
- Archived native codebases now live under `archive/native-apps/`
- `archive/native-apps/android`: archived Android codebase
- `archive/native-apps/ios`: archived legacy Swift iOS codebase
- `archive/native-apps/ios-native`: archived SwiftUI rebuild attempt
- Next mobile app direction: Flutter

## Stack
- Next.js 16 (App Router) + React 19 UI with Tailwind CSS v4
- Prisma ORM targeting PostgreSQL 16 with dedicated DB `personal_expense_v2`
- Local file uploads stored under `public/uploads`
- Playwright end-to-end tests for critical flows
- Cloudflare Tunnel + Access for private remote access

## AI ingestion & insights (experimental)
- LLM defaults: `AI_MODEL_PRIMARY=claude-3.5-sonnet`, `AI_MODEL_FALLBACK=gpt-4o`, `AI_PROVIDER_BASE_URL=https://api.anthropic.com`
- Auth: set `AI_API_KEY` for Anthropic/OpenAI-compatible providers; without it the classifier falls back to heuristics.
- Endpoint: `POST /api/imports` with `{ sourceType: "pdf"|"csv"|"ofx"|"text", content, accountId?, currency?, dryRun?, transactions? }` (defaults to dry-run).
- Pipeline: parse statement (CSV/text supported; PDF tailored for Chase checking/credit and ICICI exports; OFX still pending) → map to an account → classify transactions (income/expense/investment) via LLM (with schema validation and fallback to heuristics) → persist to expenses/income + ledger/account transactions and refresh metadata. Investments record as ledger + account transactions today.
- Smart Insights panel on the dashboard reads from derived insights; will switch to LLM outputs after ingestion completes.

## Local Development
1. Copy env template:
   ```bash
   cp .env.example .env
   ```
2. Start PostgreSQL locally and create the database:
   ```bash
   createdb personal_expense_v2
   ```
3. Install dependencies:
   ```bash
   npm install
   ```
4. Generate Prisma client, run migrations, and seed demo data:
   ```bash
   npx prisma migrate dev --name init
   npm run seed
   ```
5. Run the app on port **5001**:
   ```bash
   npm run dev
   ```
6. Open http://localhost:5001

## PostgreSQL
Point `DATABASE_URL` at your local or managed Postgres instance.

## Metadata & Categories
- Visit `/metadata` to manage currencies and income/expense taxonomy.
- Source taxonomy lives in `apps/web/docs/Home Expenses.xlsx`; regenerate with `npm run sync:categories` (runs `scripts/extract_categories.py`) to refresh `apps/web/src/data/category-blueprints.json`.

## Database Model (Prisma)
- `User` + `UserSettings` (currency preferences)
- `TransactionCategory` and `ExpenseCategory` for taxonomy
- `Expense` and `Income` with recurrence, attachments (expenses), and optional account links
- `UserAccount` and `AccountTransaction` for balances/clearing; `LedgerEntry` for journal views
- `Goal` for savings/debt targets and `VendorPayment` for payables

## Cloudflare Tunnel Notes
1. Install and auth once: `cloudflared tunnel login`
2. Create and run a dedicated tunnel for the console:
   ```bash
   cloudflared tunnel create personal-expense-console
   cloudflared tunnel route dns personal-expense-console personalexpense.yourdomain.com
   cloudflared tunnel run personal-expense-console --url http://localhost:5001
   ```
3. Protect the hostname with Cloudflare Access before exposing it.

## Testing
1. Install Playwright browsers once: `npx playwright install`
2. Ensure the app is running (or set `PLAYWRIGHT_BASE_URL`)
3. Run the suite: `npm test`

Tests live under `tests/e2e`; traces/videos capture on first retry to simplify debugging failures.
