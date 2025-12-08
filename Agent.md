  # Agents Guide

  The Home Expenses Console already runs as a glassmorphic control center. This document tells every contributing agent
  **what to protect, what they own, and how to collaborate without ever changing the established UI theme** that is
  described in `docs/UI_GUIDELINES.md` and enforced through the tokens in `src/app/globals.css`.

  ## Architecture Snapshot

  - **UI stack:** Next.js App Router (`src/app`), Tailwind v4 tokens, shared `GlassPanel`, `StatusBadge`, and
  `ToastProvider` primitives.
  - **Domain data:** Prisma schema (`prisma/schema.prisma`) feeding API routes under `src/app/api/**`. Prisma client is
  generated into `src/generated/prisma`.
  - **Seed + fixtures:** Spreadsheet-derived mocks in `src/data/mock.ts` plus Prisma seeds (`prisma/seed.ts`). Category
  blueprints mirror `docs/Home Expenses.xlsx`.
  - **Ops:** Dockerized PostgreSQL via `docker-compose.yml`, Cloudflare Tunnel for secure remote sharing (see README).
  - **Testing:** Playwright (`tests/e2e`, `playwright.config.ts`) with `npm test`.

  ## Agent Profiles

  ### 1. Glass Console UI Agent (Theme Guardian)

  **Mission:** Ship features inside the existing aurora/glass visual identity. Never edit or override gradients, glass
  tokens, or typography outside of the variables that already exist in `src/app/globals.css`. When in doubt, reference
  `docs/UI_GUIDELINES.md` and `DESIGN_GUIDELINES.md`.

  - **Entry points:** `src/app/page.tsx` orchestrates the single-page dashboard and fetches `/api/expenses`, `/api/vendor-
  payments`, `/api/goals`, and `/api/ledger` during bootstrap. Nested routes such as `src/app/metadata/page.tsx` provide
  auxiliary editors.
  - **Panels & components:** Always wrap new sections in `GlassPanel` variants (`src/components/glass-panel.tsx`).
  Colors and shadows must come from variant tokens—do not introduce ad-hoc Tailwind colors. Status chips should reuse
  `StatusBadge` to keep credit/debit semantics consistent.
  - **Theme handling:** Respect the `theme` state + `window.localStorage` logic already present in `src/app/page.tsx`. If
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
  - **Helpers:** Always call `getPrimaryUserId` (`src/lib/user.ts`) so a default record exists, and
  `ensureMetadataBootstrap` (`src/lib/metadata.ts`) so taxonomy rows mirror `src/data/category-blueprints.json`. Currency
  defaults and metadata slugs are derived there—do not duplicate that logic.
  - **Routes:** API handlers live under `src/app/api/**`. Follow the patterns in `src/app/api/expenses/route.ts`, `src/app/
  api/goals/route.ts`, and `src/app/api/vendor-payments/route.ts`:
    - Validate payloads early and respond with `NextResponse.json({ error }, { status: 400/500 })` on failure.
    - Use `Prisma.Decimal(amount.toFixed(2))` when persisting currency values.
    - Keep serialization helpers (e.g., `mapExpense`, `mapGoal`, `mapVendorPayment`) colocated in the route file.
  - **Attachments:** The upload endpoint (`src/app/api/attachments/route.ts`) writes to `public/uploads` via `src/lib/
  storage.ts`. If you add new storage surfaces, surface them through that helper so file paths stay predictable.
  - **Ledger symmetry:** Whenever a mutation creates an expense, ensure a ledger entry is added (see the POST handler in `/
  api/expenses`). If you introduce new transaction types, detail how ledger synchronization works inside this doc.

  ### 3. Metadata & Taxonomy Agent

  **Mission:** Keep currencies and category vocabularies in sync with the spreadsheet source without disturbing runtime
  data or UI theming.

  - **Sources of truth:** `docs/Home Expenses.xlsx` feeds `src/data/category-blueprints.json` through `scripts/
  extract_categories.py`. Any change to the spreadsheet requires running `npm run sync:categories` and committing the
  regenerated JSON.
  - **UI tooling:** `src/app/metadata/page.tsx` is the admin surface. It loads `/api/metadata` to show grouped categories,
  allows inline renames, and POSTs currency updates. Do not bypass this page—extend it if you need extra management
  features.
  - **API contract:** `/api/metadata` and `/api/metadata/categories` rely on enums from Prisma (`CategoryKind`,
  `Currency`). Maintain slug uniqueness via `slugify` helpers in `src/lib/metadata.ts`.
  - **Guardrails:** If you add new metadata kinds or category groups, document how they map back to blueprint groups so the
  `groupCategoriesByGroup` helper keeps working.

  ### 4. Automation & Ops Agent

  **Mission:** Provide reproducible environment setup and background jobs without diverging from the documented workflow.

  - **Local environment:** Follow the README flow (`cp .env.example .env`, `docker compose up postgres`, `npm install`,
  `npx prisma migrate dev`, `npm run seed`, `npm run dev`). All scripts assume Postgres on port 5442 and app on port 5112—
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

  ## Collaboration & Guardrails

  - **Theme immutability:** No agent may change gradients, blur levels, or typography outside of `globals.css` and the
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
  npm run dev          # Next.js dev server on http://localhost:5112
  docker compose up postgres -d
  npx prisma migrate dev --name <change>
  npm run seed
  npm test             # Playwright e2e
  npm run sync:categories

  Keep this guide synced with the codebase so every agent knows the boundaries—especially the non-negotiable UI theme.
