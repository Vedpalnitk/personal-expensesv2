# Sparrow Mobile Design Guidelines

## Objective

Build the Flutter app as a direct mobile adaptation of the Sparrow web portal. The web app defines the product language, panel hierarchy, chart family, and financial semantics.

## Non-negotiables

- Use the same visual identity as web: deep blue atmospheric background, layered radial glows, glass panels, luminous borders, and high-contrast financial typography.
- Keep the same panel names and dashboard modules already visible on web.
- Use the same semantic color meaning:
  - emerald for positive / inflow
  - rose for negative / spend
  - cyan / cobalt for informational and analytical surfaces
  - amber for warning / due / caution
- Preserve dual-currency presentation rules from web.

## Core tokens to port from web

### Background

- Base gradient: dark navy to bright cyan-blue atmosphere.
- Overlay glows: top-left white bloom, top-right warm amber bloom, bottom-left cyan bloom.

### Panel family

- `graphite`: default analytical container
- `aurora`: highlighted overview and summary panels
- `midnight`: high-emphasis, high-energy surfaces
- `cobalt`: data-heavy secondary analytics
- `sunset`: bills, warnings, payables, bridge-style summaries
- `rose`: accent and anomaly callouts

### Typography

- Current web-aligned font: `Inter`.
- Reserve `Geist Sans` only when the web app actually ships it; do not diverge on mobile early.
- Large metric numerals should use tight tracking with semibold emphasis.
- Financial numbers should use tabular figures so balances and chart values align cleanly.
- Uppercase microcopy labels should sit in the `11-12px` range with expanded tracking.
- Panel titles should stay visually crisp in the `18-20px` range.
- Secondary text should remain in desaturated slate-blue tones with lighter contrast than metric values.
- Chart axes and small analytical labels need their own compact text style instead of reusing generic body copy.

## Page mapping

### Dashboard

- Setup checklist
- Overall net worth
- Smart Insights
- Income vs expenses
- Expense timeline
- Goals progress
- Moneyflow summary
- Recent transactions

### Goals

- Goals overview
- Goal status filter
- Goal type filter
- Goal list / milestone cards

### Insights

- Cashflow bridge
- Investment mix
- Spending calendar
- Category treemap
- Budget vs spend
- Weekly spend rhythm
- Cash runway
- Category spike
- Moneyflow Sankey equivalent / moneyflow analysis surface

### Ledger

- Currency toggle
- Quick actions
- Type / month / category / account filters
- Search
- Transaction list

### More

- Income
- Expenses
- Investments
- Settings
- Admin only when appropriate

## Mobile adaptation rules

- Desktop panel grids become vertical reading stacks.
- Control-heavy headers can collapse into horizontally scrolling pill rows.
- Dense tables become cards with preserved metadata.
- Secondary analytics can sit below primary summary cards, but cannot be removed.

## Charts

- Charts should feel rich and luminous, not flat.
- Use soft glows, rounded bars, subtle area fills, and muted grids.
- Currency-aware labels must be consistent with selected display currency.
- Avoid generic chart defaults that clash with the glass theme.

## Current implementation target

The first Flutter implementation should establish:

- shared tokens
- glass panel system
- bottom tab shell
- dual-currency-aware overview cards
- representative charts across Dashboard and Insights
- goal cards and ledger rows styled to match web tone
