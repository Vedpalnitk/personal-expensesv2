# Work in Progress — Recurrence + Investment Modal

## Current state
- Recurrence normalized across income, expenses, and investments; UI dropdowns and add handlers now use `recurrence` only (defaulting to `NONE`) and strip legacy `isRecurring` when loading data.
- Recurrence persisted end-to-end: Prisma schema + migration + seed, expenses/income APIs accept/return `recurrence`, and Prisma client regenerated.
- Add dialogs styled consistently; recurrence select added to payments dialog (peer + vendor) and expense form, duplicate recurrence removed from investment form.
- Income:
  - Ledger rows use recurrence dropdowns.
  - Add Income form includes recurrence selection; new entries persist that value in state.
  - API writes recurrence.
- Expenses:
  - Table rows use recurrence dropdowns.
  - Add Expense form includes recurrence selection; new entries persist that value in state.
  - API writes recurrence.
- Investments:
  - CTA uses Sparkles icon; opens modal (not inline).
  - Add Investment form has auto-filled description (account + amount) plus recurrence dropdown.
  - Investment log shows description and recurrence dropdown.
  - Entries are still client-side only (no API).
- `npm run lint` passes.

## To finish
1) Run/post a DB migration (`20251122100000_add_recurrence`) in environments and backfill existing rows if needed.
2) Add tests around recurrence selection (income/expense/investment) and API payloads.

## Notes
- Investment entries remain in-memory only; no API exists yet.
- Description auto-fill for Investment form is in place; user can edit.
- Recurrence dropdown labels: “One-time”, “Weekly”, “Monthly”, “Quarterly”, “Yearly”.

## Next up (multi-account balances + reconciliation)
- Model: add account-scoped transactions (or at minimum `accountId` on expenses/ledger) and an `account_transaction` table with `type` (DEBIT/CREDIT/TRANSFER), `cleared` flag, `statementDate`, and `reference`.
- API: expose `/api/accounts` with balances (cleared/uncleared), `/api/transfers` for account-to-account moves, and reconciliation endpoints to mark ledger lines cleared.
- UI: “Accounts” panel showing per-account balance + toggle for cleared vs. available; transfer dialog; reconciliation checklist to match statements.
- Data migration: seed opening balances per account and backfill existing expenses/income with a default account.
- Tests: Playwright flows for creating transfers and clearing transactions; unit tests for balance math.
