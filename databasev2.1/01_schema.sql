-- ============================================================================
-- 01_schema.sql : Trackly Production Schema (PostgreSQL 17.12 / Supabase)
-- @author: Mohannad El-Shahiedy
-- version: 2.1 
-- ============================================================================

-- 1. USERS (1-to-1 with Supabase auth.users; NO password column here to make sure it's protected by the Supabase )
CREATE TABLE public.users (
    user_id           UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    username          VARCHAR(50)    NOT NULL UNIQUE,
    email             VARCHAR(255)   NOT NULL UNIQUE,
    first_name        VARCHAR(50)    NOT NULL,
    second_name       VARCHAR(50)    NOT NULL,
    dob               DATE           NOT NULL CHECK (dob < CURRENT_DATE),
    is_working        BOOLEAN        NOT NULL DEFAULT FALSE,
    dependents_count  SMALLINT       NOT NULL DEFAULT 0 CHECK (dependents_count >= 0),
    currency_code     CHAR(3)        NOT NULL DEFAULT 'EGP',
    available_balance NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (available_balance >= 0),
    savings_balance   NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (savings_balance >= 0),
    created_at        TIMESTAMPTZ    NOT NULL DEFAULT NOW()
);

-- 2. USER PHONES (1NF resolution for Primary / Secondary phones shown in Profile)
CREATE TABLE public.user_phones (
    phone_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id      UUID        NOT NULL REFERENCES public.users(user_id) ON DELETE CASCADE,
    phone_number VARCHAR(20) NOT NULL,
    label        VARCHAR(20) NOT NULL DEFAULT 'Primary',
    is_primary   BOOLEAN     NOT NULL DEFAULT FALSE,
    UNIQUE (user_id, phone_number)
);

-- 3. EXTERNAL CONTACTS (Non-Trackly people for P2P transactions & debts)
CREATE TABLE public.external_contacts (
    contact_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    owner_user_id UUID         NOT NULL REFERENCES public.users(user_id) ON DELETE CASCADE,
    full_name     VARCHAR(100) NOT NULL,
    phone_number  VARCHAR(20),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    UNIQUE (owner_user_id, full_name)
);

-- 4. CATEGORIES (NULL user_id = global defaults incl. Bills; non-NULL = custom)
CREATE TABLE public.categories (
    category_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id       UUID REFERENCES public.users(user_id) ON DELETE CASCADE,
    name          VARCHAR(50) NOT NULL,
    category_type VARCHAR(20) NOT NULL
                  CHECK (category_type IN ('expense', 'income', 'savings', 'debt')),
    icon_name     VARCHAR(40),
    UNIQUE NULLS NOT DISTINCT (user_id, name)
);

-- 5. BRANDS (B2B insights engine, e.g., Oreo, Starbucks, Gold's Gym)
CREATE TABLE public.brands (
    brand_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       VARCHAR(100) NOT NULL UNIQUE,
    industry   VARCHAR(50),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. MERCHANTS (Shops, cafes, supermarkets, gyms, pharmacies, etc.)
CREATE TABLE public.merchants (
    merchant_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name          VARCHAR(120) NOT NULL,
    merchant_type VARCHAR(30)  NOT NULL CHECK (merchant_type IN (
        'supermarket', 'local_store', 'cafe', 'restaurant',
        'gym', 'hospital', 'pharmacy', 'cinema', 'online_store', 'other'
    )),
    brand_id      BIGINT REFERENCES public.brands(brand_id) ON DELETE SET NULL,
    city          VARCHAR(80),
    UNIQUE (name, merchant_type)
);

-- 7. PRODUCTS (Optional items linked to brands for B2B analytics)
CREATE TABLE public.products (
    product_id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name                VARCHAR(150) NOT NULL,
    brand_id            BIGINT REFERENCES public.brands(brand_id) ON DELETE SET NULL,
    default_category_id BIGINT REFERENCES public.categories(category_id) ON DELETE SET NULL,
    UNIQUE NULLS NOT DISTINCT (name, brand_id)
);

-- 8. DEBTS (Debts ONLY: Trackly user, External person, OR Bank/Merchant)
CREATE TABLE public.debts (
    debt_id                 BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id                 UUID           NOT NULL REFERENCES public.users(user_id) ON DELETE CASCADE,
    counterparty_type       VARCHAR(20)    NOT NULL
                            CHECK (counterparty_type IN ('trackly_user', 'external_person', 'entity')),
    counterparty_user_id    UUID           REFERENCES public.users(user_id) ON DELETE SET NULL,
    counterparty_contact_id BIGINT         REFERENCES public.external_contacts(contact_id) ON DELETE SET NULL,
    counterparty_entity_name VARCHAR(120), -- Used when counterparty_type = 'entity' (Bank or Merchant name only)
    direction               VARCHAR(15)    NOT NULL CHECK (direction IN ('lending', 'borrowing')),
    principal_amount        NUMERIC(12, 2) NOT NULL CHECK (principal_amount > 0),
    remaining_amount        NUMERIC(12, 2) NOT NULL CHECK (remaining_amount >= 0),
    status                  VARCHAR(20)    NOT NULL DEFAULT 'open'
                            CHECK (status IN ('open', 'partially_paid', 'settled')),
    debt_date               DATE           NOT NULL DEFAULT CURRENT_DATE,
    due_date                DATE,
    note                    TEXT,
    created_at              TIMESTAMPTZ    NOT NULL DEFAULT NOW(),

    -- Enforce exact counterparty match based on counterparty_type
    CONSTRAINT chk_debt_counterparty_match CHECK (
        (counterparty_type = 'trackly_user'    AND counterparty_user_id IS NOT NULL AND counterparty_contact_id IS NULL AND counterparty_entity_name IS NULL) OR
        (counterparty_type = 'external_person' AND counterparty_user_id IS NULL     AND counterparty_contact_id IS NOT NULL AND counterparty_entity_name IS NULL) OR
        (counterparty_type = 'entity'          AND counterparty_user_id IS NULL     AND counterparty_contact_id IS NULL AND counterparty_entity_name IS NOT NULL)
    ),
    CONSTRAINT chk_debt_not_self CHECK (counterparty_user_id IS DISTINCT FROM user_id),
    CONSTRAINT chk_debt_remaining CHECK (remaining_amount <= principal_amount),
    CONSTRAINT chk_debt_dates CHECK (due_date IS NULL OR due_date >= debt_date)
);

-- 9. TRANSACTIONS (Master financial ledger powering Home, History, Savings & Analytics)
CREATE TABLE public.transactions (
    transaction_id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id                 UUID           NOT NULL REFERENCES public.users(user_id) ON DELETE CASCADE,
    category_id             BIGINT         NOT NULL REFERENCES public.categories(category_id) ON DELETE RESTRICT,
    tx_type                 VARCHAR(20)    NOT NULL CHECK (tx_type IN (
        'expense', 'income',
        'savings_deposit', 'savings_withdraw',
        'debt_given', 'debt_received', 'debt_repayment'
    )),
    merchant_id             BIGINT         REFERENCES public.merchants(merchant_id) ON DELETE SET NULL,
    counterparty_user_id    UUID           REFERENCES public.users(user_id) ON DELETE SET NULL,
    counterparty_contact_id BIGINT         REFERENCES public.external_contacts(contact_id) ON DELETE SET NULL,
    debt_id                 BIGINT         REFERENCES public.debts(debt_id) ON DELETE SET NULL,
    savings_vault           VARCHAR(60),   -- e.g., 'Emergency Fund', 'Annual Vacation Goal'
    amount                  NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    occurred_at             TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    note                    TEXT,

    CONSTRAINT chk_tx_single_target CHECK (
        (CASE WHEN merchant_id IS NOT NULL THEN 1 ELSE 0 END +
         CASE WHEN counterparty_user_id IS NOT NULL THEN 1 ELSE 0 END +
         CASE WHEN counterparty_contact_id IS NOT NULL THEN 1 ELSE 0 END) <= 1
    ),
    CONSTRAINT chk_tx_not_self CHECK (counterparty_user_id IS DISTINCT FROM user_id)
);

-- 10. TRANSACTION ITEMS (Optional itemized breakdown - obeys Add Transaction UI)
CREATE TABLE public.transaction_items (
    transaction_id BIGINT         NOT NULL REFERENCES public.transactions(transaction_id) ON DELETE CASCADE,
    product_id     BIGINT         NOT NULL REFERENCES public.products(product_id) ON DELETE RESTRICT,
    quantity       NUMERIC(10, 2) NOT NULL DEFAULT 1 CHECK (quantity > 0),
    unit_price     NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (transaction_id, product_id)
);

-- 11. PUBLIC HOLIDAYS (Powers Analytics "Normal / Weekends / Holidays" chart)
CREATE TABLE public.public_holidays (
    holiday_date DATE PRIMARY KEY,
    name         VARCHAR(100) NOT NULL
);

-- ============================================================================
-- INDEXES
-- ============================================================================
CREATE INDEX idx_tx_user_date    ON public.transactions (user_id, occurred_at DESC);
CREATE INDEX idx_tx_category     ON public.transactions (category_id);
CREATE INDEX idx_tx_type_user    ON public.transactions (user_id, tx_type, occurred_at DESC);
CREATE INDEX idx_tx_merchant     ON public.transactions (merchant_id) WHERE merchant_id IS NOT NULL;
CREATE INDEX idx_items_product   ON public.transaction_items (product_id);
CREATE INDEX idx_products_brand  ON public.products (brand_id);
CREATE INDEX idx_debts_user_due  ON public.debts (user_id, due_date) WHERE status <> 'settled';