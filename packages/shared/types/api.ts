/**
 * API Types - Shared contract between Web and Mobile apps
 *
 * This file documents the API request/response types.
 * iOS Swift models should mirror these types.
 */

// ============================================
// ENUMS
// ============================================

export type Currency = 'USD' | 'INR' | 'EUR' | 'GBP' | 'SGD';

export type UserRole = 'OWNER' | 'ADMIN' | 'MEMBER';

export type FolioRole = 'OWNER' | 'MEMBER';

export type AccountCategory = 'SAVINGS' | 'DEPOSIT' | 'INVESTMENT' | 'CREDIT_CARD';

export type Recurrence = 'NONE' | 'WEEKLY' | 'MONTHLY' | 'QUARTERLY' | 'YEARLY';

export type GoalStatus = 'NOT_STARTED' | 'IN_PROGRESS' | 'ACHIEVED' | 'ABANDONED';

export type VendorPaymentStatus = 'PAID' | 'DUE' | 'SCHEDULED';

export type LedgerEntryType = 'EXPENSE' | 'INCOME' | 'INVESTMENT' | 'TRANSFER';

export type TransactionType = 'DEBIT' | 'CREDIT' | 'TRANSFER_OUT' | 'TRANSFER_IN';

// ============================================
// AUTH
// ============================================

export interface LoginRequest {
  email: string;
  password: string;
}

export interface LoginResponse {
  user: User;
  token?: string; // Session token for mobile
}

export interface User {
  id: string;
  email: string;
  name: string | null;
  avatarUrl: string | null;
  role: UserRole;
  createdAt: string; // ISO 8601
}

export interface MeResponse {
  user: User;
  activeFolio: {
    id: string;
    name: string;
    role: FolioRole;
  } | null;
  settings: {
    primaryCurrency: Currency;
    secondaryCurrency: Currency | null;
  };
}

// ============================================
// EXPENSES
// ============================================

export interface Expense {
  id: string;
  description: string;
  amount: number; // Decimal as number
  currency: Currency;
  date: string; // ISO 8601
  categoryId: string | null;
  category: ExpenseCategory | null;
  accountId: string | null;
  goalId: string | null;
  attachmentKeys: string[];
  attachmentUrl: string | null;
  recurrence: Recurrence;
  recurrenceEndDate: string | null;
  recurrenceCount: number | null;
  createdAt: string;
  updatedAt: string;
}

export interface ExpenseCategory {
  id: string;
  name: string;
  icon: string | null;
  color: string | null; // Hex color
  groupId: string;
  groupName: string;
}

export interface CreateExpenseRequest {
  description: string;
  amount: number;
  currency: Currency;
  date: string; // ISO 8601
  categoryId?: string;
  accountId?: string;
  goalId?: string;
  recurrence?: Recurrence;
  recurrenceEndDate?: string;
  recurrenceCount?: number;
}

export interface UpdateExpenseRequest {
  id: string;
  description?: string;
  amount?: number;
  currency?: Currency;
  date?: string;
  categoryId?: string | null;
  accountId?: string | null;
  goalId?: string | null;
}

export interface ExpensesResponse {
  expenses: Expense[];
  categories: ExpenseCategory[];
}

// ============================================
// INCOME
// ============================================

export interface Income {
  id: string;
  description: string;
  amount: number;
  currency: Currency;
  date: string;
  categoryId: string | null;
  category: TransactionCategory | null;
  accountId: string | null;
  recurrence: Recurrence;
  createdAt: string;
}

export interface TransactionCategory {
  id: string;
  name: string;
  type: 'INCOME' | 'EXPENSE';
  isSystem: boolean;
}

export interface CreateIncomeRequest {
  description: string;
  amount: number;
  currency: Currency;
  date: string;
  categoryId?: string;
  accountId?: string;
  recurrence?: Recurrence;
  recurrenceEndDate?: string;
  recurrenceCount?: number;
}

export interface IncomeResponse {
  income: Income[];
  categories: TransactionCategory[];
}

// ============================================
// ACCOUNTS
// ============================================

export interface UserAccount {
  id: string;
  name: string;
  category: AccountCategory;
  currency: Currency;
  balance: number; // Calculated
  recentTransactions: AccountTransaction[];
}

export interface AccountTransaction {
  id: string;
  type: TransactionType;
  amount: number;
  description: string | null;
  date: string;
  balanceAfter: number | null;
}

export interface CreateAccountRequest {
  name: string;
  category: AccountCategory;
  currency: Currency;
  initialBalance?: number;
}

export interface TransferRequest {
  fromAccountId: string;
  toAccountId: string;
  amount: number;
  description?: string;
  date: string;
  recurrence?: Recurrence;
  recurrenceEndDate?: string;
  recurrenceCount?: number;
}

export interface AccountsResponse {
  accounts: UserAccount[];
}

// ============================================
// BUDGETS
// ============================================

export interface Budget {
  id: string;
  categoryGroupId: string;
  categoryGroupName: string;
  amount: number;
  currency: Currency;
  month: number; // 1-12
  year: number;
  spent?: number; // Calculated
}

export interface CreateBudgetRequest {
  categoryGroupId: string;
  amount: number;
  currency: Currency;
  month: number;
  year: number;
}

export interface BudgetsResponse {
  budgets: Budget[];
  categoryGroups: { id: string; name: string }[];
}

// ============================================
// GOALS
// ============================================

export interface Goal {
  id: string;
  name: string;
  targetAmount: number;
  currentAmount: number;
  currency: Currency;
  targetDate: string | null;
  status: GoalStatus;
  notes: string | null;
  createdAt: string;
}

export interface CreateGoalRequest {
  name: string;
  targetAmount: number;
  currency: Currency;
  targetDate?: string;
  notes?: string;
}

export interface UpdateGoalRequest {
  name?: string;
  targetAmount?: number;
  currentAmount?: number;
  targetDate?: string | null;
  status?: GoalStatus;
  notes?: string | null;
}

export interface GoalsResponse {
  goals: Goal[];
}

// ============================================
// LEDGER (Unified View)
// ============================================

export interface LedgerEntry {
  id: string;
  type: LedgerEntryType;
  description: string;
  amount: number;
  currency: Currency;
  date: string;
  categoryName: string | null;
  accountName: string | null;
  // Original record references
  expenseId: string | null;
  incomeId: string | null;
  investmentId: string | null;
  transferId: string | null;
}

export interface LedgerResponse {
  entries: LedgerEntry[];
  pagination: {
    page: number;
    pageSize: number;
    total: number;
    hasMore: boolean;
  };
}

// ============================================
// METADATA
// ============================================

export interface MetadataResponse {
  categories: {
    expense: ExpenseCategory[];
    income: TransactionCategory[];
  };
  categoryGroups: { id: string; name: string }[];
  accounts: UserAccount[];
  currencies: {
    primary: Currency;
    secondary: Currency | null;
    available: Currency[];
  };
}

// ============================================
// INVESTMENTS
// ============================================

export interface Investment {
  id: string;
  description: string;
  amount: number;
  currency: Currency;
  date: string;
  accountId: string | null;
  recurrence: Recurrence;
}

// ============================================
// VENDOR PAYMENTS
// ============================================

export interface VendorPayment {
  id: string;
  vendorName: string;
  description: string | null;
  amount: number;
  currency: Currency;
  dueDate: string;
  status: VendorPaymentStatus;
  invoiceNumber: string | null;
}

// ============================================
// API ERROR
// ============================================

export interface APIError {
  error: string;
  details?: Record<string, string>;
}
