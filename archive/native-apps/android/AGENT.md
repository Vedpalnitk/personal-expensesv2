# Android Agent Guide (0→1 Redesign Plan)

Date: 2026-02-18  
Status: Active plan for a totally new Android design

This guide resets Android design work from scratch. Do not treat this as a visual refresh.  
The goal is a new product experience built with Google design principles, then mapped into a production-ready Android Compose app.

## 1) Ground truth from Google design

Use `design.google` as the direction source, but apply it correctly:

- **Transparent surfaces / depth** are valid visual principles for modern interfaces.
- **Glimmer** is an Android XR design system, not a drop-in phone UI framework.
- For phone/tablet production, use Material 3 Compose + adaptive/canonical Android layouts.

Primary references:
- https://design.google/library/transparent-screens
- https://design.google/library/introduce-expressive-design-into-your-product
- https://design.google/library/bringing-google-design-to-android-xr-with-glimmer
- https://developer.android.com/develop/ui/compose/layouts/adaptive/canonical-layouts
- https://developer.android.com/develop/xr/compose/design

## 2) North-star outcome

Design a new Android app that feels:

- Intentional, premium, and information-dense.
- Fast for daily logging (capture-first).
- Trustworthy for financial review (clarity-first).
- Adaptive across phone and tablet.

Success metrics:

- Add transaction flow completed in < 20 seconds median.
- First dashboard insight visible in < 2 seconds after app open (warm start).
- 0 P1 accessibility violations in design QA.
- No screen has unresolved hierarchy ambiguity in design review.

## 3) Redesign process (start to finish)

### Phase 0: Product framing (Week 1)

Outputs:
- `docs/android-redesign/00-problem-framing.md`
- `docs/android-redesign/01-personas-jtbd.md`
- `docs/android-redesign/02-success-metrics.md`

Tasks:
- Define user segments (solo user, household owner, collaborator).
- Define top 6 jobs-to-be-done (quick add, month health scan, budget risk check, goal progress, account review, transaction correction).
- Freeze v1 scope before UI exploration.

Gate:
- No visual design work until JTBD + v1 scope are signed off.

### Phase 1: Information architecture and flows (Week 1-2)

Outputs:
- `docs/android-redesign/03-ia-map.md`
- `docs/android-redesign/04-critical-user-flows.md`

Tasks:
- Rebuild IA from use-cases, not from current screens.
- Choose one primary navigation model.
- Define critical flows with happy path + failure path:
  - Onboarding/login
  - Add expense/income
  - Edit/delete transaction
  - Budget warning handling
  - Goal update

Gate:
- Each critical flow has explicit start, success state, and recovery state.

### Phase 2: Visual direction explorations (Week 2)

Outputs:
- `docs/android-redesign/05-visual-directions.md`
- `output/android/concepts/*.png`

Tasks:
- Create 3 distinct visual directions:
  1. Quiet premium (minimal glass)
  2. Expressive depth (transparent surfaces)
  3. Editorial finance (strong type hierarchy)
- Evaluate against readability, contrast, and cognitive load.

Gate:
- Pick exactly one direction. Do not blend all three.

### Phase 3: Interaction model and motion language (Week 3)

Outputs:
- `docs/android-redesign/06-interaction-model.md`
- `docs/android-redesign/07-motion-spec.md`

Tasks:
- Define gesture and action rules (tap, long press, swipe, bottom sheet patterns).
- Define motion primitives:
  - micro (120-180ms)
  - container (220-320ms)
  - navigation (250-350ms)
- Define reduced-motion behavior.

Gate:
- Motion spec is complete before implementing transitions.

### Phase 4: Design system build (Week 3-4)

Outputs:
- `apps/android/app/src/main/java/com/sparrow/expenses/ui/theme/*`
- `apps/android/app/src/main/java/com/sparrow/expenses/ui/components/*`
- `docs/android-redesign/08-design-tokens.md`
- `docs/android-redesign/09-component-inventory.md`

Tasks:
- Define token sets:
  - color roles
  - type scale
  - spacing/radius/elevation
  - state layers
- Build reusable primitives:
  - app scaffold
  - cards
  - list rows
  - chips
  - top app bar
  - bottom nav dock
  - form controls

Gate:
- No feature screen can ship with hardcoded styling values.

### Phase 5: Screen composition (Week 4-5)

Outputs:
- New v1 screens under `ui/screens/*`
- `docs/android-redesign/10-screen-specs.md`

Tasks:
- Build screens in this order:
  1. Home
  2. Expenses
  3. Income
  4. Money Flow
  5. Budget
  6. Goals
  7. Settings
- Apply canonical adaptive behavior for larger widths.

Gate:
- Every screen passes layout checks on phone + tablet breakpoints.

### Phase 6: Prototype validation (Week 5)

Outputs:
- `docs/android-redesign/11-usability-findings.md`
- `docs/android-redesign/12-revision-log.md`

Tasks:
- Run scenario-based review on top 6 flows.
- Capture friction points and revise before polish.

Gate:
- Top 6 flows validated with no critical usability blockers.

### Phase 7: Engineering hardening (Week 6)

Outputs:
- Stable release candidate screens.
- Snapshot artifacts under `output/android/`.

Tasks:
- Performance pass (jank, overdraw, startup).
- Accessibility pass (contrast, touch targets, semantics).
- Regression pass (visual consistency + navigation).

Gate:
- Build/lint/tests pass; visual QA signoff complete.

## 4) New app structure rules

- Keep feature modules by domain (`home`, `expenses`, `income`, `budget`, `goals`, `settings`, `moneyflow`).
- Keep design system centralized (`ui/theme`, `ui/components`).
- Keep domain parity with backend routes and DTO semantics.
- Never let visual formatting mutate canonical currency/date data.

## 5) Agent roles

### Design Lead Agent
- Owns phases 0-3 and visual direction decisions.
- Approves hierarchy and interaction model.

### Design System Agent
- Owns tokens/components and enforces no hardcoded style values.

### Feature Composition Agent
- Implements screens from the approved system only.

### Quality Agent
- Owns accessibility/performance/regression checks and release gating.

## 6) Hard guardrails

- Do not continue “incremental tweaks” on old UI patterns.
- Do not ship unreviewed visual experiments into main flows.
- Do not apply XR-only APIs to phone path.
- Do not prioritize visual effects over readability/performance.

## 7) Immediate next actions (execute now)

1. Create `docs/android-redesign/` plan files for phases 0-2.
2. Freeze one visual direction before more screen rework.
3. Rebuild Home + Add Expense flow as the pilot slice.
4. Validate pilot slice, then scale to remaining tabs.
