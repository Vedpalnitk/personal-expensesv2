# Technical Architecture – Personal Expense v1

## Overview
- Single Next.js 16 (App Router) application that serves both the UI and API route handlers; React 19 client with Tailwind CSS v4 for glassmorphic styling.
- Data layer uses Prisma targeting PostgreSQL 16 (Dockerized via `docker-compose.yml`, port 5442 by default). Prisma client is emitted to `src/generated/prisma`.
- Attachments are stored locally under `public/uploads` via `POST /api/attachments`; URLs are referenced directly by the UI.
- Default runtime assumes a single household user; `getPrimaryUserId()` seeds one user if none exists. Metadata and demo data are auto-bootstrapped on first API calls to keep the dashboard populated.
- Dev server runs on port 5001 (`npm run dev`). Frontend calls `NEXT_PUBLIC_API_URL` (default `http://localhost:5001` when co-hosted) for worker/back-end expansion.

## High-Level Components
- **UI (App Router)**: `src/app/page.tsx` renders the console (dashboard, income, investments, expenses, payments, ledger, goals). Client state drives tabbed sections; data fetched from API routes. Shared visuals live in `src/components/` (glass panels, status badges, reconciliation dialog, toasts).
- **API Layer (route handlers)**: Namespaced under `src/app/api/*`. Each handler is a thin controller over Prisma with validation and DTO mapping. Key endpoints:
  - `GET /api/metadata`: Returns currencies, category metadata, and accounts; `POST` updates currency selection and category activation.
  - `GET /api/accounts`: Aggregates balances from `AccountTransaction` and returns recent activity.
  - `GET/POST /api/expenses`: Lists expenses with category/goal/account joins; `POST` creates expense + ledger entry (+ account transaction when account exists).
  - `GET/POST /api/income`, `/api/ledger`, `/api/goals`, `/api/transfers`, `/api/vendor-payments`: Similar patterns—validate payload, ensure metadata/demo data, then create/read Prisma records.
  - `POST /api/attachments`: Streams uploaded file to disk via `src/lib/storage.ts` and returns the stored attachment descriptor.
- **Domain Services**:
  - `src/lib/metadata.ts`: Bootstraps transaction categories from `src/data/category-blueprints.json` and keeps slugs unique; can create/rename categories.
  - `src/lib/demo-data.ts`: Seeds sample accounts, incomes, expenses, ledger entries, vendor payments, and transfers to keep the UI non-empty in dev.
  - `src/lib/settings.ts`: Fetches or upserts per-user currency settings.
  - `src/lib/user.ts`: Ensures a primary user exists (no auth yet).
- **Styling & Assets**: Tailwind v4 with global styles in `src/app/globals.css`; icons from `lucide-react`; seed taxonomy is synced from `docs/Home Expenses.xlsx` via `scripts/extract_categories.py` into `src/data/category-blueprints.json`.
- **Testing**: Playwright e2e in `tests/e2e`; config in `playwright.config.ts`. Uses `npm test` after `npm run dev` (and `npx playwright install` once).

## Data Model (Prisma, PostgreSQL)
- **User**: Single-owner pattern for now; all other models reference `userId`.
- **TransactionCategory**: Metadata/taxonomy for income and expense; system + user-created, controls active categories.
- **ExpenseCategory**: Legacy category table (mirrors transaction categories for expenses); kept in sync during bootstrap.
- **Expense**: Dated spend with optional attachment, goal linkage, recurrence, and account association; writes to `LedgerEntry` and `AccountTransaction` on create.
- **Income**: Positive inflows categorized via `TransactionCategory`; optional account link; supports recurrence.
- **UserAccount** & **AccountTransaction**: Cash/bank/investment accounts with typed transactions (debit/credit/transfer in/out) and cleared flags.
- **LedgerEntry**: Denormalized journal row for UI ledger views, linked to expenses when applicable.
- **Goal**: Savings or payoff targets with status, priority, and progress amounts.
- **VendorPayment**: Payables with status and due dates; optional account linkage.
- **UserSettings**: Currency preferences (primary, optional secondary).

## Core Request Flows
- **Initial load**: First API hit triggers `getPrimaryUserId()`, `ensureMetadataBootstrap()`, and `ensureStatementData()` to guarantee categories, settings, and seed data from `docs/stmnt_json`.
- **Create expense** (`POST /api/expenses`):
  1) Validate payload and resolve/auto-create expense category from metadata.
  2) Optional goal lookup; choose provided account or oldest account fallback.
  3) Persist `Expense` with attachment keys + recurrence.
  4) Append `LedgerEntry` mirror and `AccountTransaction` (debit).
  5) Return mapped expense and ledger DTOs for UI state update.
- **Accounts overview** (`GET /api/accounts`): Fetch accounts + transactions, aggregate balances (total/cleared/pending), and provide five most recent transactions per account.
- **Metadata management** (`GET/POST /api/metadata`): Read/write currency preferences and toggle active categories; system categories remain but can be deactivated for UI filtering.
- **Attachments** (`POST /api/attachments`): Accepts multipart upload, writes to `public/uploads`, and returns `{ key, url, name, size, type }` for attachment fields.

## Infrastructure & Runtime
- **Local DB**: `docker-compose.yml` provisions PostgreSQL 16 with named volume `personal-expense-v2-db`; defaults: db `personal_expense_v2`, user `advtryn`, password `.` on port 5442.
- **Environment**: `DATABASE_URL` must point to the Postgres instance; UI/server run with `PORT=5001`. `NEXT_PUBLIC_API_URL` defaults to the same host/port when co-hosted; override if API/worker split.
- **Deployment posture**: Designed to stay on personal hardware; recommended exposure through Cloudflare Tunnel + Access (see README). Next.js server can be run via `next start` or process manager; Postgres via Docker or managed instance.

## Notable Constraints / Gaps
- No authentication/authorization yet; all calls use the single seeded user.
- File uploads are local-only and unauthenticated; harden before internet exposure.
- Background jobs/cron not implemented; recurrence is informational only.
- Multi-tenant isolation not yet enforced; future auth should scope by `userId`.

## Extensibility Hooks
- Add auth middleware (Clerk/Auth.js/Lucia) and map identities to `User`.
- Move attachments to object storage (e.g., S3/MinIO) and gate presigned URLs.
- Introduce worker/cron service for reminders, recurring postings, and monthly snapshots (UI already models recurrence).
- Expand importers: `scripts/extract_categories.py` shows pattern for syncing spreadsheets; add CSV/Excel importers for ledger and income.
