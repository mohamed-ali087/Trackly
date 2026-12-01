-- ============================================================================
-- E-WALLET & B2B SPENDING ANALYTICS SCHEMA (PostgreSQL 17.12 / Supabase Ready)
-- ============================================================================

-- 1. USERS (Profiles)
-- Note: In Supabase, remove `email` if you rely solely on `auth.users`, and add:
--       REFERENCES auth.users(id) ON DELETE CASCADE to user_id.
CREATE TABLE users (
    user_id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    username         VARCHAR(50)  NOT NULL UNIQUE,
    email            VARCHAR(255) NOT NULL UNIQUE,
    first_name       VARCHAR(50)  NOT NULL,
    second_name      VARCHAR(50)  NOT NULL,
    dob              DATE         NOT NULL CHECK (dob < CURRENT_DATE),
    is_working       BOOLEAN      NOT NULL DEFAULT FALSE,
    dependents_count SMALLINT     NOT NULL DEFAULT 0 CHECK (dependents_count >= 0),
    currency_code    CHAR(3)      NOT NULL DEFAULT 'EGP',
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- 2. USER PHONES (1NF resolution for multi-valued phone numbers)
CREATE TABLE user_phones (
    phone_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id      UUID        NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    phone_number VARCHAR(20) NOT NULL,
    label        VARCHAR(20) NOT NULL DEFAULT 'Personal',
    is_primary   BOOLEAN     NOT NULL DEFAULT FALSE,
    UNIQUE (user_id, phone_number)
);

-- 3. EXTERNAL CONTACTS (Non-app people for debts & P2P tracking)
CREATE TABLE external_contacts (
    contact_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    owner_user_id UUID         NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    full_name     VARCHAR(100) NOT NULL,
    phone_number  VARCHAR(20),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    UNIQUE (owner_user_id, full_name)
);

-- 4. CATEGORIES (System defaults + optional custom user categories)
CREATE TABLE categories (
    category_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id       UUID REFERENCES users(user_id) ON DELETE CASCADE, -- NULL = global default , if 
    name          VARCHAR(50) NOT NULL,
    category_type VARCHAR(20) NOT NULL
                  CHECK (category_type IN ('expense', 'income', 'savings', 'debt')),
    UNIQUE (user_id, name)
);

-- 5. BRANDS (For B2B product & chain analytics, e.g., Oreo, Gold's Gym)
CREATE TABLE brands (
    brand_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       VARCHAR(100) NOT NULL UNIQUE,
    industry   VARCHAR(50), -- e.g., 'Snacks & Beverages', 'Fitness', 'Healthcare'
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. MERCHANTS (Places where money is spent)
CREATE TABLE merchants (
    merchant_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name          VARCHAR(120) NOT NULL,
    merchant_type VARCHAR(30)  NOT NULL CHECK (merchant_type IN (
        'supermarket', 'local_store', 'cafe', 'restaurant',
        'gym', 'hospital', 'pharmacy', 'cinema', 'online_store', 'other'
    )),
    brand_id      BIGINT REFERENCES brands(brand_id) ON DELETE SET NULL,
    city          VARCHAR(80),
    UNIQUE (name, merchant_type)
);

-- 7. PRODUCTS (Specific items linked to brands)
CREATE TABLE products (
    product_id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name                VARCHAR(150) NOT NULL,
    brand_id            BIGINT REFERENCES brands(brand_id) ON DELETE SET NULL,
    default_category_id BIGINT REFERENCES categories(category_id) ON DELETE SET NULL,
    UNIQUE (name, brand_id)
);

-- 8. DEBTS (Tracks IOUs between app users OR external contacts)
CREATE TABLE debts (
    debt_id                 BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id                 UUID           NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    counterparty_user_id    UUID           REFERENCES users(user_id) ON DELETE SET NULL,
    counterparty_contact_id BIGINT         REFERENCES external_contacts(contact_id) ON DELETE SET NULL,
    direction               VARCHAR(15)    NOT NULL CHECK (direction IN ('i_owe', 'owed_to_me')),
    principal_amount        NUMERIC(12, 2) NOT NULL CHECK (principal_amount > 0),
    remaining_amount        NUMERIC(12, 2) NOT NULL CHECK (remaining_amount >= 0),
    status                  VARCHAR(20)    NOT NULL DEFAULT 'open'
                            CHECK (status IN ('open', 'partially_paid', 'settled')),
    due_date                DATE,
    note                    TEXT,
    created_at              TIMESTAMPTZ    NOT NULL DEFAULT NOW(),

    -- Must link to EITHER an app user OR an external contact (not both)
    CONSTRAINT chk_debt_single_counterparty CHECK (
        (counterparty_user_id IS NOT NULL AND counterparty_contact_id IS NULL) OR
        (counterparty_user_id IS NULL     AND counterparty_contact_id IS NOT NULL)
    ),
    -- Prevent lending/borrowing to yourself
    CONSTRAINT chk_debt_not_self CHECK (counterparty_user_id <> user_id),
    -- Remaining amount can never exceed original debt
    CONSTRAINT chk_debt_remaining CHECK (remaining_amount <= principal_amount)
);

-- 9. TRANSACTIONS (Master financial ledger)
CREATE TABLE transactions (
    transaction_id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id                 UUID           NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    category_id             BIGINT         NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
    tx_type                 VARCHAR(20)    NOT NULL CHECK (tx_type IN (
        'expense', 'income', 'savings', 'debt_given', 'debt_received', 'debt_repayment'
    )),
    merchant_id             BIGINT         REFERENCES merchants(merchant_id) ON DELETE SET NULL,
    counterparty_user_id    UUID           REFERENCES users(user_id) ON DELETE SET NULL,
    counterparty_contact_id BIGINT         REFERENCES external_contacts(contact_id) ON DELETE SET NULL,
    debt_id                 BIGINT         REFERENCES debts(debt_id) ON DELETE SET NULL,
    amount                  NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    occurred_at             TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    note                    TEXT,

    -- Exclusive Target: At most ONE recipient type (Merchant OR App User OR External Contact)
    CONSTRAINT chk_tx_single_target CHECK (
        (CASE WHEN merchant_id IS NOT NULL THEN 1 ELSE 0 END +
         CASE WHEN counterparty_user_id IS NOT NULL THEN 1 ELSE 0 END +
         CASE WHEN counterparty_contact_id IS NOT NULL THEN 1 ELSE 0 END) <= 1
    ),
    CONSTRAINT chk_tx_not_self CHECK (counterparty_user_id <> user_id)
);

-- 10. TRANSACTION ITEMS (Optional itemized receipt breakdown - resolves M:N) 3ashan el user y3rf el products elly esshtraha and also supports B2B analytics for brands & merchants
CREATE TABLE transaction_items (
    transaction_id BIGINT         NOT NULL REFERENCES transactions(transaction_id) ON DELETE CASCADE,
    product_id     BIGINT         NOT NULL REFERENCES products(product_id) ON DELETE RESTRICT,
    quantity       NUMERIC(10, 2) NOT NULL DEFAULT 1 CHECK (quantity > 0),
    unit_price     NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (transaction_id, product_id)
);

-- ============================================================================
-- INDEXES (Speed up user dashboards and B2B analytics)
-- ============================================================================
CREATE INDEX idx_tx_user_date    ON transactions (user_id, occurred_at DESC);
CREATE INDEX idx_tx_category     ON transactions (category_id);
CREATE INDEX idx_tx_merchant     ON transactions (merchant_id) WHERE merchant_id IS NOT NULL;
CREATE INDEX idx_items_product   ON transaction_items (product_id);
CREATE INDEX idx_products_brand  ON products (brand_id);
CREATE INDEX idx_debts_user_due  ON debts (user_id, due_date) WHERE status <> 'settled';

-- ============================================================================
-- ANALYTICS VIEWS (How your normalized schema pays off)
-- ============================================================================

-- View A: User Profile with dynamically calculated [age]
CREATE VIEW vw_user_profiles AS
SELECT
    user_id,
    username,
    first_name,
    second_name,
    dob,
    EXTRACT(YEAR FROM AGE(CURRENT_DATE, dob))::INT AS age,
    is_working,
    dependents_count
FROM users;

-- View B: Anonymized B2B Brand Insights (e.g., Oreo sponsorship report)
CREATE VIEW vw_b2b_brand_insights AS
SELECT
    b.name AS brand_name,
    p.name AS product_name,
    m.merchant_type,
    u.is_working,
    CASE
        WHEN EXTRACT(YEAR FROM AGE(CURRENT_DATE, u.dob)) < 25 THEN '18-24'
        WHEN EXTRACT(YEAR FROM AGE(CURRENT_DATE, u.dob)) < 35 THEN '25-34'
        ELSE '35+'
    END AS age_group,
    COUNT(DISTINCT t.transaction_id)     AS total_purchases,
    SUM(ti.quantity)                     AS total_units_sold,
    SUM(ti.quantity * ti.unit_price)     AS total_revenue
FROM transaction_items ti
JOIN transactions t ON t.transaction_id = ti.transaction_id
JOIN users u        ON u.user_id = t.user_id
JOIN products p     ON p.product_id = ti.product_id
JOIN brands b       ON b.brand_id = p.brand_id
LEFT JOIN merchants m ON m.merchant_id = t.merchant_id
GROUP BY b.name, p.name, m.merchant_type, u.is_working, age_group;