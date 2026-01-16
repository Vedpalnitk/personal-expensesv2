// Values manually transcribed from docs/expenses-*.jpeg screenshots so
// the console mirrors the historical spreadsheet without retyping inside the UI.

export type FloorBalance = {
  id: string;
  floor: string;
  balance: number;
  updated: string;
  note?: string;
};

export type ExpenseRecord = {
  id: string;
  month: string;
  electricity: number;
  maid: number;
  misc: number;
  description: string;
  allocations: { floor: string; value: number }[];
  sheetRef: string;
};

export type TransferRecord = {
  id: string;
  date: string;
  from: string;
  to: string;
  amount: number;
  recordedOn: string;
  reference?: string;
};

export type VendorPaymentRecord = {
  id: string;
  vendor: string;
  service: string;
  amount: number;
  from: string;
  invoiceDate: string;
  dueDate: string;
  status: "PAID" | "DUE" | "SCHEDULED";
  method: string;
  reference: string;
};

export type GoalItem = {
  id: string;
  name: string;
  currency?: string;
  description?: string;
  type: "SAVINGS" | "DEBT_PAYOFF" | "INVESTMENT" | "EXPENSE_REDUCTION" | "INCOME_INCREASE" | "EMERGENCY_FUND" | "OTHER";
  status: "NOT_STARTED" | "IN_PROGRESS" | "ACHIEVED" | "ABANDONED";
  targetAmount: number;
  currentAmount: number;
  targetDate?: string;
  startDate?: string;
  completedDate?: string;
  priority: number; // 1=High, 2=Medium, 3=Low
  progress: number; // Percentage
  notes?: string;
  attachments: string[];
};

export const floorBalances: FloorBalance[] = [
  {
    id: "f1",
    floor: "Household Pool",
    balance: 16874.25,
    updated: "03 Nov 2025",
    note: "Shared wallet",
  },
  {
    id: "f2",
    floor: "Parents Suite",
    balance: -28709.92,
    updated: "03 Nov 2025",
  },
  {
    id: "f3",
    floor: "Home Office",
    balance: -13672.92,
    updated: "03 Nov 2025",
  },
  {
    id: "f4",
    floor: "Guest Loft",
    balance: -25484.92,
    updated: "03 Nov 2025",
  },
];

export const expenseRecords: ExpenseRecord[] = [
  {
    id: "jul-24",
    month: "Jul-24",
    electricity: 0,
    maid: 2500,
    misc: 9125.5,
    description: "House help salary, pantry restock, appliance service",
    allocations: [
      { floor: "Household Pool", value: 10895 },
      { floor: "Parents Suite", value: 10245 },
      { floor: "Home Office", value: 10245 },
      { floor: "Guest Loft", value: 10365 },
    ],
    sheetRef: "docs/expenses-1.jpeg",
  },
  {
    id: "aug-24",
    month: "Aug-24",
    electricity: 0,
    maid: 2500,
    misc: 837.18,
    description: "Water purifier filters, house help overtime",
    allocations: [
      { floor: "Household Pool", value: 11275 },
      { floor: "Parents Suite", value: 10505 },
      { floor: "Home Office", value: 10505 },
      { floor: "Guest Loft", value: 10505 },
    ],
    sheetRef: "docs/expenses-1.jpeg",
  },
  {
    id: "sep-24",
    month: "Sep-24",
    electricity: 0,
    maid: 2500,
    misc: 10605.9,
    description: "Deep cleaning, balcony railing fixes, AMC",
    allocations: [
      { floor: "Household Pool", value: 12875 },
      { floor: "Parents Suite", value: 12425 },
      { floor: "Home Office", value: 12185 },
      { floor: "Guest Loft", value: 12605 },
    ],
    sheetRef: "docs/expenses-1.jpeg",
  },
  {
    id: "oct-24",
    month: "Oct-24",
    electricity: 0,
    maid: 2500,
    misc: 11463.25,
    description: "Overhead tank sensors, plumber visit, smart lighting",
    allocations: [
      { floor: "Household Pool", value: 12675 },
      { floor: "Parents Suite", value: 12255 },
      { floor: "Home Office", value: 11955 },
      { floor: "Guest Loft", value: 12355 },
    ],
    sheetRef: "docs/expenses-1.jpeg",
  },
  {
    id: "nov-24",
    month: "Nov-24",
    electricity: 0,
    maid: 2500,
    misc: 11640.08,
    description: "Appliance AMC, CCTV upgrades, water motor repair",
    allocations: [
      { floor: "Household Pool", value: 13610 },
      { floor: "Parents Suite", value: 13265 },
      { floor: "Home Office", value: 12985 },
      { floor: "Guest Loft", value: 13365 },
    ],
    sheetRef: "docs/expenses-1.jpeg",
  },
  {
    id: "dec-24",
    month: "Dec-24",
    electricity: 0,
    maid: 2500,
    misc: 10596.5,
    description: "Solar cleaning, living room repaint",
    allocations: [
      { floor: "Household Pool", value: 11850 },
      { floor: "Parents Suite", value: 11410 },
      { floor: "Home Office", value: 11145 },
      { floor: "Guest Loft", value: 11525 },
    ],
    sheetRef: "docs/expenses-1.jpeg",
  },
  {
    id: "jan-25",
    month: "Jan-25",
    electricity: 450,
    maid: 2500,
    misc: 9800,
    description: "Inverter and generator service, foyer fixtures",
    allocations: [
      { floor: "Household Pool", value: 12325 },
      { floor: "Parents Suite", value: 11875 },
      { floor: "Home Office", value: 11625 },
      { floor: "Guest Loft", value: 12025 },
    ],
    sheetRef: "docs/expenses-1.jpeg",
  },
];

export const transfers: TransferRecord[] = [
  { id: "p1", date: "Jul-24", from: "Household Pool", to: "Parents Suite", amount: 2000, recordedOn: "02 Jul 2024" },
  { id: "p2", date: "Aug-24", from: "Household Pool", to: "Parents Suite", amount: 3000, recordedOn: "03 Aug 2024" },
  { id: "p3", date: "Sep-24", from: "Household Pool", to: "Parents Suite", amount: 3200, recordedOn: "03 Sep 2024" },
  { id: "p4", date: "Oct-24", from: "Household Pool", to: "Parents Suite", amount: 3500, recordedOn: "03 Oct 2024" },
  { id: "p5", date: "Nov-24", from: "Household Pool", to: "Parents Suite", amount: 3500, recordedOn: "03 Nov 2024" },
  { id: "p6", date: "Dec-24", from: "Household Pool", to: "Parents Suite", amount: 3500, recordedOn: "03 Dec 2024" },
  { id: "p7", date: "Jan-25", from: "Household Pool", to: "Parents Suite", amount: 3600, recordedOn: "03 Jan 2025" },
  { id: "p8", date: "Feb-25", from: "Household Pool", to: "Parents Suite", amount: 3600, recordedOn: "03 Feb 2025" },
  { id: "p9", date: "Mar-25", from: "Household Pool", to: "Parents Suite", amount: 3600, recordedOn: "03 Mar 2025" },
  { id: "p10", date: "Apr-25", from: "Household Pool", to: "Parents Suite", amount: 3700, recordedOn: "03 Apr 2025" },
  { id: "p11", date: "May-25", from: "Household Pool", to: "Parents Suite", amount: 3700, recordedOn: "03 May 2025" },
  { id: "p12", date: "Jun-25", from: "Household Pool", to: "Parents Suite", amount: 3700, recordedOn: "03 Jun 2025" },
  { id: "p13", date: "Jul-25", from: "Household Pool", to: "Parents Suite", amount: 3500, recordedOn: "03 Jul 2025" },
  { id: "p14", date: "Aug-25", from: "Household Pool", to: "Parents Suite", amount: 3500, recordedOn: "03 Aug 2025" },
  { id: "p15", date: "Sep-25", from: "Household Pool", to: "Parents Suite", amount: 3500, recordedOn: "03 Sep 2025" },
  { id: "p16", date: "Oct-25", from: "Household Pool", to: "Parents Suite", amount: 3500, recordedOn: "03 Oct 2025" },
  { id: "p17", date: "Nov-25", from: "Household Pool", to: "Parents Suite", amount: 3500, recordedOn: "03 Nov 2025" },
];

export const vendorPayments: VendorPaymentRecord[] = [
  {
    id: "vendor-1",
    vendor: "Crystal Clean Services",
    service: "Housekeeping & laundry reset",
    amount: 18500,
    from: "Household Pool",
    invoiceDate: "2025-10-28",
    dueDate: "2025-11-05",
    status: "PAID",
    method: "UPI",
    reference: "UPI-CCS-1125",
  },
  {
    id: "vendor-2",
    vendor: "ApplianceCare AMC",
    service: "Kitchen + laundry appliance cover",
    amount: 32600,
    from: "Parents Suite",
    invoiceDate: "2025-10-15",
    dueDate: "2025-11-15",
    status: "DUE",
    method: "Bank transfer",
    reference: "NEFT-LC-2231",
  },
  {
    id: "vendor-3",
    vendor: "Aquaflow Systems",
    service: "Hydro tank sensors",
    amount: 14250,
    from: "Home Office",
    invoiceDate: "2025-11-01",
    dueDate: "2025-11-12",
    status: "SCHEDULED",
    method: "UPI",
    reference: "UPI-AFS-4578",
  },
  {
    id: "vendor-4",
    vendor: "SecureNest Monitoring",
    service: "CCTV storage + monitoring",
    amount: 9800,
    from: "Household Pool",
    invoiceDate: "2025-10-20",
    dueDate: "2025-11-03",
    status: "PAID",
    method: "Credit card",
    reference: "POS-SW-7781",
  },
  {
    id: "vendor-5",
    vendor: "GreenTouch Landscaping",
    service: "Garden upkeep & consumables",
    amount: 12600,
    from: "Parents Suite",
    invoiceDate: "2025-10-30",
    dueDate: "2025-11-10",
    status: "DUE",
    method: "UPI",
    reference: "UPI-GTL-8894",
  },
  {
    id: "vendor-6",
    vendor: "BlueNova Energy",
    service: "Solar cleaning quarterly",
    amount: 15400,
    from: "Guest Loft",
    invoiceDate: "2025-09-28",
    dueDate: "2025-10-05",
    status: "PAID",
    method: "Bank transfer",
    reference: "NEFT-BN-9915",
  },
];

export const goalItems: GoalItem[] = [
  {
    id: "goal-1",
    name: "Emergency Fund",
    description: "Build 6 months of household expenses reserve",
    type: "EMERGENCY_FUND",
    status: "IN_PROGRESS",
    targetAmount: 300000,
    currentAmount: 180000,
    targetDate: "2025-12-31",
    startDate: "2025-01-01",
    priority: 1,
    progress: 60,
    notes: "High priority for financial security",
    attachments: [],
  },
  {
    id: "goal-2",
    name: "Kitchen Renovation Savings",
    description: "Save for kitchen remodel phase 2",
    type: "SAVINGS",
    status: "IN_PROGRESS",
    targetAmount: 680000,
    currentAmount: 420000,
    targetDate: "2025-12-31",
    startDate: "2025-06-01",
    priority: 2,
    progress: 61.8,
    notes: "Ongoing renovations",
    attachments: ["docs/expenses-1.jpeg"],
  },
  {
    id: "goal-3",
    name: "Reduce Monthly Utilities",
    description: "Lower electricity bill by 20%",
    type: "EXPENSE_REDUCTION",
    status: "IN_PROGRESS",
    targetAmount: 2000,
    currentAmount: 600,
    targetDate: "2026-03-31",
    startDate: "2025-11-01",
    priority: 2,
    progress: 30,
    notes: "Solar optimization ongoing",
    attachments: [],
  },
  {
    id: "goal-4",
    name: "Investment Portfolio Growth",
    description: "Grow investment portfolio to ₹500K",
    type: "INVESTMENT",
    status: "NOT_STARTED",
    targetAmount: 500000,
    currentAmount: 0,
    targetDate: "2026-12-31",
    startDate: "2026-01-01",
    priority: 3,
    progress: 0,
    notes: "Plan to start systematic investing",
    attachments: [],
  },
];
