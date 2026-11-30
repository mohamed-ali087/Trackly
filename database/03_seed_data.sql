-- ============================================================================
-- 03_seed_data.sql : Sample Data for Trackly (Users, Merchants, Oreo, Debts)
-- ============================================================================

-- 1. USERS (Fixed UUIDs so testing is clean and repeatable)
INSERT INTO users (user_id, username, email, first_name, second_name, dob, is_working, dependents_count) VALUES
('11111111-1111-1111-1111-111111111111', 'ahmed_eng',  'ahmed@example.com',  'Ahmed',  'Hassan', '2004-05-14', FALSE, 0),
('22222222-2222-2222-2222-222222222222', 'sara_dev',   'sara@example.com',   'Sara',   'Tarek',  '1998-09-20', TRUE,  0),
('33333333-3333-3333-3333-333333333333', 'karim_m',    'karim@example.com',  'Karim',  'Nabil',  '1989-02-10', TRUE,  2);

-- 2. USER PHONES (Multi-valued 1NF test: Ahmed has 2 numbers)
INSERT INTO user_phones (user_id, phone_number, label, is_primary) VALUES
('11111111-1111-1111-1111-111111111111', '01012345678', 'Personal', TRUE),
('11111111-1111-1111-1111-111111111111', '01198765432', 'Backup',   FALSE),
('22222222-2222-2222-2222-222222222222', '01234567890', 'Work',     TRUE);

-- 3. EXTERNAL CONTACTS (Non-app person Ahmed lends money to)
INSERT INTO external_contacts (owner_user_id, full_name, phone_number) VALUES
('11111111-1111-1111-1111-111111111111', 'Omar El-Sayed', '01555551234');

-- 4. GLOBAL CATEGORIES (user_id = NULL)
INSERT INTO categories (user_id, name, category_type) VALUES
(NULL, 'Food & Snacks', 'expense'),
(NULL, 'Bills',         'expense'),
(NULL, 'Entertainment', 'expense'),
(NULL, 'Fitness',       'expense'),
(NULL, 'Healthcare',    'expense'),
(NULL, 'Savings',       'savings'),
(NULL, 'Debt',          'debt');

-- 5. BRANDS (B2B Sponsorship Targets)
INSERT INTO brands (name, industry) VALUES
('Oreo',        'Snacks & Beverages'),
('Pepsi',       'Snacks & Beverages'),
('Gold''s Gym', 'Fitness'),
('VOX Cinemas', 'Entertainment');

-- 6. MERCHANTS
INSERT INTO merchants (name, merchant_type, brand_id, city) VALUES
('Carrefour',       'supermarket', NULL, 'Cairo'),
('Kazyon Market',   'local_store', NULL, 'Zagazig'),
('Gold''s Gym',     'gym',         (SELECT brand_id FROM brands WHERE name = 'Gold''s Gym'), 'Cairo'),
('El Ezaby',        'pharmacy',    NULL, 'Cairo'),
('VOX Mall of Egypt','cinema',     (SELECT brand_id FROM brands WHERE name = 'VOX Cinemas'), 'Giza');

-- 7. PRODUCTS (Linked to Brands)
INSERT INTO products (name, brand_id, default_category_id) VALUES
('Oreo Original 6-Pack',  (SELECT brand_id FROM brands WHERE name = 'Oreo'),  (SELECT category_id FROM categories WHERE name = 'Food & Snacks')),
('Oreo Golden 6-Pack',    (SELECT brand_id FROM brands WHERE name = 'Oreo'),  (SELECT category_id FROM categories WHERE name = 'Food & Snacks')),
('Pepsi Can 330ml',       (SELECT brand_id FROM brands WHERE name = 'Pepsi'), (SELECT category_id FROM categories WHERE name = 'Food & Snacks'));

-- 8. TRANSACTIONS & OPTIONAL ITEMIZED RECEIPTS
-- Tx 1: Ahmed buys Oreos & Pepsi at Kazyon (Friday)
WITH tx1 AS (
    INSERT INTO transactions (user_id, category_id, tx_type, merchant_id, amount, occurred_at, note)
    VALUES (
        '11111111-1111-1111-1111-111111111111',
        (SELECT category_id FROM categories WHERE name = 'Food & Snacks'),
        'expense',
        (SELECT merchant_id FROM merchants WHERE name = 'Kazyon Market'),
        65.00,
        '2026-11-20 19:30:00+02',
        'Quick snack run'
    )
    RETURNING transaction_id
)
INSERT INTO transaction_items (transaction_id, product_id, quantity, unit_price)
SELECT tx1.transaction_id, p.product_id, v.qty, v.price
FROM tx1
JOIN (VALUES
    ('Oreo Original 6-Pack', 2, 25.00),
    ('Pepsi Can 330ml',      1, 15.00)
) AS v(pname, qty, price) ON TRUE
JOIN products p ON p.name = v.pname;

-- Tx 2: Karim buys Oreos at Carrefour (Saturday)
WITH tx2 AS (
    INSERT INTO transactions (user_id, category_id, tx_type, merchant_id, amount, occurred_at, note)
    VALUES (
        '33333333-3333-3333-3333-333333333333',
        (SELECT category_id FROM categories WHERE name = 'Food & Snacks'),
        'expense',
        (SELECT merchant_id FROM merchants WHERE name = 'Carrefour'),
        110.00,
        '2026-11-21 14:15:00+02',
        'Weekly family snacks'
    )
    RETURNING transaction_id
)
INSERT INTO transaction_items (transaction_id, product_id, quantity, unit_price)
SELECT tx2.transaction_id, p.product_id, v.qty, v.price
FROM tx2
JOIN (VALUES
    ('Oreo Original 6-Pack', 2, 25.00),
    ('Oreo Golden 6-Pack',   2, 30.00)
) AS v(pname, qty, price) ON TRUE
JOIN products p ON p.name = v.pname;

-- Tx 3: Sara pays pharmacy (NO itemized products - proves items are optional!)
INSERT INTO transactions (user_id, category_id, tx_type, merchant_id, amount, occurred_at, note)
VALUES (
    '22222222-2222-2222-2222-222222222222',
    (SELECT category_id FROM categories WHERE name = 'Healthcare'),
    'expense',
    (SELECT merchant_id FROM merchants WHERE name = 'El Ezaby'),
    240.00,
    '2026-11-22 11:00:00+02',
    'Vitamins'
);

-- Tx 4: Ahmed pays Cinema (Friday)
INSERT INTO transactions (user_id, category_id, tx_type, merchant_id, amount, occurred_at, note)
VALUES (
    '11111111-1111-1111-1111-111111111111',
    (SELECT category_id FROM categories WHERE name = 'Entertainment'),
    'expense',
    (SELECT merchant_id FROM merchants WHERE name = 'VOX Mall of Egypt'),
    220.00,
    '2026-11-20 21:00:00+02',
    'Movie night'
);

-- 9. DEBTS + AUTOMATIC TRIGGER TEST
-- Ahmed lends 500 EGP to external contact Omar El-Sayed
INSERT INTO debts (user_id, counterparty_contact_id, direction, principal_amount, remaining_amount, due_date, note)
VALUES (
    '11111111-1111-1111-1111-111111111111',
    (SELECT contact_id FROM external_contacts WHERE full_name = 'Omar El-Sayed'),
    'owed_to_me',
    500.00,
    500.00,
    '2026-12-05',
    'Split dinner bill'
);

-- Omar pays back 200 EGP -> Trigger automatically updates remaining_amount to 300 and status to 'partially_paid'!
INSERT INTO transactions (user_id, category_id, tx_type, counterparty_contact_id, debt_id, amount, occurred_at, note)
VALUES (
    '11111111-1111-1111-1111-111111111111',
    (SELECT category_id FROM categories WHERE name = 'Debt'),
    'debt_repayment',
    (SELECT contact_id FROM external_contacts WHERE full_name = 'Omar El-Sayed'),
    (SELECT debt_id FROM debts WHERE note = 'Split dinner bill'),
    200.00,
    '2026-11-25 18:00:00+02',
    'First repayment from Omar'
);