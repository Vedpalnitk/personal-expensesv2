# Home Expenses Console

Glassmorphic private console for tracking personal household expenses, transfers, and renovation work. Built with the Next.js App Router, Tailwind v4, Prisma, and PostgreSQL so it can stay on your Mac and still be published securely through Cloudflare Tunnel.

## Stack
- **Next.js 16 (App Router)** for the UI + API routes
- **Tailwind CSS v4** for gradients + blur-heavy visuals
- **Prisma ORM** targeting your local PostgreSQL (<500 MB data set)
- **Dockerized PostgreSQL 16** instance dedicated to this repo
- **Cloudflare Tunnel + Access** to share the console with your family without exposing it publicly

## Local Setup
1. Copy the env template and adjust if you prefer different ports/credentials.
   ```bash
   cp .env.example .env
   ```
2. Boot the dedicated PostgreSQL instance (defaults: db `home_expenses_v2`, user `advtryn`, password `.`, port `5442`).
   ```bash
   docker compose up postgres -d
   ```
   - Use `docker compose logs -f postgres` to check readiness or `docker compose down` to stop it.
3. Install dependencies (first run may take a while because of network restrictions).
   ```bash
   npm install
   ```
4. Generate the Prisma client, run migrations, and seed optional mock data.
   ```bash
   npx prisma migrate dev --name init
   npm run seed
   ```
5. Boot the dev server (runs on port **5112** by default).
   ```bash
   npm run dev
   ```
6. Visit `http://localhost:5112` — you should see the dashboard that mirrors the household spreadsheet used for the seed data.
7. When wiring up backend/worker services, expose them on port **5111** so the front end can call `NEXT_PUBLIC_API_URL` (`http://localhost:5111`).

## Metadata & Categories
- Visit `/metadata` to configure currencies **and** fully manage your income/expense taxonomy. You can rename the seeded entries that come from `docs/Home Expenses.xlsx`, add custom categories under either Income or Expense, and those changes immediately sync with Prisma’s `ExpenseCategory` table so every form/list reflects your choices.
- The category list is sourced from `docs/Home Expenses.xlsx`. To refresh it after updating the spreadsheet, run `npm run sync:categories` (which executes `scripts/extract_categories.py`) and commit the regenerated `src/data/category-blueprints.json`.

## Database Model
`prisma/schema.prisma` defines:
- `House`, `Floor`, `Expense`, `ExpenseShare` for split logic from the legacy spreadsheet
- `Payment` for the ledger shown in the “Payments between family members” tab
- `Project` data for larger household upgrades
- `User` + `UserFloor` so you can connect auth later (Clerk/Auth.js or even OTPs)

Run `npx prisma studio` anytime to edit the data with a table view.

## Cloudflare Tunnel Notes
1. Install `cloudflared` and authenticate once (`cloudflared tunnel login`).
2. Create a named tunnel dedicated to the console and point it to `http://localhost:3000`:
   ```bash
   cloudflared tunnel create home-expenses-console
   cloudflared tunnel route dns home-expenses-console homeexpenses.yourdomain.com
   cloudflared tunnel run home-expenses-console --url http://localhost:3000
   ```
3. Protect the hostname with **Cloudflare Access** so only whitelisted Gmail/Microsoft accounts can sign in.
4. When you are ready to host 24×7, run the Next.js app via `pm2`/`systemd` or a lightweight Docker Compose stack (Next.js + Postgres + optional MinIO for receipts) and keep the tunnel running as a service.

## Next Steps
- Lock down auth (Clerk, Lucia, or Supabase Auth), add middleware to guard API routes, and map users to household groups via the `UserFloor` table.
- Import the real historical ledger/vendor data (either via CSV importer or Prisma scripts) so the UI reflects the live spreadsheet, not just the seed data.
- Build CSV/Excel importers so existing ledger files can be uploaded directly.
- Add automation jobs (Node cron or Temporal) to remind family members when payables exceed a threshold and to snapshot balances monthly.

The `docs/` images remain untouched if you ever need to reference the legacy formulas again.

## Testing
1. Install the Playwright browsers once: `npx playwright install`
2. Start the dev server (or point `PLAYWRIGHT_BASE_URL` at your running host): `npm run dev`
3. In a second terminal, execute the suite: `npm test`

Tests live under `tests/e2e/` and cover dashboard rendering, adding expenses, and both payment scenarios. Traces/videos are captured on the first retry to simplify debugging failures.
