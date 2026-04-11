# More Tab Plan

## Goal
Turn the Android `More` tab into the mobile settings and administration hub for Sparrow, using the same visual language and information architecture as the web portal settings experience.

The tab should stop behaving like a generic link directory and instead become the mobile counterpart of the web `Settings` / `MetadataView`.

## Mobile-first principle
This page must not be a direct copy of the desktop settings portal.

What should carry over from web:
- terminology
- section order
- visual tone
- underlying data model
- action meaning

What must change for mobile:
- fewer things visible at once
- stronger progressive disclosure
- shorter summaries before deep forms
- bottom sheets instead of inline dense controls
- stacked cards instead of desktop two-column compositions
- action-first layouts instead of large form surfaces always being open

## Source of truth
- Web entry point: `apps/web/src/app/settings/page.tsx`
- Web implementation: `apps/web/src/app/metadata/page.tsx`
- Current Android placeholder: `apps/sparrow_mobile/lib/app/screens/more_screen.dart`

## Design direction
- Match the web portal’s dark glass shell, neon-accent gradients, rounded panels, and uppercase chip navigation.
- Preserve the portal’s hierarchy in a mobile form:
  - settings header
  - tab chips
  - compact summary cards
  - expandable management blocks
- Adapt everything for one-handed vertical scanning.
- Favor compressed summaries and tap-through detail over always-open forms.

## Core product role of More
`More` should be the control center for:
- session and profile context
- folio switching and folio management
- members and ownership actions
- currency preferences
- account management
- income category management
- expense category management
- ingestion tools

This tab should feel administrative, not analytical. Analytics remain in `Dashboard`, `Insights`, and `Ledger`.

## Top-level structure
The `More` tab should have 3 persistent layers, but each one must stay compact enough to leave room for actual content on a phone screen.

### 1. Header hero
Top card-like header modeled after the web settings masthead, but compressed for mobile.

Display:
- eyebrow with icon: `MORE` or `SETTINGS`
- title: `More`
- subtitle: `Account, folios, members, categories, and ingestion controls in one place.`
- active context pill:
  - `Active tab: Profile`
  - or `Active tab: Accounts`
- optional folio pill:
  - `Active folio: Vedpal's folio`

Notes:
- Do not include a “Back to dashboard” button because mobile already has bottom navigation.
- Keep the hero to roughly 2 short text blocks plus pills.
- Do not let the hero become a full-screen banner.

### 2. Horizontal section chip rail
Scrollable pill rail directly below the hero, visually matching the web chip tabs.

Sections:
- `Profile`
- `Currencies`
- `Accounts`
- `Income Categories`
- `Expense Categories`
- `Ingestion`

Behavior:
- one active section at a time
- sticky on scroll after the hero collapses off-screen
- active pill uses the brighter cyan/teal emphasis from the web page
- inactive pills stay dark glass with subtle count badges where useful
- chips should be short enough to fit 2 to 3 on screen at once
- use truncated labels where needed:
  - `Income`
  - `Expenses`
  - `Accounts`
  - `Ingestion`

Count badges:
- `Accounts`: number of visible accounts
- `Income Categories`: active income category count
- `Expense Categories`: active expense category count

### 3. Active section content
Only one section’s content is expanded at a time to keep the mobile page focused.

The content stack should be a vertical list of:
- one summary card
- one to three actionable cards
- optional deeper accordion groups

Avoid desktop-style “many large cards in sequence” when a smaller summary plus drill-in will do the job.

## Section-by-section content plan

## Profile section
This is the default section and should be the strongest equivalent of the screenshot.

### Card 1: Account summary
Purpose: session identity and login state.

Display:
- user avatar / monogram
- name
- email
- role
- session status
- logout button

Actions:
- `Log out`

Design:
- medium-height gradient card
- identity fields shown as labeled rows, not plain paragraphs
- only the most important fields stay visible by default

Recommended visible rows:
- name
- email
- role

Move lower-priority status details into a `View session details` bottom sheet if needed.

### Card 2: Active folio summary
Purpose: let the user understand and switch workspace context.

Display:
- current folio name
- current role in folio
- number of folios available
- folio selector

Actions:
- switch folio
- create folio

Mobile interaction:
- tap opens bottom sheet selector instead of a desktop-style inline select
- do not render a permanently open select control in the card

### Card 3: Member management entry
Purpose: avoid showing a dense admin form by default on a small screen.

Default display:
- member count
- owner indicator
- one-line helper copy
- primary CTA: `Manage members`

Tap behavior:
- opens a dedicated bottom sheet or subpage with:
  - invite member form
  - member list
  - role actions
  - ownership transfer actions

Detailed member management surface:
- do not place the full invite form inline in the main `More` scroll
- treat member management as a drill-down task

Display:
- section title and helper copy
- invite form:
  - name (optional)
  - email
  - temporary password
- existing member list

Each member row shows:
- name
- email
- role
- status
- joined date or relative age

Actions:
- invite member
- transfer ownership
- demote/promote role
- remove member

Permissions:
- show full card only for `OWNER`
- for `MEMBER`, replace with a slim read-only card:
  - `Member access is managed by the folio owner.`

### Card 4: Portal status
Purpose: surface environment and sync confidence without creating a separate settings area.

Display:
- API target
- last sync / refresh time
- app version
- feature parity note

Actions:
- refresh metadata

This card should stay smaller and more subdued than the main profile cards.

## Currencies section
Purpose: mirror the web currency controls but reduce them to simple mobile choices.

### Card 1: Currency summary
Display:
- primary currency
- secondary currency or `Not set`
- supported working currencies
- short note about how dual-currency display affects dashboard and ledger

### Card 2: Currency selectors
This should be one compact card, not two separate full-height cards.

Display:
- current primary currency
- current secondary currency
- short description from supported options

Interaction:
- tap primary row opens bottom sheet picker
- tap secondary row opens bottom sheet picker with `None` option

### Card 3: Preview
Purpose: make the setting feel real, like the web dashboard.

Display:
- one KPI preview
- one transaction preview
- one goal preview

The preview should show how primary and secondary currency will render in the rest of the app.

Keep the preview shallow:
- one KPI
- one ledger row

Do not add a full three-part preview if it pushes core controls too far down the screen.

## Accounts section
Purpose: give mobile users the same account controls the web portal exposes, without turning the page into a long admin spreadsheet.

### Card 1: Accounts overview
Display:
- total accounts
- counts by category:
  - savings/checking
  - deposits
  - investments
  - credit cards
- optional total tracked balance

### Card group: Accounts by category
Render one collapsible card per category, not one permanently expanded large card per category.

Categories:
- `Savings / Checking`
- `Deposits`
- `Investments`
- `Credit Cards`

Each category card contains:
- title
- helper text
- account count and optional total balance
- collapsed preview of top 2 rows
- inline `Add account` CTA

Expanded state contains:
- full account rows
- edit controls
- add account action

Each account row shows:
- account name
- currency
- available balance if present
- edit affordance

Actions:
- add account
- rename account
- change currency if allowed
- archive or remove account if supported by backend

Interaction:
- create/edit uses a bottom sheet form, not inline text fields
- category cards should default to collapsed except the first relevant group

## Income Categories section
Purpose: make income categories manageable without overloading the main settings view.

### Card 1: Income category summary
Display:
- active count
- inactive count
- note that categories affect income forms, reports, and imports

### Card 2: Active income categories
Display:
- searchable list rows for active categories
- each row shows:
  - name
  - system/custom marker
  - active toggle state

Actions:
- rename custom category
- deactivate category

Mobile rule:
- avoid chip-cloud layouts if the count is high
- prefer dense but readable list rows with trailing actions

### Card 3: Inactive income categories
Display:
- collapsed by default
- expandable group with inactive rows

Actions:
- reactivate category
- delete custom category where permitted

### Card 4: Add income category
Display:
- primary CTA: `Add income category`
- helper note on naming consistency

Interaction:
- tapping CTA opens a lightweight bottom sheet with the single-field form

## Expense Categories section
Purpose: preserve the more complex grouped expense taxonomy from the web page while aggressively simplifying how much is open at once.

This section needs stronger structure than income.

### Card 1: Expense taxonomy summary
Display:
- active expense category count
- total groups
- note that categories are grouped by blueprint/home-expense taxonomy

### Card group: Expense groups
Render one expandable card per expense group.

Examples:
- `Home`
- `Transport`
- `Utilities`
- `Food`
- `Insurance`
- `Other`

Each group card contains:
- group title
- active/inactive counts
- collapsed preview of active category rows
- hidden inactive list by default
- add-category CTA for that group

Category row content:
- category name
- system/custom label
- active state

Actions:
- rename custom category
- toggle active/inactive
- delete custom category

Interaction:
- accordion expansion should remember local state while in the tab
- primary group can start expanded by default, similar to web behavior
- never expand more than one or two groups by default on first load
- if the list is long, use a dedicated drill-down page for a single group

## Ingestion section
Purpose: bring the web ingestion workflow into mobile form without forcing desktop-style density.

### Card 1: Import source
Display:
- source type segmented control:
  - CSV
  - Text
  - PDF
  - OFX
- dry run toggle

### Card 2: Target configuration
Display:
- target account selector
- currency selector
- helper note on statement-to-account mapping

### Card 3: Content input
Display:
- upload / pick file CTA
- paste text area for text or CSV
- source-specific helper copy

If Android file picker is not implemented yet, phase 1 can use:
- paste text/CSV
- placeholder button for file import

Mobile rule:
- the text area should not dominate the initial screen height
- keep it collapsed behind an `Add content` CTA until selected

### Card 4: Preview results
Display:
- warnings if any
- parsed transaction count
- top preview rows:
  - date
  - description
  - amount
  - inferred category
  - confidence

### Card 5: Import action footer
Display:
- primary CTA:
  - `Run dry import`
  - or `Import transactions`
- loading state
- success / failure banner

Do not show large desktop-style preview tables. Use short stacked transaction rows with a `See all` path if needed.

## Visual and interaction rules

## Visual system
- Background remains the existing blue glass atmospheric gradient already used in the Flutter app.
- Use the same `GlassPanel` family but introduce stronger “settings page” composition:
  - compact hero
  - deliberate chip row
  - medium feature cards
  - expandable admin blocks
- Prefer `midnight` and `graphite` tones for settings administration.
- Use `cobalt` and `rose` sparingly for summary or emphasis cards.

## Typography
- Keep uppercase eyebrow/pill labeling consistent with the web portal.
- Section titles should remain bold and high contrast.
- Supporting copy should stay subdued and short.

## Spacing
- top hero to chip rail: tight
- chip rail to first section card: medium
- card-to-card spacing: consistent vertical rhythm
- internal card spacing should feel generous, especially on forms
- keep above-the-fold content to:
  - hero
  - chip rail
  - first summary card

## Mobile interaction model
- chip rail: horizontal scroll
- all create/edit flows: bottom sheet
- all destructive actions: confirmation sheet
- member role and folio switching: modal selector or bottom sheet
- ingestion preview rows: compact stacked list, not table grid
- long management flows can navigate to dedicated subpages if a bottom sheet becomes too dense
- prefer two-tap flows over stuffing every control into the root screen

## Permissions and visibility

### Owner
Visible:
- all sections
- folio creation
- members management
- category creation/editing
- account creation/editing
- ingestion actions

### Member
Visible:
- profile
- currencies if permitted by backend, otherwise read-only
- accounts and categories as read-only if editing is not permitted
- ingestion hidden or disabled if not supported for member role
- members card replaced with informational state

## Loading, empty, and error states

### Loading
- hero skeleton
- chip skeletons
- 2 to 3 large card skeletons for the active section

### Empty
Need explicit empty states for:
- no folios
- no accounts
- no members
- no categories
- no ingestion preview

Each empty state should contain:
- short explanation
- single recommended action

### Error
- use inline banner at top of active section
- keep actions nearby so the user can retry without leaving the page

## Data and API mapping
The Android `More` tab should align to the same backend concepts already used by the web portal.

Primary data domains:
- `/api/auth/me`
- `/api/folios`
- `/api/folios/members`
- `/api/metadata`
- `/api/accounts`
- `/api/imports` or the ingestion endpoint currently used by web flow

Important principle:
- mobile labels and payload meaning must stay identical to web
- the mobile app should not invent parallel settings concepts

## Recommended implementation order

### Phase 1: structural rewrite
- Replace current placeholder `More` page with:
  - hero
  - chip rail
  - active section state
  - compact mobile-first summary cards using demo data

### Phase 2: profile and currencies
- Implement `Profile`
- Implement `Currencies`
- Add owner/member conditional states

### Phase 3: accounts and categories
- Implement `Accounts`
- Implement `Income Categories`
- Implement `Expense Categories`
- add bottom sheet flows for create/edit

### Phase 4: ingestion
- Add `Ingestion` input and preview flow
- Wire dry run behavior

### Phase 5: polish
- sticky chip rail
- bottom sheet edit flows
- loading/empty/error states
- animation polish and section transitions

## Component plan
Create small reusable widgets rather than one large screen file.

Suggested widgets:
- `MoreHeroCard`
- `MoreSectionChips`
- `MoreProfileSection`
- `MoreCurrenciesSection`
- `MoreAccountsSection`
- `MoreIncomeCategoriesSection`
- `MoreExpenseCategoriesSection`
- `MoreIngestionSection`
- `MoreActionRow`
- `MoreInfoField`
- `MoreEmptyState`

## Definition of done
The `More` tab is complete when:
- it visually reads as the mobile counterpart of the web settings portal
- it no longer shows generic “existing web portal sections” placeholder copy
- profile, currencies, accounts, income categories, expense categories, and ingestion are first-class mobile sections
- owner/member permission differences are represented clearly
- the screen feels administratively powerful but still mobile-native
- no section feels like a shrunk desktop form pasted into a phone layout
