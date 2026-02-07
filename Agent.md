  # Agents Guide

  The Home Expenses Console already runs as a glassmorphic control center. This document tells every contributing agent
  **what to protect, what they own, and how to collaborate without ever changing the established UI theme** that is
  described in `apps/web/docs/UI_GUIDELINES.md` and enforced through the tokens in `apps/web/src/app/globals.css`.

  ## Architecture Snapshot

  - **UI stack:** Next.js App Router (`apps/web/src/app`), Tailwind v4 tokens, shared `GlassPanel`, `StatusBadge`, and
  `ToastProvider` primitives.
  - **Domain data:** Prisma schema (`prisma/schema.prisma`) feeding API routes under `apps/web/src/app/api/**`. Prisma client is
  generated into `apps/web/src/generated/prisma`.
  - **Seed + fixtures:** Spreadsheet-derived mocks in `apps/web/src/data/mock.ts` plus Prisma seeds (`prisma/seed.ts`). Category
  blueprints mirror `apps/web/docs/Home Expenses.xlsx`.
  - **Ops:** PostgreSQL for storage, Cloudflare Tunnel for secure remote sharing (see README).
  - **Testing:** Playwright (`tests/e2e`, `apps/web/playwright.config.ts`) with `npm test`.

  **AI/LLM selection:** Default to a high-context model with strong tool-use for financial data. Prefer `claude-3.5-sonnet`
  for statement parsing + classification (best price-to-quality, strong structured output), with `gpt-4o` as a validated
  fallback. Route via a provider that supports JSON mode, rate limits, and encrypted transport. Keep prompt/response
  payloads off logs; redact PII before persistence.

  ## Agent Profiles

  ### 1. Glass Console UI Agent (Theme Guardian)

  **Mission:** Ship features inside the existing aurora/glass visual identity. Never edit or override gradients, glass
  tokens, or typography outside of the variables that already exist in `apps/web/src/app/globals.css`. When in doubt, reference
  `apps/web/docs/UI_GUIDELINES.md` and `DESIGN_GUIDELINES.md`.

  - **Entry points:** `apps/web/src/app/page.tsx` orchestrates the single-page dashboard and fetches `/api/expenses`, `/api/vendor-
  payments`, `/api/goals`, and `/api/ledger` during bootstrap. Nested routes such as `apps/web/src/app/metadata/page.tsx` provide
  auxiliary editors.
  - **Panels & components:** Always wrap new sections in `GlassPanel` variants (`apps/web/src/components/glass-panel.tsx`).
  Colors and shadows must come from variant tokens—do not introduce ad-hoc Tailwind colors. Status chips should reuse
  `StatusBadge` to keep credit/debit semantics consistent.
  - **Charts:** Use the `EChartsChart` wrapper (`apps/web/src/components/charts/echarts-chart.tsx`) and the `--chart-*` CSS tokens
  in `apps/web/src/app/globals.css` so light/dark themes stay aligned.
  - **Smart Insights panel:** The dashboard must include a `Smart Insights` panel powered by AI summaries of spending
  history. Use existing card primitives, keep theme tokens, and source insights via the AI service described below.
  - **Theme handling:** Respect the `theme` state + `window.localStorage` logic already present in `apps/web/src/app/page.tsx`. If
  you add controls, they must call the existing setter so the `html[data-theme]` switch defined in `globals.css` can do
  the work.
  - **Data plumbing:** Keep hook-driven state updates colocated (e.g., `useMemo` groupings for monthly trends, breakdowns,
  alerts). Mutations must trigger toast notifications through `ToastProvider`.
  - **Accessibility:** Follow the `UI_GUIDELINES` section on focus states and readable metrics. This is especially critical
  when adding tables or modals.

  ### 2. Data & API Agent (Prisma Steward)

  **Mission:** Maintain coherent domain models and server APIs that feed the UI while keeping behavior predictable for the
  UI agent.

  - **Schema ownership:** `prisma/schema.prisma` defines currencies, goals, vendor payments, ledger entries, metadata
  categories, and user settings. Schema updates require matching migration + regenerated client (`npx prisma generate`)
  and, if needed, seeding logic in `prisma/seed.ts`.
  - **Helpers:** Always call `getPrimaryUserId` (`apps/web/src/lib/user.ts`) so a default record exists, and
  `ensureMetadataBootstrap` (`apps/web/src/lib/metadata.ts`) so taxonomy rows mirror `apps/web/src/data/category-blueprints.json`. Currency
  defaults and metadata slugs are derived there—do not duplicate that logic.
  - **Routes:** API handlers live under `apps/web/src/app/api/**`. Follow the patterns in `apps/web/src/app/api/expenses/route.ts`, `apps/web/src/app/
  api/goals/route.ts`, and `apps/web/src/app/api/vendor-payments/route.ts`:
    - Validate payloads early and respond with `NextResponse.json({ error }, { status: 400/500 })` on failure.
    - Use `Prisma.Decimal(amount.toFixed(2))` when persisting currency values.
    - Keep serialization helpers (e.g., `mapExpense`, `mapGoal`, `mapVendorPayment`) colocated in the route file.
  - **Attachments:** The upload endpoint (`apps/web/src/app/api/attachments/route.ts`) writes to `public/uploads` via `apps/web/src/lib/
  storage.ts`. If you add new storage surfaces, surface them through that helper so file paths stay predictable.
  - **Ledger symmetry:** Whenever a mutation creates an expense, ensure a ledger entry is added (see the POST handler in `/
  api/expenses`). If you introduce new transaction types, detail how ledger synchronization works inside this doc.
  - **Recurrence bounds:** Income/expense/investment now store `recurrenceEndDate` + `recurrenceCount`; APIs expand recurring
  entries at creation time using `apps/web/src/lib/recurrence.ts` and persist bounds on each generated row.
  - **IAM:** Users now carry roles (`OWNER`, `ADMIN`, `MEMBER`) with session-backed auth, enforced by middleware + `requireUserId`
  in APIs. Login/setup routes live under `/api/auth/*`.

  - **AI ingestion architecture:** Bank statement ingestion flows through `apps/web/src/app/api/imports` (new) to `apps/web/src/lib/ai-
  ingestion.ts`:
    - Parse: extract text from PDF/CSV/OFX to normalized rows (account holder, account number, currency, date, amount,
      description, reference).
    - Account mapping: LLM-classify the statement to an internal account using deterministic prompts + validation against
      known account IDs; reject if confidence is low.
    - Transaction classification: send batched rows to the LLM with schema-bound JSON output (income/investment/expense
      categories, tags, notes). Always run model output through strict zod validation before writes.
    - Persistence: write transactions to `ledger`/`expenses` tables with `Prisma.Decimal` and upsert vendor metadata; log
      trace IDs only (no statement text) for auditability.
    - Metadata refresh: call `ensureMetadataBootstrap` first, then update category usage counts and dynamic metadata
      attributes (e.g., top vendors per category) in a single transaction to avoid drift.

  ### 3. Metadata & Taxonomy Agent

  **Mission:** Keep currencies and category vocabularies in sync with the spreadsheet source without disturbing runtime
  data or UI theming.

  - **Sources of truth:** `apps/web/docs/Home Expenses.xlsx` feeds `apps/web/src/data/category-blueprints.json` through `scripts/
  extract_categories.py`. Any change to the spreadsheet requires running `npm run sync:categories` and committing the
  regenerated JSON.
  - **UI tooling:** `apps/web/src/app/metadata/page.tsx` is the admin surface. It loads `/api/metadata` to show grouped categories,
  allows inline renames, and POSTs currency updates. Do not bypass this page—extend it if you need extra management
  features.
  - **API contract:** `/api/metadata` and `/api/metadata/categories` rely on enums from Prisma (`CategoryKind`,
  `Currency`). Maintain slug uniqueness via `slugify` helpers in `apps/web/src/lib/metadata.ts`.
  - **Guardrails:** If you add new metadata kinds or category groups, document how they map back to blueprint groups so the
  `groupCategoriesByGroup` helper keeps working.
  - **Dynamic metadata updates:** When AI classification introduces new category usage, ensure metadata counts and
  frequently used tags are updated in one transaction; never let AI create new categories without explicit admin review.

  ### 4. Automation & Ops Agent

  **Mission:** Provide reproducible environment setup and background jobs without diverging from the documented workflow.

  - **Local environment:** Follow the README flow (`cp .env.example .env`, `npm install`,
  `npx prisma migrate dev`, `npm run seed`, `npm run dev`). All scripts assume Postgres on port 5442 and app on port 5001—
  coordinate changes here and in `.env`.
  - **Seeds & sync jobs:** Extend `prisma/seed.ts` for any baseline data. Batch imports from spreadsheets should live in
  `scripts/` and emit structured JSON or Prisma writes (see `scripts/extract_categories.py` for style).
  - **Tunnels & hosting:** Only expose the dev server through Cloudflare Tunnel/Access as written in README—never add plain
  `ngrok` or insecure sharing instructions. Document new ops steps here before committing.
  - **Cron/Workers:** If you add notification jobs (e.g., payable reminders), describe their triggers, APIs, and expected
  outputs in this doc so other agents know how UI surfaces will consume them.

  ### 5. Testing Agent

  **Mission:** Prove that regressions are caught through Playwright while respecting the glass UI.

  - **Stacks & commands:** Tests live in `tests/e2e`. Use `npm test` (Playwright) with the base URL defined via
  `PLAYWRIGHT_BASE_URL` or the default dev server. Install browsers with `npx playwright install` once.
  - **Scenarios to cover:** Dashboard render, adding expenses/payments, metadata edits, and theme toggles. When new UI/flow
  is added, expand coverage to include success + failure states plus toast visibility.
  - **Artifacts:** Traces/videos are enabled on retry (see README). Attach them to bug reports so UI agents can reproduce
  issues without restyling the app.

  ### 6. AI Ingestion & Insights Agent

  **Mission:** Operate and evolve the LLM-driven ingestion and insights stack without compromising security or data
  quality.

  - **Models:** Primary `claude-3.5-sonnet` with JSON output for structure; fallback `gpt-4o` behind the same interface.
    Keep model choice configurable via env vars and version-pin prompts.
  - **Pipelines:** Run ingestion as an idempotent job: extract → normalize → account map → classify → validate → persist.
    Implement rate limiting and retry with exponential backoff; cap batch sizes to avoid context bloat.
  - **Smart Insights:** Generate daily summaries (cashflow deltas, top categories/vendors, anomalies) and store normalized
    insights for the UI panel to render. Never store raw model prompts/responses containing PII.
  - **Security & compliance:** Redact PANs/account numbers before LLM calls, sign requests, and ensure transport is TLS.
    Enforce data residency if required by deployment target. Keep an audit trail of model version + prompt hash + trace ID.
  - **Evaluation:** Maintain regression prompts and golden statements under `tests/ai-fixtures`. Add automated validators
    to ensure classifications align with existing categories and currency rules.

  ## Collaboration & Guardrails

  - **Theme immutability:** No agent may change gradients, blur levels, or typography outside of `apps/web/src/app/globals.css` and the
  design docs. If a variant is missing, create a new token first—never hardcode values in JSX or Tailwind classes.
  - **Single source of truth:** If data lives in Prisma, API handlers must fetch it rather than duplicating mock constants
  in the UI (aside from initial empty states). Likewise, spreadsheets must funnel through `scripts/` before entering the
  app.
  - **Definition of Done:** New work ships only when (1) the relevant agent section above is updated if responsibilities
  change, (2) `npm run lint`/`npm test` pass, (3) seed + README instructions remain accurate, and (4) UI snapshots match
  the existing theme across dark/light modes.
  - **Change logging:** When an agent adds new capabilities (e.g., automation job, metadata field), append a short note to
  this file under the related section so future agents inherit the context.

  ## Product Backlog (personal expense console)

  - Capture: quick add for expenses/income/transfers, recurring rules, splits, receipt attachments, vendor/payee search,
    tags/notes, multi-currency with FX per account.
  - Accounts: multiple wallets/banks/cards, opening balances, transfers between accounts, reconciliation for uncleared
    items, credit card statement/closing day + payoff tracking.
  - Categories/budgets: editable category tree, weekly/monthly budgets with alerts, envelope/sinking funds, rollovers,
    goals.
  - Insights: timeline and category breakdowns, cashflow, burn rate, recurring vs one-time, top vendors, anomaly/spike
    flags, trends vs prior periods.
  - Filters/search: date, category, account, amount ranges, tag/vendor/text search, saved views.
  - Imports/exports: CSV/Excel import, bank/OFX parsing when possible, bulk edits, export/backup/restore.
  - Reminders/automation: bill-due reminders, rule engine (vendor → category/tag), autopost recurring, notifications.
  - Collaboration/security: multi-user/household roles, audit trail, passcode/biometric lock, local-only with optional
    sync, encryption at rest/in transit.
  - UX polish: keyboard-first add dialog, mobile-friendly layout, undo/snackbar, quick actions, refined currency switcher.
  - Integrations: API/webhooks, bank aggregators (where allowed), cloud storage for receipts, tax-prep exports.

  Pending in the portal today: true multi-account balances + reconciliation, budgets/envelopes, imports/exports, rule-
  based categorization, reminders/notifications, passcode/lock, audit trails, and attachment storage beyond local uploads.

  ## Quick Reference Commands

  ```bash
  npm run dev          # Next.js dev server on http://localhost:5001
  createdb personal_expense_v2
  npx prisma migrate dev --name <change>
  npm run seed
  npm test             # Playwright e2e
  npm run sync:categories

  Keep this guide synced with the codebase so every agent knows the boundaries—especially the non-negotiable UI theme.
