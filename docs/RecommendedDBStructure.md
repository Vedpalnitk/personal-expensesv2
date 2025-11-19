-- ============================================
-- CORE USER & SYSTEM TABLES
-- ============================================

CREATE TABLE users (
    user_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    primary_currency_code CHAR(3) DEFAULT 'USD',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_login_at TIMESTAMP,
    is_active BOOLEAN DEFAULT true
);

CREATE TABLE currencies (
    currency_code CHAR(3) PRIMARY KEY, -- ISO 4217 (USD, INR, EUR, etc.)
    currency_name VARCHAR(100) NOT NULL,
    symbol VARCHAR(10) NOT NULL,
    decimal_places SMALLINT DEFAULT 2,
    is_active BOOLEAN DEFAULT true
);

CREATE TABLE exchange_rates (
    rate_id BIGSERIAL PRIMARY KEY,
    from_currency CHAR(3) REFERENCES currencies(currency_code),
    to_currency CHAR(3) REFERENCES currencies(currency_code),
    rate DECIMAL(20, 10) NOT NULL,
    rate_date DATE NOT NULL,
    source VARCHAR(50), -- 'manual', 'api_provider_name', etc.
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(from_currency, to_currency, rate_date)
);

CREATE INDEX idx_exchange_rates_date ON exchange_rates(rate_date DESC);
CREATE INDEX idx_exchange_rates_currencies ON exchange_rates(from_currency, to_currency);

-- ============================================
-- ACCOUNTS & INSTITUTIONS
-- ============================================

CREATE TABLE financial_institutions (
    institution_id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    country_code CHAR(2), -- ISO 3166-1 alpha-2
    logo_url TEXT,
    is_active BOOLEAN DEFAULT true
);

CREATE TABLE accounts (
    account_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE,
    institution_id INTEGER REFERENCES financial_institutions(institution_id),
    account_name VARCHAR(255) NOT NULL,
    account_type VARCHAR(50) NOT NULL, -- 'checking', 'savings', 'credit_card', 'investment', 'loan', 'cash'
    currency_code CHAR(3) REFERENCES currencies(currency_code),
    current_balance DECIMAL(20, 2) DEFAULT 0,
    available_balance DECIMAL(20, 2),
    account_number_last4 VARCHAR(4), -- last 4 digits for reference
    is_active BOOLEAN DEFAULT true,
    include_in_networth BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_synced_at TIMESTAMP
);

CREATE INDEX idx_accounts_user ON accounts(user_id);
CREATE INDEX idx_accounts_currency ON accounts(currency_code);

-- ============================================
-- CATEGORIES & MERCHANTS
-- ============================================

CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE, -- NULL for system categories
    parent_category_id INTEGER REFERENCES categories(category_id),
    name VARCHAR(100) NOT NULL,
    icon VARCHAR(50),
    color VARCHAR(7), -- hex color code
    category_type VARCHAR(20) NOT NULL, -- 'income', 'expense', 'transfer'
    is_system BOOLEAN DEFAULT false, -- system vs user-created
    display_order INTEGER,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_categories_user ON categories(user_id);
CREATE INDEX idx_categories_parent ON categories(parent_category_id);

CREATE TABLE merchants (
    merchant_id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    normalized_name VARCHAR(255), -- for matching similar merchants
    logo_url TEXT,
    website TEXT,
    default_category_id INTEGER REFERENCES categories(category_id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(normalized_name)
);

CREATE INDEX idx_merchants_normalized ON merchants(normalized_name);

-- ============================================
-- TRANSACTIONS (CORE)
-- ============================================

CREATE TABLE transactions (
    transaction_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE,
    account_id UUID REFERENCES accounts(account_id) ON DELETE CASCADE,
    
    -- Transaction details
    transaction_date DATE NOT NULL,
    post_date DATE,
    description VARCHAR(500) NOT NULL,
    original_description VARCHAR(500), -- before cleanup
    
    -- Amount in account currency
    amount DECIMAL(20, 2) NOT NULL, -- positive for income, negative for expense
    currency_code CHAR(3) REFERENCES currencies(currency_code),
    
    -- Amount in user's primary currency (for reporting)
    amount_in_primary_currency DECIMAL(20, 2),
    exchange_rate_used DECIMAL(20, 10),
    
    -- Categorization
    category_id INTEGER REFERENCES categories(category_id),
    merchant_id INTEGER REFERENCES merchants(merchant_id),
    
    -- Additional metadata
    transaction_type VARCHAR(50), -- 'debit', 'credit', 'transfer', 'adjustment'
    status VARCHAR(20) DEFAULT 'posted', -- 'pending', 'posted', 'cleared'
    is_recurring BOOLEAN DEFAULT false,
    recurring_transaction_id UUID, -- link to recurring_transactions
    
    -- Transfer handling
    is_transfer BOOLEAN DEFAULT false,
    transfer_pair_id UUID REFERENCES transactions(transaction_id), -- linked transaction
    
    -- Notes & flags
    notes TEXT,
    is_excluded_from_reports BOOLEAN DEFAULT false,
    is_reviewed BOOLEAN DEFAULT false,
    
    -- Timestamps
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT check_amount_sign CHECK (
        (transaction_type = 'credit' AND amount > 0) OR
        (transaction_type = 'debit' AND amount < 0) OR
        transaction_type = 'transfer'
    )
);

CREATE INDEX idx_transactions_user_date ON transactions(user_id, transaction_date DESC);
CREATE INDEX idx_transactions_account ON transactions(account_id);
CREATE INDEX idx_transactions_category ON transactions(category_id);
CREATE INDEX idx_transactions_merchant ON transactions(merchant_id);
CREATE INDEX idx_transactions_date ON transactions(transaction_date DESC);

-- ============================================
-- TRANSACTION TAGS (for flexible organization)
-- ============================================

CREATE TABLE tags (
    tag_id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE,
    name VARCHAR(50) NOT NULL,
    color VARCHAR(7),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, name)
);

CREATE TABLE transaction_tags (
    transaction_id UUID REFERENCES transactions(transaction_id) ON DELETE CASCADE,
    tag_id INTEGER REFERENCES tags(tag_id) ON DELETE CASCADE,
    PRIMARY KEY (transaction_id, tag_id)
);

-- ============================================
-- RECURRING TRANSACTIONS
-- ============================================

CREATE TABLE recurring_transactions (
    recurring_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE,
    account_id UUID REFERENCES accounts(account_id) ON DELETE CASCADE,
    
    name VARCHAR(255) NOT NULL,
    description VARCHAR(500),
    amount DECIMAL(20, 2) NOT NULL,
    currency_code CHAR(3) REFERENCES currencies(currency_code),
    category_id INTEGER REFERENCES categories(category_id),
    merchant_id INTEGER REFERENCES merchants(merchant_id),
    
    -- Recurrence pattern
    frequency VARCHAR(20) NOT NULL, -- 'daily', 'weekly', 'monthly', 'yearly'
    interval INTEGER DEFAULT 1, -- every X days/weeks/months
    start_date DATE NOT NULL,
    end_date DATE, -- NULL for indefinite
    next_expected_date DATE,
    
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_recurring_user ON recurring_transactions(user_id);
CREATE INDEX idx_recurring_next_date ON recurring_transactions(next_expected_date);

-- ============================================
-- BUDGETS
-- ============================================

CREATE TABLE budgets (
    budget_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE,
    category_id INTEGER REFERENCES categories(category_id),
    
    name VARCHAR(255) NOT NULL,
    amount DECIMAL(20, 2) NOT NULL,
    currency_code CHAR(3) REFERENCES currencies(currency_code),
    
    -- Period
    period_type VARCHAR(20) NOT NULL, -- 'monthly', 'quarterly', 'yearly', 'custom'
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    
    -- Rollover settings
    rollover_enabled BOOLEAN DEFAULT false,
    rollover_amount DECIMAL(20, 2) DEFAULT 0,
    
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_budgets_user ON budgets(user_id);
CREATE INDEX idx_budgets_category ON budgets(category_id);
CREATE INDEX idx_budgets_period ON budgets(start_date, end_date);

-- ============================================
-- FINANCIAL GOALS
-- ============================================

CREATE TABLE goals (
    goal_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE,
    
    name VARCHAR(255) NOT NULL,
    description TEXT,
    goal_type VARCHAR(50), -- 'savings', 'debt_payoff', 'investment', 'net_worth'
    
    target_amount DECIMAL(20, 2) NOT NULL,
    current_amount DECIMAL(20, 2) DEFAULT 0,
    currency_code CHAR(3) REFERENCES currencies(currency_code),
    
    target_date DATE,
    linked_account_id UUID REFERENCES accounts(account_id),
    
    is_completed BOOLEAN DEFAULT false,
    completed_at TIMESTAMP,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_goals_user ON goals(user_id);

-- ============================================
-- CONVERSION HISTORY (for audit)
-- ============================================

CREATE TABLE currency_conversions (
    conversion_id BIGSERIAL PRIMARY KEY,
    transaction_id UUID REFERENCES transactions(transaction_id),
    from_amount DECIMAL(20, 2) NOT NULL,
    from_currency CHAR(3) REFERENCES currencies(currency_code),
    to_amount DECIMAL(20, 2) NOT NULL,
    to_currency CHAR(3) REFERENCES currencies(currency_code),
    rate_used DECIMAL(20, 10) NOT NULL,
    conversion_date DATE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- USEFUL VIEWS
-- ============================================

-- View for networth calculation across currencies
CREATE VIEW v_networth_by_currency AS
SELECT 
    user_id,
    currency_code,
    SUM(current_balance) as total_balance
FROM accounts
WHERE is_active = true 
  AND include_in_networth = true
GROUP BY user_id, currency_code;

-- View for monthly spending by category
CREATE VIEW v_monthly_spending AS
SELECT 
    user_id,
    DATE_TRUNC('month', transaction_date) as month,
    category_id,
    currency_code,
    SUM(ABS(amount)) as total_spent,
    COUNT(*) as transaction_count
FROM transactions
WHERE amount < 0 
  AND is_excluded_from_reports = false
GROUP BY user_id, DATE_TRUNC('month', transaction_date), category_id, currency_code;

-- ============================================
-- HELPER FUNCTIONS
-- ============================================

-- Function to update account balance
CREATE OR REPLACE FUNCTION update_account_balance()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE accounts 
        SET current_balance = current_balance + NEW.amount,
            updated_at = CURRENT_TIMESTAMP
        WHERE account_id = NEW.account_id;
    ELSIF TG_OP = 'UPDATE' THEN
        UPDATE accounts 
        SET current_balance = current_balance - OLD.amount + NEW.amount,
            updated_at = CURRENT_TIMESTAMP
        WHERE account_id = NEW.account_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE accounts 
        SET current_balance = current_balance - OLD.amount,
            updated_at = CURRENT_TIMESTAMP
        WHERE account_id = OLD.account_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_update_account_balance
AFTER INSERT OR UPDATE OR DELETE ON transactions
FOR EACH ROW
EXECUTE FUNCTION update_account_balance();

-- ============================================
-- SEED DATA FOR CURRENCIES
-- ============================================

INSERT INTO currencies (currency_code, currency_name, symbol, decimal_places) VALUES
('USD', 'US Dollar', '$', 2),
('INR', 'Indian Rupee', '₹', 2),
('EUR', 'Euro', '€', 2),
('GBP', 'British Pound', '£', 2),
('JPY', 'Japanese Yen', '¥', 0),
('CAD', 'Canadian Dollar', 'C$', 2),
('AUD', 'Australian Dollar', 'A$', 2);