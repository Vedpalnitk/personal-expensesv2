# Sparrow Expenses Mobile Design Guidelines

Mobile-first guidelines based on the current web experience and visual tokens in `src/app/globals.css`.

## Experience principles
- Calm intelligence: deep gradients + precise data; confident, not cold.
- Guided clarity: one primary insight per card, one action per surface.
- Secure by design: glass, blur, soft borders for privacy cues.
- Motion with meaning: fade + rise for data arrival, no playful bounce.
- Mobile first: simplified journey, fewer visible actions, single-column layouts.

---

## Mobile product journey (simplified)

1) **Dashboard**: single primary tile per session (net worth + currency switcher).
2) **Income**: overview → cadence + mix → savings summary → ledger.
3) **Expenses**: overview → budget breakdown → ledger.
4) **Moneyflow**: summary → sankey or flow list (read-only).
5) **Goals**: overview → goals list with filters.

Rule: Each screen has a single top-level hero tile + two supporting tiles max. Avoid multi-column layouts on phones.

---

## Navigation

- Bottom tab bar (5): Dashboard, Income, Expenses, Moneyflow, Goals.
- Profile icon top-right on every primary screen.
- Labels are compact (10–11 pt), icons are regular weight.

---

## Mobile layout patterns

- Single column only; no two-column grids on phones.
- Section spacing: 16 pt between tiles, 12 pt inside tiles.
- Action pills are horizontal scroll when overflow.
- Filters are stacked pills (no long horizontal bars).
- Tables become card rows (title + metadata + amount).

---

## Screen-specific guidance

### Goals (mobile)
- Overview tile: stack three sub-cards vertically (funding, average progress, pipeline).
- Goals list: single column cards, each with progress ring, status badge, funding bar, and 2–4 metadata rows.
- Filters: vertical stack (status, type). Keep labels short.
- Primary action: “Add goal” pill in the Goals tile header.

### Expenses (mobile)
- Overview tile: 2x2 stat cards (single column stack on compact width).
- Budget breakdown: cashflow summary + group bars stacked.
- Ledger: filters as stacked pills + search + rows.

### Income (mobile)
- Overview tile: 2x2 stat cards (single column stack on compact width).
- Cadence + mix: stacked charts.
- Ledger: filters + search + rows.

---

## Color system

### Dark theme (default)

| Token | Value | Usage |
|-------|-------|-------|
| Background | `#04163b` | Primary canvas |
| Body gradient | `linear-gradient(150deg, #03122c 0%, #102d6a 35%, #1c5bb7 65%, #3fd0ff 100%)` | Full-bleed background |
| Foreground | `#f6fbff` | Primary text |
| Muted | `#b5c6ff` | Secondary text, labels |
| Card surface | `rgba(255, 255, 255, 0.15)` | Elevated containers |
| Glass border | `rgba(255, 255, 255, 0.35)` | Card/input borders |
| Aurora Cyan | `#3fd0ff` | Primary accent glow |

**Chart palette (dark)**
| Token | Value | Usage |
|-------|-------|-------|
| Primary | `rgba(56, 189, 248, 0.95)` | Main data series |
| Secondary | `rgba(52, 211, 153, 0.95)` | Positive/credit |
| Accent | `rgba(248, 113, 113, 0.95)` | Alerts/negative |
| Rose | `rgba(236, 72, 153, 0.9)` | Categorical |
| Amber | `rgba(251, 191, 36, 0.9)` | Warnings |
| Indigo | `rgba(129, 140, 248, 0.9)` | Categorical |
| Grid | `rgba(148, 163, 184, 0.2)` | Axis lines |
| Tooltip bg | `rgba(6, 12, 31, 0.92)` | Tooltip container |

---

### Light theme

| Token | Value | Usage |
|-------|-------|-------|
| Background | `#fdf3e8` | Primary canvas |
| Body gradient | `linear-gradient(150deg, #ffe6f3 0%, #e8f2ff 48%, #dff9ff 100%)` | Full-bleed background |
| Foreground | `#0b1c38` | Primary text |
| Muted | `#243a63` | Secondary text, labels |
| Card surface | `rgba(255, 255, 255, 0.65)` | Elevated containers |
| Glass border | `rgba(11, 28, 55, 0.18)` | Card/input borders |

**Chart palette (light)**
| Token | Value | Usage |
|-------|-------|-------|
| Primary | `rgba(37, 99, 235, 0.9)` | Main data series |
| Secondary | `rgba(16, 185, 129, 0.85)` | Positive/credit |
| Accent | `rgba(234, 88, 12, 0.9)` | Alerts/negative |
| Rose | `rgba(219, 39, 119, 0.85)` | Categorical |
| Amber | `rgba(217, 119, 6, 0.85)` | Warnings |
| Indigo | `rgba(79, 70, 229, 0.85)` | Categorical |
| Grid | `rgba(15, 23, 42, 0.32)` | Axis lines |
| Tooltip bg | `rgba(255, 255, 255, 0.95)` | Tooltip container |

---

## Panel variants

### Dark theme panels

| Variant | Background gradient | Border | Shadow |
|---------|---------------------|--------|--------|
| Graphite | `rgba(5, 12, 30, 0.95) → rgba(15, 39, 78, 0.75)` | `rgba(157, 190, 255, 0.25)` | `0 35px 70px rgba(2, 9, 28, 0.6)` |
| Aurora | `rgba(22, 78, 99, 0.85) → rgba(56, 189, 248, 0.55) → rgba(99, 102, 241, 0.65)` | `rgba(186, 230, 253, 0.4)` | `0 35px 80px rgba(14, 165, 233, 0.35)` |
| Midnight | `rgba(255, 82, 168, 0.95) → rgba(108, 99, 255, 0.85) → rgba(20, 184, 166, 0.75)` | `rgba(244, 187, 255, 0.6)` | `0 40px 90px rgba(54, 19, 84, 0.7)` |
| Cobalt | `rgba(15, 118, 255, 0.75) → rgba(59, 130, 246, 0.55) → rgba(14, 165, 233, 0.5)` | `rgba(191, 219, 254, 0.35)` | `0 30px 70px rgba(8, 47, 73, 0.5)` |
| Sunset | `rgba(248, 113, 113, 0.8) → rgba(251, 146, 60, 0.7) → rgba(236, 72, 153, 0.65)` | `rgba(254, 215, 170, 0.5)` | `0 30px 70px rgba(153, 27, 27, 0.45)` |
| Rose | `rgba(244, 114, 182, 0.85) → rgba(236, 72, 153, 0.65) → rgba(129, 140, 248, 0.6)` | `rgba(251, 207, 232, 0.5)` | `0 30px 70px rgba(131, 24, 67, 0.4)` |

### Light theme panels

| Variant | Background gradient | Border | Shadow |
|---------|---------------------|--------|--------|
| Graphite | `rgba(208, 231, 255, 0.88) → rgba(178, 206, 255, 0.74) → rgba(158, 220, 255, 0.64)` | `rgba(44, 116, 255, 0.3)` | `0 30px 70px rgba(60, 110, 190, 0.28)` |
| Aurora | `rgba(255, 208, 226, 0.85) → rgba(205, 223, 255, 0.7) → rgba(185, 250, 255, 0.6)` | `rgba(255, 110, 180, 0.38)` | `0 35px 75px rgba(255, 140, 200, 0.24)` |
| Midnight | `rgba(255, 180, 220, 0.88) → rgba(166, 199, 255, 0.74) → rgba(136, 238, 226, 0.64)` | `rgba(126, 186, 255, 0.58)` | `0 35px 80px rgba(122, 170, 230, 0.34)` |
| Cobalt | `rgba(210, 235, 255, 0.88) → rgba(182, 208, 255, 0.74) → rgba(162, 225, 255, 0.64)` | `rgba(72, 136, 255, 0.3)` | `0 28px 65px rgba(78, 130, 210, 0.28)` |
| Sunset | `rgba(255, 216, 168, 0.88) → rgba(255, 178, 140, 0.74) → rgba(255, 142, 120, 0.64)` | `rgba(255, 140, 82, 0.34)` | `0 32px 70px rgba(255, 150, 120, 0.26)` |
| Rose | `rgba(190, 244, 236, 0.86) → rgba(160, 229, 244, 0.72) → rgba(140, 210, 255, 0.62)` | `rgba(78, 194, 188, 0.32)` | `0 32px 70px rgba(92, 175, 190, 0.24)` |

---

## Typography
- UI typeface: **SF Pro Rounded** (native iOS baseline).
- Ledger tab is the canonical typography source for all tabs.
- Use light weight by default; semibold for hierarchy and controls only.

### Ledger baseline type scale (app standard)

| Token | Font | Use |
|------|------|-----|
| Card title | `16 / semibold / default` | Row titles, section headings inside tiles |
| Body | `16 / light / default` | Primary row copy |
| Control | `14 / light / default` | Search/filter/sort pills, control labels |
| Meta | `13 / light / default` | Secondary metadata (`Category · Account`) |
| Amount | `18 / light / rounded` + monospaced digits | Primary monetary value |
| Amount compact | `14 / light / rounded` + monospaced digits | Secondary numeric values/pagination |
| Chip | `11.5 / light / rounded` | Status tags (`EXPENSE`, `INCOME`) |
| Caption | `caption2 / light` | Helper labels and microcopy |

Rule: avoid introducing one-off sizes unless a screen has a clear hierarchy reason.

### Theme-specific text colors

| Context | Dark theme | Light theme |
|---------|------------|-------------|
| Primary text | `#f6fbff` | `#0b1c38` |
| Body text | `rgba(233, 240, 255, 0.88)` | `#1f2a44` |
| Strong/bold | `#fefefe` | `#0f172a` |
| Muted/labels | `#b5c6ff` | `#243a63` |
| Credit/positive | `emerald-300` | `#17624c` |
| Debit/negative | `rose-300` | `#a03a50` |

---

## Layout + spacing
- Base unit: 4pt.
- Common steps: 8 / 12 / 16 / 24 / 32.
- Card radius: 20-28px.
- Inputs: 14-18px radius.
- Pills: full radius (999px).

---

## Components

### Ledger-derived native standards (apply app-wide)

- **Top control rail**: translucent sticky strip with search, filter/sort icon pills, and currency segmented pill.
- **Pills**: capsule shape, 34pt icon pills, `14pt` label pills, subtle active fill + border increase.
- **Currency switcher**: segmented capsule (`USD/INR`) with active tint and border emphasis.
- **Data rows**: card rows with left color dot, primary text + metadata, right-aligned amount, status capsule.
- **Pagination**: compact numeric style (`14 rounded`), previous/next chevrons, page summary on the same row.
- **Status tags**: uppercase rounded chips (`11.5 rounded`) with semantic color fills/borders.
- **Charts + numeric summaries**: monospaced rounded numeric fonts; labels never below `13pt`.

### Buttons

| Type | Dark theme | Light theme |
|------|------------|-------------|
| Primary | Gradient fill + cyan glow, uppercase label | Gradient fill + subtle shadow, uppercase label |
| Secondary | Border-only, transparent bg | Border-only, transparent bg with dark border |

### Inputs

| Property | Dark theme | Light theme |
|----------|------------|-------------|
| Background | Low-contrast translucent | `rgba(255, 255, 255, 0.9)` |
| Border | `rgba(255, 255, 255, 0.35)` | `rgba(15, 23, 42, 0.16)` |
| Focus ring | Cyan glow | Blue glow |
| Placeholder | Light muted | `#6b7b98` |

### Status badges

| Status | Dark theme | Light theme |
|--------|------------|-------------|
| Credit/positive | Emerald semi-opaque fill | `rgba(16, 185, 129, 0.3)` with dark text |
| Debit/negative | Rose semi-opaque fill | `rgba(244, 63, 94, 0.3)` with dark text |

---

## Glass + elevation

### Dark theme
- Backdrop blur: 18-24px
- Card border: `rgba(255, 255, 255, 0.12)`
- Inner glow: `rgba(255, 255, 255, 0.15)` gradient
- Highlight spots: Cyan radial gradients at 8% opacity
- Shadows: Long, diffused, dark (e.g., `0 25px 50px rgba(...)`)

### Light theme
- Backdrop blur: 18-24px
- Card border: `rgba(255, 255, 255, 0.45)` (brighter)
- Inner glow: `rgba(255, 255, 255, 0.55)` gradient
- Highlight spots: Blue radial gradients at 45% opacity
- Shadows: Softer, lighter (e.g., `0 25px 65px rgba(15, 23, 42, 0.18)`)

---

## Motion
- Entrance: fade + translate up 12px.
- Duration: 500-600ms.
- Stagger: 120-150ms per item.
- Hover/active transitions: 150-200ms.
- Trend bars: Animate width on mount (ease-out).

---

## Scrollbar styling

| Property | Dark theme | Light theme |
|----------|------------|-------------|
| Track | `rgba(255, 255, 255, 0.08)` | `rgba(15, 23, 42, 0.08)` |
| Thumb | `rgba(255, 255, 255, 0.35)` | `rgba(15, 23, 42, 0.3)` |
| Thumb hover | `rgba(255, 255, 255, 0.5)` | `rgba(15, 23, 42, 0.45)` |

---

## Selection highlight

| Theme | Background | Text |
|-------|------------|------|
| Dark | `rgba(255, 255, 255, 0.3)` | `#03122c` |
| Light | `rgba(255, 170, 97, 0.35)` | `#0f172a` |

---

## Accessibility
- Body text contrast: 4.5:1 minimum (verified for both themes).
- Touch targets: 44x44pt minimum.
- Focus rings: High-contrast outlines in theme-appropriate colors.
- ARIA labels: Required for icon-only controls.
- Charts: Provide textual summaries for screen readers.

### Theme-specific contrast notes
- **Dark theme**: Light text on deep navy ensures strong contrast.
- **Light theme**: Dark navy text on pastel backgrounds maintains readability. Status colors (emerald, rose) are darkened for sufficient contrast.

---

## Theme switching
- Theme is controlled via `data-theme` attribute on `<html>`.
- Default: Dark (`color-scheme: dark`).
- Light: Set `data-theme="light"` for full light mode.
- All CSS variables automatically update when theme changes.
- Preserve user preference in localStorage for persistence.
