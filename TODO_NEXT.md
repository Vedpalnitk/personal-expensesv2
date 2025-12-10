# Next Session Todo (personal expense console)

- Wire remaining flows into account transactions:
  - Investments: persist accountId, create CREDIT/DEBIT account_transaction as needed, and surface account selector in the investment dialog/table.
  - Peer transfers: map to account transactions (or enforce account selection) so balances stay accurate.
- Reconciliation: expand beyond “recent” to a checklist with filters (account, date range, status) and bulk clear.
- QA: exercise vendor payment account selection + reconciliation dialog in light theme; add regression tests where feasible.
- Quick starter: dev server runs on http://localhost:5112 (check `/tmp/personal-expense-dev.log`), balances via `/api/accounts`, clear via `/api/accounts/clear`, transfers via `/api/transfers`.
