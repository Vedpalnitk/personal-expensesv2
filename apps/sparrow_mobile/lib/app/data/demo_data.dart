import 'package:flutter/material.dart';

enum CurrencyUnit { usd, inr }

enum InsightTone { info, positive, warning }

enum LedgerKind { expense, income, investment, transfer }

class CurrencySummary {
  const CurrencySummary({
    required this.label,
    required this.amount,
    required this.momDeltaLabel,
    required this.cashLabel,
    required this.trendValues,
    required this.trendLabels,
    required this.momDeltaPositive,
  });

  final String label;
  final String amount;
  final String momDeltaLabel;
  final String cashLabel;
  final List<double> trendValues;
  final List<String> trendLabels;
  final bool momDeltaPositive;
}

class InsightItem {
  const InsightItem({
    required this.title,
    required this.detail,
    required this.metric,
    required this.tone,
  });

  final String title;
  final String detail;
  final String metric;
  final InsightTone tone;
}

class TrendPoint {
  const TrendPoint({
    required this.label,
    required this.income,
    required this.expense,
  });

  final String label;
  final double income;
  final double expense;
}

class AllocationSlice {
  const AllocationSlice({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

class GoalItemData {
  const GoalItemData({
    required this.title,
    required this.type,
    required this.savedLabel,
    required this.targetLabel,
    required this.remainingLabel,
    required this.progress,
    required this.status,
    required this.priority,
  });

  final String title;
  final String type;
  final String savedLabel;
  final String targetLabel;
  final String remainingLabel;
  final double progress;
  final String status;
  final String priority;
}

class LedgerRowData {
  const LedgerRowData({
    required this.id,
    required this.dateValue,
    required this.dateLabel,
    required this.title,
    required this.category,
    required this.account,
    required this.currency,
    required this.amount,
    required this.amountLabel,
    required this.kind,
    this.notes,
  });

  final String id;
  final DateTime dateValue;
  final String dateLabel;
  final String title;
  final String category;
  final String account;
  final String currency;
  final double amount;
  final String amountLabel;
  final LedgerKind kind;
  final String? notes;

  bool get isEditable => kind != LedgerKind.transfer;

  bool get isTransferIn => kind == LedgerKind.transfer && amount > 0;

  bool get isTransferOut => kind == LedgerKind.transfer && amount < 0;
}

class BudgetRowData {
  const BudgetRowData({
    required this.label,
    required this.budget,
    required this.spent,
  });

  final String label;
  final double budget;
  final double spent;
}

class FlowRowData {
  const FlowRowData({
    required this.from,
    required this.to,
    required this.amount,
    required this.amountLabel,
  });

  final String from;
  final String to;
  final double amount;
  final String amountLabel;
}

class SectionPreviewData {
  const SectionPreviewData({
    required this.title,
    required this.subtitle,
    required this.items,
  });

  final String title;
  final String subtitle;
  final List<String> items;
}

class SparrowDemoData {
  static const Map<CurrencyUnit, CurrencySummary> netWorth = {
    CurrencyUnit.usd: CurrencySummary(
      label: 'USD',
      amount: '\$29,469.19',
      momDeltaLabel: '-2.3% · MoM',
      cashLabel: 'Cash \$29,469.19 · Liabilities \$0.00',
      trendValues: [30820, 30410, 30180, 29740, 29520, 29469],
      trendLabels: ['Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep'],
      momDeltaPositive: false,
    ),
    CurrencyUnit.inr: CurrencySummary(
      label: 'INR',
      amount: '₹31,569.61',
      momDeltaLabel: '+0.0% · MoM',
      cashLabel: 'Cash ₹31,569.61 · Liabilities ₹0.00',
      trendValues: [31510, 31530, 31540, 31552, 31568, 31570],
      trendLabels: ['Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep'],
      momDeltaPositive: true,
    ),
  };

  static const List<InsightItem> insights = [
    InsightItem(
      title: 'Monthly spend trend',
      detail: 'Spend is \$700.00, +0.0% vs last month.',
      metric: '\$700.00',
      tone: InsightTone.info,
    ),
    InsightItem(
      title: 'Savings rate',
      detail: 'Savings rate is 93.3% based on tracked income vs expenses.',
      metric: '93.3%',
      tone: InsightTone.positive,
    ),
    InsightItem(
      title: 'Top spending category',
      detail: 'Car insurance leads with \$6,358.54 spent.',
      metric: '\$6,358.54',
      tone: InsightTone.info,
    ),
  ];

  static const List<TrendPoint> incomeVsExpense = [
    TrendPoint(label: 'Apr', income: 9500, expense: 700),
    TrendPoint(label: 'May', income: 9500, expense: 700),
    TrendPoint(label: 'Jun', income: 9500, expense: 700),
    TrendPoint(label: 'Jul', income: 9500, expense: 700),
    TrendPoint(label: 'Aug', income: 9500, expense: 700),
    TrendPoint(label: 'Sep', income: 9500, expense: 700),
  ];

  static const List<AllocationSlice> investmentMix = [
    AllocationSlice(label: 'Cash', value: 61, color: Color(0xFF38BDF8)),
    AllocationSlice(label: 'Bills', value: 18, color: Color(0xFF34D399)),
    AllocationSlice(label: 'Goals', value: 14, color: Color(0xFFF472B6)),
    AllocationSlice(label: 'Transfers', value: 7, color: Color(0xFFFBBF24)),
  ];

  static const List<GoalItemData> goals = [
    GoalItemData(
      title: 'Car Repair',
      type: 'Other',
      savedLabel: '\$200.00',
      targetLabel: '\$1,500.00',
      remainingLabel: '\$1,300.00',
      progress: 0.13,
      status: 'IN PROGRESS',
      priority: 'Low',
    ),
  ];

  static final List<LedgerRowData> ledgerRows = [
    LedgerRowData(
      id: 'ledger-2026-09-08-car-insurance',
      dateValue: DateTime(2026, 9, 8),
      dateLabel: '08 Sep 2026',
      title: 'Transport · Car insurance',
      category: 'Car insurance',
      account: 'Chase Checking',
      currency: 'USD',
      amount: 700,
      amountLabel: '\$700.00',
      kind: LedgerKind.expense,
      notes: 'Recurring vehicle coverage',
    ),
    LedgerRowData(
      id: 'ledger-2026-08-08-car-insurance',
      dateValue: DateTime(2026, 8, 8),
      dateLabel: '08 Aug 2026',
      title: 'Transport · Car insurance',
      category: 'Car insurance',
      account: 'Chase Checking',
      currency: 'USD',
      amount: 700,
      amountLabel: '\$700.00',
      kind: LedgerKind.expense,
      notes: 'Auto-debited from checking',
    ),
    LedgerRowData(
      id: 'ledger-2026-07-08-car-insurance',
      dateValue: DateTime(2026, 7, 8),
      dateLabel: '08 Jul 2026',
      title: 'Transport · Car insurance',
      category: 'Car insurance',
      account: 'Chase Checking',
      currency: 'USD',
      amount: 700,
      amountLabel: '\$700.00',
      kind: LedgerKind.expense,
    ),
    LedgerRowData(
      id: 'ledger-2026-06-21-transfer-out',
      dateValue: DateTime(2026, 6, 21),
      dateLabel: '21 Jun 2026',
      title: 'Transfer to ICICI Savings',
      category: 'Transfers',
      account: 'Chase Checking',
      currency: 'USD',
      amount: -1200,
      amountLabel: '-\$1,200.00',
      kind: LedgerKind.transfer,
      notes: 'Monthly remittance to INR reserve',
    ),
    LedgerRowData(
      id: 'ledger-2026-05-29-payroll',
      dateValue: DateTime(2026, 5, 29),
      dateLabel: '29 May 2026',
      title: 'Payroll deposit',
      category: 'Salary',
      account: 'Chase Checking',
      currency: 'USD',
      amount: 10500,
      amountLabel: '\$10,500.00',
      kind: LedgerKind.income,
      notes: 'Primary salary credit',
    ),
    LedgerRowData(
      id: 'ledger-2026-04-30-brokerage',
      dateValue: DateTime(2026, 4, 30),
      dateLabel: '30 Apr 2026',
      title: 'Fid Bkg Svc LLC Moneyline',
      category: 'Investment',
      account: 'Chase Checking',
      currency: 'USD',
      amount: 2500,
      amountLabel: '\$2,500.00',
      kind: LedgerKind.investment,
      notes: 'Monthly brokerage transfer',
    ),
    LedgerRowData(
      id: 'ledger-2026-03-12-utilities',
      dateValue: DateTime(2026, 3, 12),
      dateLabel: '12 Mar 2026',
      title: 'Home · Utilities',
      category: 'Utilities',
      account: 'Chase Checking',
      currency: 'USD',
      amount: 190,
      amountLabel: '\$190.00',
      kind: LedgerKind.expense,
    ),
    LedgerRowData(
      id: 'ledger-2025-12-30-santander',
      dateValue: DateTime(2025, 12, 30),
      dateLabel: '30 Dec 2025',
      title: 'Santander Billpay PPD ID: 1363149993',
      category: 'Other',
      account: 'Chase Checking',
      currency: 'USD',
      amount: 615.36,
      amountLabel: '\$615.36',
      kind: LedgerKind.expense,
      notes: 'Statement-backed payment',
    ),
    LedgerRowData(
      id: 'ledger-2025-12-30-investment',
      dateValue: DateTime(2025, 12, 30),
      dateLabel: '30 Dec 2025',
      title: 'Fid Bkg Svc LLC Moneyline',
      category: 'Investment',
      account: 'Chase Checking',
      currency: 'USD',
      amount: 2500,
      amountLabel: '\$2,500.00',
      kind: LedgerKind.investment,
      notes: 'Year-end allocation',
    ),
    LedgerRowData(
      id: 'ledger-2025-12-29-payroll',
      dateValue: DateTime(2025, 12, 29),
      dateLabel: '29 Dec 2025',
      title: 'Payroll Deposit',
      category: 'Salary',
      account: 'Chase Checking',
      currency: 'USD',
      amount: 10500,
      amountLabel: '\$10,500.00',
      kind: LedgerKind.income,
      notes: 'Closing payroll for the year',
    ),
    LedgerRowData(
      id: 'ledger-2026-02-08-transfer-inr',
      dateValue: DateTime(2026, 2, 8),
      dateLabel: '08 Feb 2026',
      title: 'Transfer from Chase Checking',
      category: 'Transfers',
      account: 'ICICI Savings',
      currency: 'INR',
      amount: 98000,
      amountLabel: '₹98,000.00',
      kind: LedgerKind.transfer,
      notes: 'Inbound transfer from USD reserve',
    ),
    LedgerRowData(
      id: 'ledger-2026-01-29-salary-inr',
      dateValue: DateTime(2026, 1, 29),
      dateLabel: '29 Jan 2026',
      title: 'Payroll deposit',
      category: 'Salary',
      account: 'ICICI Savings',
      currency: 'INR',
      amount: 85000,
      amountLabel: '₹85,000.00',
      kind: LedgerKind.income,
      notes: 'Consulting payout',
    ),
    LedgerRowData(
      id: 'ledger-2026-01-11-rent-inr',
      dateValue: DateTime(2026, 1, 11),
      dateLabel: '11 Jan 2026',
      title: 'Housing · Rent / Mortgage',
      category: 'Rent / Mortgage',
      account: 'ICICI Savings',
      currency: 'INR',
      amount: 12450,
      amountLabel: '₹12,450.00',
      kind: LedgerKind.expense,
      notes: 'Monthly housing payment',
    ),
    LedgerRowData(
      id: 'ledger-2025-11-22-remittance-inr',
      dateValue: DateTime(2025, 11, 22),
      dateLabel: '22 Nov 2025',
      title: 'Family remittance',
      category: 'Other income',
      account: 'ICICI Savings',
      currency: 'INR',
      amount: 22000,
      amountLabel: '₹22,000.00',
      kind: LedgerKind.income,
    ),
  ];

  static const List<BudgetRowData> budgetRows = [
    BudgetRowData(label: 'Transport', budget: 1000, spent: 700),
    BudgetRowData(label: 'Utilities', budget: 450, spent: 190),
    BudgetRowData(label: 'Housing', budget: 3200, spent: 2800),
    BudgetRowData(label: 'Credit card', budget: 1500, spent: 860),
  ];

  static const List<FlowRowData> flowRows = [
    FlowRowData(
      from: 'Salary',
      to: 'Pool',
      amount: 9500,
      amountLabel: '\$9,500',
    ),
    FlowRowData(
      from: 'Pool',
      to: 'Car insurance',
      amount: 700,
      amountLabel: '\$700',
    ),
    FlowRowData(
      from: 'Pool',
      to: 'Housing',
      amount: 2800,
      amountLabel: '\$2,800',
    ),
    FlowRowData(
      from: 'Pool',
      to: 'Savings goals',
      amount: 200,
      amountLabel: '\$200',
    ),
    FlowRowData(
      from: 'Pool',
      to: 'Reserve cash',
      amount: 5800,
      amountLabel: '\$5,800',
    ),
  ];

  static const List<SectionPreviewData> moreSections = [
    SectionPreviewData(
      title: 'Income',
      subtitle:
          'Income overview, cadence, mix, savings & deposits, and income ledger.',
      items: [
        'Income overview',
        'Income cadence',
        'Income mix',
        'Savings & deposits',
        'Income ledger',
      ],
    ),
    SectionPreviewData(
      title: 'Expenses',
      subtitle:
          'Expenses overview, monthly budgets, category breakdown, and expenses log.',
      items: [
        'Expenses overview',
        'Monthly budgets',
        'Expense category breakdown',
        'Expenses',
      ],
    ),
    SectionPreviewData(
      title: 'Investments',
      subtitle:
          'Tracked contributions, allocation, cumulative invested, and investment log.',
      items: [
        'Investments overview',
        'Investment cadence',
        'Cumulative invested',
        'Allocation by account',
      ],
    ),
    SectionPreviewData(
      title: 'Settings',
      subtitle: 'Profile, currencies, accounts, categories, and AI ingestion.',
      items: [
        'Profile',
        'Currencies',
        'Accounts',
        'Income categories',
        'Expense categories',
        'Ingestion',
      ],
    ),
  ];
}
