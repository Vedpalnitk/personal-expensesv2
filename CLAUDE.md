# Sparrow Expenses - Claude Code Memory

## Project Overview

Personal/household expense tracking application with glassmorphic UI, multi-tenant architecture (folios), and AI-powered bank statement ingestion.

## Tech Stack

- **Frontend:** Next.js 16 (App Router), React 19, Tailwind CSS v4
- **Backend:** Next.js API Routes
- **Database:** PostgreSQL 16 + Prisma ORM
- **Auth:** Session-based (HTTP-only cookies for web, Bearer tokens for mobile)
- **AI/ML:** Anthropic Claude (primary), OpenAI GPT (fallback) for transaction classification
- **Testing:** Playwright E2E
- **Port:** 5001

## Directory Structure

```
├── apps/
│   ├── web/              # Main Next.js application
│   │   ├── src/app/      # App Router pages & API routes
│   │   ├── src/components/  # UI components (GlassPanel, StatusBadge, etc.)
│   │   ├── src/lib/      # Business logic (auth, folio, ai-ingestion, etc.)
│   │   ├── src/data/     # Category blueprints, mock data
│   │   └── src/generated/prisma/  # Generated Prisma client
├── archive/
│   └── native-apps/      # Archived native mobile codebases kept for reference
├── packages/
│   └── shared/           # @sparrow/shared - API types & contracts
├── prisma/
│   ├── schema.prisma     # Database schema
│   └── seed.ts           # Database seeding
├── scripts/              # Utility scripts (category extraction, db checks)
├── tests/e2e/            # Playwright tests
└── docs/                 # Documentation
```

## Key Files

- `apps/web/src/app/page.tsx` - Main dashboard (large file)
- `apps/web/src/app/globals.css` - Theme tokens (DO NOT modify gradients/glass tokens)
- `apps/web/src/lib/auth.ts` - Authentication (PBKDF2, sessions)
- `apps/web/src/lib/folio.ts` - Multi-tenant workspace logic
- `apps/web/src/lib/ai-ingestion.ts` - Bank statement parsing & LLM classification
- `apps/web/src/lib/metadata.ts` - Category taxonomy management
- `apps/web/src/lib/recurrence.ts` - Recurring transaction scheduling
- `apps/web/src/data/category-blueprints.json` - System category definitions
- `prisma/schema.prisma` - Database models

## Common Commands

```bash
npm run dev              # Start dev server (port 5001)
npm run build            # Build for production
npm run seed             # Seed database
npm test                 # Run Playwright tests
npm run sync:categories  # Sync categories from Excel spreadsheet

# Database
npx prisma generate      # Regenerate Prisma client
npx prisma migrate dev --name <name>  # Create migration
npx prisma db push       # Push schema changes (dev only)
```

## API Routes

### Auth
- `POST /api/auth/login` - Login
- `GET /api/auth/logout` - Logout
- `GET /api/auth/me` - Current user
- `POST /api/auth/setup` - Initial owner setup

### Transactions
- `GET/POST /api/expenses` - Expenses CRUD
- `GET/POST /api/income` - Income CRUD
- `GET/POST /api/investments` - Investments CRUD
- `POST /api/transfers` - Account transfers
- `GET /api/ledger` - Unified ledger view

### Accounts & Metadata
- `GET/POST/PUT/DELETE /api/accounts` - Account management
- `GET/POST /api/metadata` - Categories, currencies, settings

### Other
- `POST /api/imports` - AI-powered bank statement ingestion
- `GET/POST /api/goals` - Savings goals
- `GET/POST/PUT /api/vendor-payments` - Recurring bills/payables
- `GET/POST /api/budgets` - Monthly budgets
- `GET/POST /api/folios` - Multi-tenant workspaces

## Database Models (Key)

- **User** - Account with role (OWNER/ADMIN/MEMBER)
- **Folio** - Workspace for multi-tenant data isolation
- **Session** - Auth sessions (14-day TTL)
- **Expense/Income/Investment** - Transaction types with recurrence
- **LedgerEntry** - Unified journal entries
- **UserAccount** - Bank/card accounts (SAVINGS, DEPOSIT, INVESTMENT, CREDIT_CARD)
- **TransactionCategory** - Category taxonomy (INCOME/EXPENSE)
- **Goal** - Savings goals with status tracking
- **VendorPayment** - Bills/payables (PAID, DUE, SCHEDULED)
- **MonthlyGroupBudget** - Budget tracking by category group

## Auth Guards

```typescript
requireUser()          // Ensures authenticated user
requireRole()          // Checks UserRole (OWNER/ADMIN/MEMBER)
requireActiveFolio()   // Returns user + active folio
requireFolioRole()     // Checks FolioRole in workspace
```

## UI Conventions

- **Always use `GlassPanel`** for card containers
- **Use `StatusBadge`** for status indicators
- **Use theme tokens** from `globals.css` - never hardcode colors
- **Charts:** Use `EChartsChart` wrapper with `--chart-*` CSS vars
- **Toasts:** Use `ToastProvider` for notifications
- **Reference:** `apps/web/docs/UI_GUIDELINES.md` and `DESIGN_GUIDELINES.md`

## Important Patterns

### Creating Expenses
```typescript
// Always use Prisma.Decimal for currency
import { Prisma } from '@/generated/prisma';
amount: new Prisma.Decimal(value.toFixed(2))

// Always create ledger entry alongside expense
// See /api/expenses/route.ts for pattern
```

### Recurrence
```typescript
import { buildRecurrenceSchedule } from '@/lib/recurrence';
// Supports: WEEKLY, MONTHLY, QUARTERLY, YEARLY
// Respects month-end dates, limit by count or end date
```

### AI Ingestion
```typescript
import { ingestBankStatement } from '@/lib/ai-ingestion';
// Pipeline: Parse → Map account → Classify → Validate → Persist
// Supports: PDF (Chase, ICICI), CSV, text
// Always use dryRun: true for preview
```

## Environment Variables

```env
DATABASE_URL              # PostgreSQL connection
FRONTEND_PORT             # App port (default 5001)
AI_API_KEY                # Anthropic/OpenAI key
AI_MODEL_PRIMARY          # claude-3.5-sonnet
AI_MODEL_FALLBACK         # gpt-4o
CLOUDFLARE_TUNNEL_HOST    # Remote access domain
```

## Testing

```bash
npm test                           # Run all tests
npx playwright test auth.spec.ts   # Run specific test
```

Tests are in `tests/e2e/`. Config: `apps/web/playwright.config.ts`.

## Multi-Currency Support

- Users have primary + secondary currency
- Accounts have their own currency
- Budgets track per currency
- All amounts stored as Prisma.Decimal

## Folio (Workspace) System

- Users can create/join multiple folios
- All transaction data is scoped to active folio
- Roles: OWNER (full control) or MEMBER
- Auto-creates default folio for OWNER users

## Don't Forget

1. Run `npx prisma generate` after schema changes
2. Never modify glass/gradient tokens directly - create new variants
3. All data mutations should trigger toast notifications
4. Keep spreadsheet in sync: `npm run sync:categories`
5. Mobile apps use Bearer tokens, web uses cookies
6. Detailed agent guide: `Agent.md`
