# Sparrow Mobile Agent Guide

This Flutter app must be a mobile expression of the existing Sparrow web portal, not a redesign.

## Product rule

- Reuse existing web information architecture, copy, widgets, and states.
- Do not invent new finance widgets, tabs, filters, KPIs, or workflows.
- Mobile changes are limited to layout, density, gesture affordances, and small-screen hierarchy.

## Source of truth

- Web app: `apps/web/src/app/page.tsx`
- Settings and metadata: `apps/web/src/app/metadata/page.tsx`
- Web design tokens: `apps/web/src/app/globals.css`
- UI guidance: `apps/web/docs/UI_GUIDELINES.md`

## Mobile tab contract

- `Dashboard`: web dashboard widgets only.
- `Goals`: web goals overview and goal list only.
- `Insights`: analytics widgets from web dashboard plus full Moneyflow.
- `Ledger`: web ledger quick actions, filters, and transaction list.
- `More`: entry point for existing web sections not promoted to root tabs, especially Income, Expenses, Investments, and Settings.

## Design guardrails

- Preserve the same glassmorphic visual language used on web.
- Keep the same panel family: `graphite`, `aurora`, `midnight`, `cobalt`, `sunset`, `rose`.
- Dual-currency behavior must match web semantics exactly.
- Night mode should stay a supported visual mode.
- Rich charts are required; do not replace analytical panels with plain text summaries unless the web panel is also text-first.

## Implementation guidance

- Centralize all visual tokens in Flutter before building screens.
- Build reusable mobile primitives first: glass panel, currency toggle, status chip, metric tile, chart card.
- Prefer vertical stacks and horizontally scrolling control rows over cramming desktop layouts onto mobile.
- Tables from web should become list cards or compact stacked rows on mobile, without dropping fields.

## Definition of done

- The screen reads as Sparrow immediately, without explaining the design.
- Labels and panel names match the web portal.
- Dual currency, chart surfaces, and glass panel styles are visually coherent across all tabs.
- No placeholder counter app code remains.
