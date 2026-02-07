# Sparrow Expenses - Comprehensive UI Guidelines

**Version:** 1.0
**Last Updated:** November 2025
**Project:** Sparrow Expenses - Glassmorphic Private Finance Dashboard

---

## Table of Contents

1. [Design Philosophy](#design-philosophy)
2. [Color System](#color-system)
3. [Typography](#typography)
4. [Spacing & Layout](#spacing--layout)
5. [Component Library](#component-library)
6. [Interactive States](#interactive-states)
7. [Forms & Inputs](#forms--inputs)
8. [Data Visualization](#data-visualization)
9. [Modals & Overlays](#modals--overlays)
10. [Responsive Design](#responsive-design)
11. [Animation & Motion](#animation--motion)
12. [Accessibility](#accessibility)
13. [Code Patterns](#code-patterns)
14. [Do's and Don'ts](#dos-and-donts)

---

## Design Philosophy

### Core Principles

**Glassmorphism with Purpose**
The entire interface leverages glassmorphic design—translucent panels with backdrop blur, subtle gradients, and delicate borders. This creates visual depth while maintaining readability for financial data.

**Data-First Hierarchy**
Financial metrics, balances, and transaction details are prioritized. Visual decoration never obscures critical information. Numbers are large, readable, and formatted consistently (INR currency).

**Private & Intimate**
Designed for family use within a household context. The UI feels personal, warm, and trustworthy—not corporate or clinical. Gradients evoke warmth; microcopy is conversational.

**Progressive Disclosure**
Dense financial data is organized into digestible panels. Top-level dashboard shows summaries; drilling down reveals details. Filters and pagination prevent overwhelming the user.

---

## Color System

### Theme Support

The application supports **dark mode** (default) and **night mode** with automatic contrast adjustments. The previous light theme is archived in `apps/web/src/app/themes/light.css` and is not loaded by default; it can be re-enabled later behind a feature flag or by re-importing the stylesheet.

#### Dark Mode Palette

```css
/* Background & Base */
--background: #04163b;           /* Deep navy */
--foreground: #f6fbff;           /* Near white */

/* Backgrounds */
body background: linear-gradient(150deg, #03122c 0%, #102d6a 35%, #1c5bb7 65%, #3fd0ff 100%);

/* Overlays (radial gradients) */
- Top-left: rgba(255, 255, 255, 0.35)
- Top-right: rgba(255, 198, 120, 0.25) [warm amber]
- Bottom-left: rgba(85, 172, 255, 0.35) [cyan]
```

#### Light Mode Palette

```css
/* Background & Base */
--background: #e8f2ff;           /* Soft sky blue */
--foreground: #082042;           /* Deep navy text */

/* Backgrounds */
body background: linear-gradient(160deg, #fef6ff 0%, #daf0ff 40%, #cbd9ff 70%, #fff5f7 100%);

/* Overlays (radial gradients) */
- Top area: rgba(255, 192, 203, 0.35) [soft pink]
- Top-right: rgba(147, 197, 253, 0.45) [light blue]
- Bottom-left: rgba(190, 227, 248, 0.45) [cyan]
```

### Panel Variants

Six glassmorphic panel variants, each with unique gradient backgrounds, borders, and shadows:

| Variant     | Use Case                              | Dark Mode Gradient                                                          | Light Mode Gradient                                                      |
|-------------|---------------------------------------|-----------------------------------------------------------------------------|--------------------------------------------------------------------------|
| **graphite** | Default panels, neutral content       | `rgba(5,12,30,0.95) → rgba(15,39,78,0.75)`                                  | `rgba(248,249,255,0.95) → rgba(176,201,255,0.85)`                        |
| **aurora**   | Highlighted metrics, special features | `rgba(22,78,99,0.85) → rgba(56,189,248,0.55) → rgba(99,102,241,0.65)`      | `rgba(255,228,230,0.95) → rgba(248,196,249,0.85) → rgba(190,227,248,0.9)` |
| **midnight** | Primary actions, emphasis             | `rgba(255,82,168,0.95) → rgba(108,99,255,0.85) → rgba(20,184,166,0.75)`    | `rgba(255,180,228,0.95) → rgba(184,197,255,0.9) → rgba(164,232,254,0.85)` |
| **cobalt**   | Information, secondary panels         | `rgba(15,118,255,0.75) → rgba(59,130,246,0.55) → rgba(14,165,233,0.5)`     | `rgba(224,231,255,0.95) → rgba(199,210,254,0.9) → rgba(191,219,254,0.9)` |
| **sunset**   | Warnings, payables, alerts            | `rgba(248,113,113,0.8) → rgba(251,146,60,0.7) → rgba(236,72,153,0.65)`     | `rgba(255,237,213,0.95) → rgba(254,215,226,0.92) → rgba(248,196,249,0.88)` |
| **rose**     | Special occasions, delightful accents | `rgba(244,114,182,0.85) → rgba(236,72,153,0.65) → rgba(129,140,248,0.6)`   | `rgba(255,247,237,0.95) → rgba(246,222,255,0.9) → rgba(224,231,255,0.88)` |

**Panel CSS Custom Properties:**
```css
/* Example: Graphite variant */
--panel-graphite-bg: linear-gradient(135deg, rgba(5, 12, 30, 0.95), rgba(15, 39, 78, 0.75));
--panel-graphite-border: rgba(157, 190, 255, 0.25);
--panel-graphite-shadow: 0 35px 70px rgba(2, 9, 28, 0.6);
```

### Semantic Colors

| Purpose          | Dark Mode                  | Light Mode                 | Usage                                      |
|------------------|----------------------------|----------------------------|--------------------------------------------|
| **Credit/Positive** | `emerald-300` (#6ee7b7)   | `#17624c` (dark emerald)   | Receivables, positive balances, income     |
| **Debit/Negative**  | `rose-300` (#fda4af)      | `#a03a50` (deep rose)      | Payables, negative balances, expenses      |
| **Info**            | `cyan-300`                | `cyan-700`                 | Neutral information, helper text           |
| **Warning**         | `amber-300`               | `orange-600`               | Pending actions, approaching deadlines     |

---

## Typography

### Font Family

**Primary:** Geist Sans (fallback: Inter, system-ui)
**Monospace:** Geist Mono

```css
font-family: var(--font-geist-sans), "Inter", system-ui, -apple-system, sans-serif;
```

### Type Scale

| Element                  | Size      | Weight | Tracking       | Usage                                      |
|--------------------------|-----------|--------|----------------|--------------------------------------------|
| **Hero Title**           | `2xl-3xl` | 600    | `tight`        | Main dashboard title, section headers      |
| **Panel Title**          | `lg`      | 600    | `tight`        | `GlassPanel` title prop                    |
| **Metric Value**         | `2xl-3xl` | 500-600| `tight`        | Large financial numbers                    |
| **Body Text**            | `sm-base` | 400    | `normal`       | Descriptions, table content                |
| **Microcopy**            | `xs`      | 400-600| `0.3em-0.4em`  | Labels, uppercase helpers ("NEW EXPENSE")  |
| **Tiny Labels**          | `[10px]`  | 400    | `0.3em`        | Status indicators, tags                    |

### Text Colors by Theme

**Dark Mode:**
- Primary: `text-white`
- Secondary: `text-slate-100`, `text-slate-200`
- Tertiary: `text-slate-300`, `text-slate-400`

**Light Mode:** *(auto-converted via CSS)*
- Primary: `#0a1430` (dark navy)
- Secondary: `#20304f`
- Tertiary: `#4f5f7a`

### Typography Examples

```tsx
// Panel Title
<h2 className="text-lg font-semibold tracking-tight text-white">
  Balance Summary
</h2>

// Microcopy Label
<span className="text-xs uppercase tracking-[0.4em] text-slate-300">
  New Expense
</span>

// Metric Value
<p className="text-3xl font-semibold text-white">
  {formatINR(12500)}
</p>

// Helper Text
<p className="text-sm text-slate-200">
  Autocalculated every save
</p>
```

---

## Spacing & Layout

### Container & Gutters

- **Max Content Width:** `max-w-7xl` (1280px)
- **Horizontal Padding:** `px-4` (mobile) → `px-8` (desktop)
- **Vertical Padding:** `py-10`

### Vertical Rhythm

Use consistent spacing between sections:
- **Between major sections:** `space-y-6` (24px)
- **Between panel elements:** `space-y-3` to `space-y-4` (12-16px)
- **Inside forms:** `space-y-3` (12px)

### Grid Layouts

**Dashboard Panels:**
```tsx
<div className="grid grid-cols-1 gap-6 md:grid-cols-2 xl:grid-cols-4">
  {/* Panels */}
</div>
```

**Form Layouts:**
```tsx
// Two-column desktop, stack mobile
<div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
  <label>...</label>
  <label>...</label>
</div>
```

### Panel Structure

```tsx
<GlassPanel variant="graphite" title="Title" subtitle="Subtitle" actions={<>...</>}>
  <div className="space-y-3">
    {/* Panel content */}
  </div>
</GlassPanel>
```

**Internal Padding:** `p-5` (mobile) → `p-6` (desktop)

---

## Component Library

### 1. GlassPanel

**Purpose:** Primary container for all content sections.

**Props:**
- `variant`: `"graphite" | "aurora" | "midnight" | "cobalt" | "sunset" | "rose"` (default: `"graphite"`)
- `title`: Optional string
- `subtitle`: Optional string
- `actions`: ReactNode for top-right controls
- `className`: Override styles
- `children`: Panel content

**Usage:**
```tsx
<GlassPanel
  variant="midnight"
  title="Recent Expenses"
  subtitle="Last 30 days"
  actions={
    <select className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs">
      <option>All</option>
    </select>
  }
>
  {/* Content */}
</GlassPanel>
```

**Styling Details:**
- Border radius: `rounded-3xl`
- Backdrop blur: `backdrop-blur-2xl`
- Shadow: Variant-specific from CSS variables
- Transition: `transition-all duration-300`

---

### 2. StatusBadge

**Purpose:** Display status for projects, payments, tasks.

**Props:**
- `label`: Status string (`"PIPELINE" | "IN_PROGRESS" | "COMPLETE"` or custom)

**Predefined Colors:**
- `PIPELINE`: `bg-white/30 text-white`
- `IN_PROGRESS`: `bg-amber-300/40 text-white`
- `COMPLETE`: `bg-emerald-300/40 text-white`
- Default: `bg-slate-700/50 text-slate-200`

**Usage:**
```tsx
<StatusBadge label="IN_PROGRESS" />
// Renders as: "IN PROGRESS" (uppercase, underscores removed)
```

**Styling:**
- Border radius: `rounded-full`
- Padding: `px-3 py-1`
- Font: `text-xs font-semibold uppercase tracking-wide`

---

### 3. MetricRow

**Purpose:** Display financial metrics with labels, values, and trend indicators.

**Structure:**
```tsx
<div className="flex items-start justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
  <div>
    <p className="text-sm text-slate-300">{label}</p>
    <p className="text-2xl font-semibold text-white">{value}</p>
  </div>
  {trend && (
    <span className={`inline-flex items-center gap-1 rounded-full px-2 py-1 text-xs font-semibold ${trendColor}`}>
      <Icon className="h-3 w-3" />
      {trend}
    </span>
  )}
</div>
```

**Trend Colors:**
- Credit/Up: `bg-emerald-500/20 text-emerald-300`
- Debit/Down: `bg-rose-500/20 text-rose-300`

---

### 4. Navigation Sidebar

**Desktop:** Fixed sidebar (~200px width, sticky, scrolls independently)
**Mobile:** Hamburger menu with slide-in overlay

**Active State:**
```tsx
className={`flex items-center gap-3 rounded-3xl border px-4 py-3 ${
  activeSection === item.id
    ? "border-white/50 bg-white/10 text-white"
    : "border-transparent text-slate-300 hover:border-white/20 hover:bg-white/5"
}`}
```

**Icons:** Lucide React, 16px (`h-4 w-4`)

---

### 5. Theme Toggle

**Location:** Top of sidebar
**Behavior:** Toggle between dark/light mode

```tsx
<button className="flex items-center justify-between rounded-3xl border border-white/20 bg-white/5 px-4 py-3">
  <div className="flex items-center gap-3">
    {theme === "dark" ? <Sun className="h-4 w-4 text-amber-300" /> : <Moon className="h-4 w-4 text-indigo-500" />}
    <span>{theme === "dark" ? "Light Mode" : "Dark Mode"}</span>
  </div>
  <span className="rounded-full border border-white/30 px-2 py-0.5 text-[10px]">
    {theme === "dark" ? "OFF" : "ON"}
  </span>
</button>
```

---

### 6. Tables

**Structure:**
- Sticky header: `sticky top-0 z-10 bg-[var(--table-head-bg)] backdrop-blur`
- Borders: `divide-y divide-white/5 border-b border-white/5`
- Cell padding: `px-4 py-3`
- Text: Headers use `table-head` class for theme-aware text

**Responsive:** Wrap in `overflow-x-auto` with `min-w-[600px]` on mobile

```tsx
<div className="overflow-x-auto">
  <table className="w-full border-collapse text-left text-sm">
    <thead className="sticky top-0 z-10 table-head" style={{ background: 'var(--table-head-bg)' }}>
      <tr>
        <th className="px-4 py-3 font-semibold">Date</th>
        {/* ... */}
      </tr>
    </thead>
    <tbody className="divide-y divide-white/5">
      {/* Rows */}
    </tbody>
  </table>
</div>
```

---

## Interactive States

### Buttons

#### Primary Button
```tsx
<button className="inline-flex items-center justify-center rounded-full bg-white/90 px-4 py-2 text-sm font-semibold text-slate-900 shadow-lg shadow-indigo-500/20 transition hover:bg-white disabled:cursor-not-allowed disabled:opacity-60">
  Add Expense
</button>
```

#### Secondary Button
```tsx
<button className="inline-flex items-center justify-center rounded-full border border-white/30 bg-transparent px-3 py-1 text-xs font-semibold text-white transition hover:border-white/60 hover:bg-white/10">
  View All
</button>
```

#### Ghost/Tertiary Button
```tsx
<button className="text-sm text-slate-300 underline-offset-2 hover:text-white hover:underline">
  Learn more
</button>
```

### Hover States

- **Borders:** Increase opacity (`border-white/20` → `border-white/40`)
- **Background:** Slight opacity increase (`bg-white/5` → `bg-white/10`)
- **Transition:** `transition` or `transition-all` (150-200ms)

### Active States

- Primary buttons: Shadow intensifies
- Nav items: Background brightens, border solidifies
- Forms: Focus ring with `focus:ring-2 focus:ring-white/20`

### Disabled States

- Opacity: `disabled:opacity-60`
- Cursor: `disabled:cursor-not-allowed`
- No hover effects

---

## Forms & Inputs

### Input Fields

**Text Inputs:**
```tsx
<input
  type="text"
  className="w-full rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white placeholder:text-slate-400 focus:border-white/40 focus:outline-none focus:ring-2 focus:ring-white/20"
  placeholder="Enter description"
/>
```

**Textareas:**
```tsx
<textarea
  rows={3}
  className="w-full rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
  placeholder="Optional notes"
/>
```

**Select Dropdowns:**
```tsx
<select className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white">
  <option>Option 1</option>
  <option>Option 2</option>
</select>
```

**File Upload:**
```tsx
<input
  type="file"
  className="rounded-2xl border border-dashed border-white/30 bg-white/5 px-3 py-2 text-white file:text-white"
/>
```

### Labels

```tsx
<label className="flex flex-col gap-1">
  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Category</span>
  <input {...} />
</label>
```

### Form Layout

**Standard Form:**
```tsx
<form className="space-y-4" onSubmit={handleSubmit}>
  <label className="flex flex-col gap-1">
    <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Field Label</span>
    <input {...} />
  </label>
  {/* More fields */}
  <button type="submit">Submit</button>
</form>
```

**Two-Column Form (desktop):**
```tsx
<div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
  <label>...</label>
  <label>...</label>
</div>
```

### Validation & Error States

```tsx
// Error state
<input className="border-rose-500 focus:ring-rose-500" />
<p className="mt-1 text-xs text-rose-300">This field is required</p>

// Success state
<input className="border-emerald-500 focus:ring-emerald-500" />
```

---

## Data Visualization

### Currency Formatting

**Always use INR formatting:**
```tsx
import { formatINR } from "@/lib/format";

<p>{formatINR(12500)}</p>
// Output: ₹12,500
```

### Progress Bars

```tsx
<div className="h-2 overflow-hidden rounded-full bg-white/10">
  <div
    className="h-full rounded-full bg-gradient-to-r from-emerald-400 to-cyan-500"
    style={{ width: `${(allocated / estimate) * 100}%` }}
  />
</div>
```

### Trend Indicators

**Up (Credit):**
```tsx
<span className="inline-flex items-center gap-1 rounded-full bg-emerald-500/20 px-2 py-1 text-xs font-semibold text-emerald-300">
  <ArrowUpRight className="h-3 w-3" />
  Credit
</span>
```

**Down (Debit):**
```tsx
<span className="inline-flex items-center gap-1 rounded-full bg-rose-500/20 px-2 py-1 text-xs font-semibold text-rose-300">
  <ArrowDownRight className="h-3 w-3" />
  Debit
</span>
```

### Empty States

```tsx
<div className="flex flex-col items-center justify-center py-12 text-center">
  <p className="text-sm text-slate-300">No expenses recorded yet</p>
  <button className="mt-4 rounded-full bg-white/90 px-4 py-2 text-sm font-semibold text-slate-900">
    Add your first expense
  </button>
</div>
```

---

## Modals & Overlays

### Modal Structure

**Overlay + Container:**
```tsx
<div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
  <div className="w-full max-w-2xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
    {/* Modal content */}
  </div>
</div>
```

**Header:**
```tsx
<div className="mb-4 flex items-center justify-between">
  <div>
    <p className="text-xs uppercase tracking-[0.4em] text-slate-300">Modal Type</p>
    <p className="text-2xl font-semibold text-white">Modal Title</p>
  </div>
  <button
    onClick={onClose}
    className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
  >
    Close
  </button>
</div>
```

### Dialog Variants

- **Small:** `max-w-md` (alerts, confirmations)
- **Medium:** `max-w-2xl` (forms, payments)
- **Large:** `max-w-3xl` (expense entry, project details)

### Z-Index Hierarchy

- Base content: `z-0` to `z-10`
- Sticky headers: `z-10`
- Modals: `z-50`
- Toasts: `z-[60]`

---

## Responsive Design

### Breakpoints

| Name       | Width      | Grid Columns | Sidebar    | Notes                          |
|------------|------------|--------------|------------|--------------------------------|
| Mobile     | < 640px    | 1            | Hidden     | Stack everything, hamburger    |
| Tablet     | 641-1024px | 2            | Hidden     | Two-column grids               |
| Desktop    | ≥ 1024px   | 3-4          | Visible    | Full layout with sidebar       |

### Responsive Utilities

**Hide on Mobile:**
```tsx
<div className="hidden lg:block">Desktop Only</div>
```

**Show on Mobile:**
```tsx
<button className="lg:hidden">Menu</button>
```

**Responsive Grids:**
```tsx
<div className="grid grid-cols-1 gap-6 md:grid-cols-2 xl:grid-cols-4">
  {/* Auto-responsive */}
</div>
```

**Responsive Text:**
```tsx
<h1 className="text-2xl sm:text-3xl lg:text-4xl">Title</h1>
```

### Mobile Considerations

- **Modals become full-screen sheets** on mobile (`max-w-full` override)
- **Tables scroll horizontally** with sticky first column if needed
- **Touch targets:** Minimum 44x44px for tap areas
- **Bottom navigation:** Consider floating action buttons for primary actions

---

## Animation & Motion

### Transition Speeds

- **Fast interactions:** 150ms (hover, active)
- **Panel animations:** 200-300ms (panel transitions)
- **Modal entrance:** 200ms (fade + scale)

### CSS Classes

```tsx
// Standard transition
transition

// All properties
transition-all duration-300

// Specific property
transition-opacity duration-200
```

### Animation Examples

**Hover Scale:**
```tsx
<button className="transform transition-transform hover:scale-105">
  Click me
</button>
```

**Fade In:**
```tsx
<div className="animate-fadeIn">Content</div>

// Tailwind config:
@keyframes fadeIn {
  from { opacity: 0; }
  to { opacity: 1; }
}
```

**Width Animation (Progress Bar):**
```tsx
<div
  className="h-2 bg-emerald-500 transition-all duration-500 ease-out"
  style={{ width: `${progress}%` }}
/>
```

### Motion Guidelines

- **Avoid looping animations** in data-heavy contexts
- **Use easing:** `ease-out` for entering, `ease-in` for exiting
- **Reduce motion:** Respect `prefers-reduced-motion` media query

---

## Accessibility

### Keyboard Navigation

- **All interactive elements focusable:** Buttons, links, inputs
- **Focus ring:** `focus:ring-2 focus:ring-white/20 focus:outline-none`
- **Tab order:** Logical flow, avoid `tabIndex > 0`

### Screen Readers

**ARIA Labels:**
```tsx
<button aria-label="Close dialog">
  <X className="h-4 w-4" />
</button>
```

**Hidden Text:**
```tsx
<span className="sr-only">Accessible description</span>
```

### Color Contrast

- **WCAG AA:** Maintain ≥4.5:1 contrast for text
- **Test both themes:** Dark and light mode
- **Override text colors** in light mode via CSS (see `globals.css`)

### Semantic HTML

- Use `<nav>`, `<main>`, `<section>`, `<header>`, `<footer>`
- Forms: `<label>` elements with `for` attributes or wrapping inputs
- Tables: `<thead>`, `<tbody>`, `<th scope="col">`

### Focus Management

- **Modal opens:** Focus first input or close button
- **Modal closes:** Return focus to trigger element
- **Trap focus** inside modals while open

---

## Code Patterns

### Component Structure

```tsx
// 1. Type definitions
type ComponentProps = {
  title: string;
  onSave: () => void;
};

// 2. Component function
export function Component({ title, onSave }: ComponentProps) {
  // 3. State
  const [value, setValue] = useState("");

  // 4. Effects
  useEffect(() => {
    // Side effects
  }, []);

  // 5. Handlers
  const handleSubmit = (event: FormEvent) => {
    event.preventDefault();
    onSave();
  };

  // 6. Render
  return (
    <GlassPanel variant="graphite" title={title}>
      {/* Content */}
    </GlassPanel>
  );
}
```

### Styling Utilities

**Use `twMerge` for conditional classes:**
```tsx
import { twMerge } from "tailwind-merge";

<div className={twMerge(
  "base-class",
  condition && "conditional-class",
  className // Allow override
)} />
```

**CSS Variables for Theme Values:**
```tsx
<div style={{ background: 'var(--panel-graphite-bg)' }} />
```

### API Integration

```tsx
// Fetch on mount
useEffect(() => {
  const fetchData = async () => {
    const response = await fetch("/api/expenses");
    const data = await response.json();
    setExpenses(data.expenses);
  };
  fetchData();
}, []);

// POST with loading state
const [loading, setLoading] = useState(false);

const handleSubmit = async (payload: ExpenseFormData) => {
  setLoading(true);
  try {
    const response = await fetch("/api/expenses", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
    });
    if (!response.ok) throw new Error("Failed");
    const data = await response.json();
    showToast("Expense added!", "success");
  } catch (error) {
    showToast("Error saving expense", "error");
  } finally {
    setLoading(false);
  }
};
```

---

## Do's and Don'ts

### Visual Design

✅ **Do:**
- Use glassmorphic panels for all containers
- Maintain consistent border radius (`rounded-2xl`, `rounded-3xl`, `rounded-full`)
- Apply backdrop blur for layered depth
- Use variant-specific shadows and gradients
- Ensure adequate contrast in both themes

❌ **Don't:**
- Mix flat colors with glassmorphic panels
- Use sharp corners (`rounded-none`)
- Stack too many layers (depth > 3 levels gets muddy)
- Override theme-specific text colors without testing both modes
- Use pure white/black backgrounds

---

### Typography

✅ **Do:**
- Use uppercase with wide tracking for microcopy labels
- Bold financial numbers (600 weight)
- Maintain hierarchy: titles > metrics > body > labels
- Format all currency with `formatINR()`

❌ **Don't:**
- Mix font families (stick to Geist Sans)
- Use font sizes smaller than 10px
- Set text color without considering theme override
- Leave numbers unformatted (always use currency helpers)

---

### Layout & Spacing

✅ **Do:**
- Use consistent vertical rhythm (`space-y-3`, `space-y-6`)
- Constrain max-width for readability (`max-w-7xl`)
- Stack on mobile, multi-column on desktop
- Provide horizontal scroll for tables on small screens

❌ **Don't:**
- Hard-code pixel margins/padding outside Tailwind classes
- Create custom grid systems (use Tailwind's grid utilities)
- Ignore mobile breakpoints
- Let content overflow without scroll

---

### Components

✅ **Do:**
- Wrap all sections in `<GlassPanel>`
- Use `StatusBadge` for status indicators
- Provide `actions` prop for panel controls
- Extract reusable components when used 3+ times

❌ **Don't:**
- Create inline styled divs for panels
- Hardcode colors in component props
- Mix different status badge styles
- Duplicate component logic

---

### Interactions

✅ **Do:**
- Provide clear hover/focus states
- Disable buttons during loading states
- Show loading spinners or "Uploading..." text
- Confirm destructive actions with modals
- Display success/error toasts

❌ **Don't:**
- Leave buttons without disabled states
- Allow double-submissions (disable on click)
- Hide feedback on user actions
- Use generic error messages ("Error occurred")

---

### Accessibility

✅ **Do:**
- Include ARIA labels for icon-only buttons
- Maintain keyboard navigation
- Test with screen readers
- Respect `prefers-reduced-motion`
- Ensure 4.5:1 contrast ratios

❌ **Don't:**
- Use color alone to convey information
- Remove focus indicators
- Block keyboard access
- Ignore semantic HTML

---

### Performance

✅ **Do:**
- Paginate large lists
- Use `useMemo` for expensive calculations
- Lazy load modals/heavy components
- Optimize images and attachments

❌ **Don't:**
- Load all data on initial render
- Recalculate on every render without memoization
- Use uncompressed images
- Fetch data repeatedly without caching

---

## Quick Reference

### Common Class Combinations

**Panel Container:**
```tsx
rounded-3xl border border-white/10 bg-white/5 p-6 backdrop-blur-2xl
```

**Primary Button:**
```tsx
rounded-full bg-white/90 px-4 py-2 text-sm font-semibold text-slate-900 shadow-lg transition hover:bg-white disabled:opacity-60
```

**Input Field:**
```tsx
rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white focus:border-white/40 focus:ring-2 focus:ring-white/20
```

**Metric Display:**
```tsx
text-2xl font-semibold text-white
```

**Label:**
```tsx
text-xs uppercase tracking-[0.3em] text-slate-300
```

**Card/Row:**
```tsx
rounded-2xl border border-white/10 bg-white/5 px-4 py-3
```

---

## Version History

- **v1.0 (Nov 2025):** Initial comprehensive UI guidelines document
- Based on `DESIGN_GUIDELINES.md` and existing component implementations

---

## Feedback & Updates

For questions or suggestions, open an issue in the repository. As the design evolves, update this document to reflect new patterns and components.

**Maintained by:** Sparrow Expenses Team
**Repository:** [GitHub](https://github.com/yourusername/personal-expensev1)
