# iOS Native App Detailed Plan (SwiftUI + Liquid Glass)

Date: 2026-02-07  
Status: Final planning baseline for implementation

## 1) Repository and product status
- Legacy codebases are archived:
  - `archive/native-apps/ios` (`archive/native-apps/ios/ARCHIVED.md`)
  - `archive/native-apps/android` (`archive/native-apps/android/ARCHIVED.md`)
- This iOS-native plan is itself now archived under `archive/native-apps/ios-native`.
- Source UX baseline: Playwright walkthrough of the live web app at `http://127.0.0.1:5001`.

## 2) Product goals
- Deliver one coherent financial product across web and iOS.
- Preserve feature and behavior parity where it affects meaning and trust.
- Adapt presentation for iPhone ergonomics without changing business logic.
- Ship fast-entry flows and decision-grade insights in v1.

## 3) Final information architecture (5 tabs)
No dedicated Add tab. A global FAB handles all create flows.

### Tab 1: Home
Primary purpose: quick financial health snapshot.

Showcase:
- Net worth.
- Cash position.
- Income vs Expense (current month).
- Net delta (month).
- Smart insights.
- Recent transactions (top 5-10).
- Budget health snapshot.
- Goals progress snapshot.

### Tab 2: Ledger
Primary purpose: full day-to-day transaction control.

Showcase:
- Unified ledger list (all transaction types).
- Filter chips: month, account, type.
- Search by text/category/account.
- Segments: All, Expenses, Income, Investments, Transfers, Remittances.
- Row-level detail/edit flows.

### Tab 3: Insights
Primary purpose: deeper analytics currently represented by web dashboard tiles.

Showcase:
- Expense timeline.
- Cashflow bridge.
- Investment mix.
- Spending calendar.
- Category treemap or ranked category bars.
- Weekly spend rhythm.
- Cash runway.
- Category spike detection.

### Tab 4: Plan
Primary purpose: forward planning and targets.

Showcase:
- Budget vs Spend by group/category.
- Remaining budget and over-budget flags.
- Goals list with progress, target date, and priority.
- Goal detail with update-progress actions.

### Tab 5: Settings
Primary purpose: account and system configuration.

Showcase:
- Profile basics.
- Currency settings (primary + secondary).
- Accounts management.
- Income category management.
- Expense category management.
- App preferences (theme/motion/notifications).

## 4) Global quick action (FAB)
- Visible on `Home`, `Ledger`, `Insights`, `Plan`.
- Opens `LGQuickActionSheet` with:
  - Add Expense
  - Add Income
  - Add Investment
  - Add Transfer
  - Add Remittance
- Form-level parity with web:
  - amount, currency, date, account, category/group, description, notes, recurrence.

## 5) Dual-currency contract
Same model as web. No divergence.

- `baseCurrency` (primary):
  - Canonical reporting currency.
  - Used for KPIs, budgets, goals, and aggregate analytics.
- `displayCurrency` (secondary, optional):
  - Shown in parallel on major KPIs and key amounts.
- Transaction/account native currency is always preserved.
- Conversion metadata must include:
  - fx rate source/time
  - conversion timestamp
  - rounded converted value used for UI

Display rules:
- Home/Insights/Plan KPI tiles show primary and optional secondary.
- Ledger list shows native amount first; detail screen includes converted values.
- Settings controls are identical in meaning to web currency settings.

## 6) Cross-platform consistency contract (web + iOS)
Users should feel they are using one product on two surfaces.

Must match web:
- Vocabulary and labels (`Ledger`, `Moneyflow`, `Goals`, `Budget vs Spend`).
- Domain semantics and API payload meanings.
- KPI formulas and rounding behavior.
- Timezone and month-boundary handling.
- Validation rules in forms.
- Category/group naming and status handling.

Can differ from web:
- Navigation chrome (tab bar vs web sidebar).
- List/card composition and chart density.
- Modal/sheet presentation patterns.

Parity governance:
- Maintain a web-to-iOS feature matrix before each release.
- Any intentional mismatch requires explicit note in release checklist.

## 7) Feature scope
### v1 (must ship)
- Auth: login, session restore, logout.
- Home: KPI summary + insights + recent activity.
- Ledger: unified transaction list + filters/search + detail/edit.
- Quick actions: all 5 create flows.
- Insights: chart suite for spending/cashflow/investments.
- Plan: budgets and goals create/update flows.
- Settings: profile/currency/accounts/categories.

### v1.1 (deferred)
- Statement ingestion UX and ingestion run history.
- Folio/member management.
- Admin/export tooling.
- Full offline conflict resolution.

## 8) Screen-level detail
### 8.1 Home
- Header: selected month + account context.
- KPI strip:
  - Net worth
  - Cash available
  - Net month delta
- Insight cards:
  - Smart insights text module
  - Income vs Expense mini trend
  - Budget health card
  - Goals progress card
- Recent transactions block with "View all" to Ledger.

### 8.2 Ledger
- Sticky filter row (month/account/type/search).
- Segmented control for transaction types.
- Transaction row:
  - icon/type, title, category/group, account, date
  - primary amount, optional converted secondary amount
- Detail view:
  - full field set
  - edit/delete where API supports it
  - attachments for expenses (if endpoint enabled)

### 8.3 Insights
- Section 1: cashflow and trend
  - Income vs Expense trend
  - Cashflow bridge
- Section 2: spending behavior
  - Expense timeline
  - Category distribution (treemap/bars)
  - Weekly rhythm
  - Spending calendar
- Section 3: investment and risk signals
  - Investment mix
  - Cash runway
  - Category spike alerts

### 8.4 Plan
- Budgets:
  - month selector
  - budget vs actual by category/group
  - over-budget indicators and remaining balance
  - edit budget sheet
- Goals:
  - list with progress ring, status, target date, priority
  - create goal and update-progress flows

### 8.5 Settings
- Profile: account identity and sign-out.
- Currency: primary + optional secondary.
- Accounts: add/edit/archive account records.
- Categories:
  - income categories (active/inactive)
  - expense groups and subcategories (active/inactive)
- App preferences:
  - theme mode
  - reduced motion preference
  - notification toggles

## 9) API surface for v1
- Auth:
  - `/api/auth/login`
  - `/api/auth/me`
  - `/api/auth/logout`
- Transactional data:
  - `/api/expenses`
  - `/api/income`
  - `/api/investments`
  - `/api/transfers`
  - `/api/remittances`
  - `/api/ledger`
- Planning:
  - `/api/budgets`
  - `/api/goals`
  - `/api/goals/[id]`
- Metadata/config:
  - `/api/metadata`
  - `/api/metadata/categories`
  - `/api/accounts`

## 10) Technical architecture
### 10.1 Stack
- SwiftUI + Swift Concurrency (`async/await`).
- `URLSession` + typed request/response DTOs.
- SwiftData for non-authoritative local cache and UI continuity state.

### 10.2 Module layout
- `AppCore`: app bootstrap, routing, app lifecycle.
- `FoundationKit`: network, auth/session, DTO mapping, persistence adapters.
- `DesignSystem`: tokens, Liquid Glass primitives, chart styling.
- `Features/Home`
- `Features/Activity`
- `Features/Insights`
- `Features/Plan`
- `Features/Settings`
- `Features/QuickActions`

### 10.3 State model
- App-wide state:
  - authenticated session
  - selected month
  - selected account scope
  - currency display preferences
- Feature-level state:
  - loading/empty/error flags
  - screen-local filters and sort
  - optimistic mutation state for quick edits

## 11) Liquid Glass design system
### 11.1 Visual principles
- Frosted translucent surfaces with clear depth hierarchy.
- High readability first; visual effects are secondary.
- Glow and motion reserved for interaction feedback, not decoration.

### 11.2 Core components
- `LGPanel`
- `LGTabBar`
- `LGFloatingActionButton`
- `LGQuickActionSheet`
- `LGStatTile`
- `LGFilterChip`
- `LGChartCard`
- `LGTextField`
- `LGLoadingState`
- `LGEmptyState`
- `LGErrorState`

### 11.3 Accessibility and fallback
- Respect Reduce Transparency.
- Respect Reduce Motion.
- Minimum tap target 44x44.
- VoiceOver labels and value hints on KPI tiles and chart summaries.

### 11.4 Ledger-derived app standards (required)
- Typography baseline for every tab:
  - Card title: `16 / semibold / default`
  - Body: `16 / light / default`
  - Control labels: `14 / light / default`
  - Meta/helper: `13 / light / default`
  - Primary amount: `18 / light / rounded` with monospaced digits
  - Compact numeric: `14 / light / rounded` with monospaced digits
  - Status chips: `11.5 / light / rounded`
  - Caption: `caption2 / light`
- Ledger control rail pattern is the global pattern:
  - compact pill search
  - icon-only filter and sort pills (expand inline, no modal by default)
  - currency segmented pill aligned right
- Transaction row composition (reused for list-heavy tabs):
  - left semantic dot
  - title and metadata stack
  - right-aligned amount
  - status chip anchored low-right to avoid truncating title
- Readability rules:
  - avoid one-off font sizes unless required by hierarchy
  - avoid low-contrast muted text below the 13pt metadata standard
  - keep control labels and chip text legible in both night and light modes

## 12) Quality gates and testing
- Unit tests:
  - API adapters
  - ViewModels and mapping logic
  - budget/goal and dual-currency calculations
- UI tests:
  - auth entry
  - quick-action create flows
  - activity filtering
  - goal progress updates
- Parity tests:
  - compare iOS KPI outputs vs web outputs from same dataset

Definition of done for v1:
- All scoped tabs and flows are implemented.
- No P0/P1 crashes in QA.
- KPI and currency parity checks pass.
- Accessibility checks pass for core paths.

## 13) Delivery plan (6 weeks)
1. Week 1: foundation and shell
- Historical plan target: scaffold `archive/native-apps/ios-native` (originally `apps/ios-native`).
- App container, auth session, tab shell, global FAB.

2. Week 2: Home vertical slice
- KPI tiles, smart insights, recent transactions, month/account context.

3. Week 3: Ledger + quick action flows
- Unified ledger, filters/search, detail/edit.
- Expense/income/investment/transfer/remittance create flows.

4. Week 4: Insights
- Build chart modules and metric pipelines.
- Optimize rendering/performance for chart-heavy screens.

5. Week 5: Plan + Settings
- Budgets and goals flows.
- Currency/accounts/categories/settings management.

6. Week 6: hardening and beta
- Accessibility pass, bug burn-down, performance profiling.
- TestFlight candidate and release checklist.

## 14) Implementation starting checklist
1. Historical checklist target: create `archive/native-apps/ios-native` module folders.
2. Define shared API DTOs for all v1 endpoints.
3. Implement tab shell + global FAB + quick action sheet.
4. Build Home and Ledger as first two production slices.
5. Add parity matrix (web tile -> iOS location -> status) in this doc.
