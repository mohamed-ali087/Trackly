-- ============================================================================
-- 04_analytics_views.sql : User Dashboard & Spending Analytics Views
-- ============================================================================

-- 1. Monthly Spending by Category (with % share for Pie Charts)
CREATE OR REPLACE VIEW vw_spending_by_category AS
SELECT
    t.user_id,
    DATE_TRUNC('month', t.occurred_at)::DATE AS spending_month,
    c.name                                   AS category_name,
    COUNT(t.transaction_id)                  AS tx_count,
    SUM(t.amount)                            AS total_spent,
    ROUND(
        100.0 * SUM(t.amount) / NULLIF(
            SUM(SUM(t.amount)) OVER (
                PARTITION BY t.user_id, DATE_TRUNC('month', t.occurred_at)
            ),
            0
        ),
        2
    ) AS pct_of_month
FROM transactions t
JOIN categories c ON c.category_id = t.category_id
WHERE t.tx_type = 'expense'
GROUP BY t.user_id, DATE_TRUNC('month', t.occurred_at), c.name;

-- 2. Spending by Day of Week ("When did my money go?" for Bar Charts)
CREATE OR REPLACE VIEW vw_spending_by_weekday AS
SELECT
    t.user_id,
    EXTRACT(DOW FROM t.occurred_at)::INT     AS day_num, -- 0 = Sun ... 6 = Sat
    TO_CHAR(t.occurred_at, 'FMDay')          AS day_name,
    COUNT(t.transaction_id)                  AS tx_count,
    SUM(t.amount)                            AS total_spent,
    ROUND(AVG(t.amount), 2)                  AS avg_tx_amount
FROM transactions t
WHERE t.tx_type = 'expense'
GROUP BY t.user_id, EXTRACT(DOW FROM t.occurred_at), TO_CHAR(t.occurred_at, 'FMDay');

-- 3. Top Merchants ("Where did my money go?")
CREATE OR REPLACE VIEW vw_top_merchants AS
SELECT
    t.user_id,
    m.name                                   AS merchant_name,
    m.merchant_type,
    COUNT(t.transaction_id)                  AS visit_count,
    SUM(t.amount)                            AS total_spent
FROM transactions t
JOIN merchants m ON m.merchant_id = t.merchant_id
WHERE t.tx_type = 'expense'
GROUP BY t.user_id, m.name, m.merchant_type;

-- 4. Active Debts Summary (Resolves App Users & External Contacts cleanly)
CREATE OR REPLACE VIEW vw_active_debts AS
SELECT
    d.debt_id,
    d.user_id,
    d.direction,
    CASE
        WHEN d.counterparty_user_id IS NOT NULL THEN 'app_user'
        ELSE 'external_contact'
    END AS counterparty_type,
    COALESCE(cu.first_name || ' ' || cu.second_name, ec.full_name) AS counterparty_name,
    d.principal_amount,
    d.remaining_amount,
    d.status,
    d.due_date,
    (d.due_date - CURRENT_DATE) AS days_until_due,
    d.note
FROM debts d
LEFT JOIN users cu             ON cu.user_id = d.counterparty_user_id
LEFT JOIN external_contacts ec ON ec.contact_id = d.counterparty_contact_id
WHERE d.status <> 'settled';