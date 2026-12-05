-- ============================================================================
-- 03_views_and_analytics.sql : Views & Period-Filtered Analytics Dashboard RPC
-- @author: Mohannad El-Shahiedy
-- version: 2.1
-- ============================================================================

-- 1. USER PROFILE WITH LIVE [age]
CREATE OR REPLACE VIEW public.vw_user_profiles AS
SELECT
    user_id, username, first_name, second_name, dob,
    EXTRACT(YEAR FROM AGE(CURRENT_DATE, dob))::INT AS age,
    is_working, dependents_count, email, currency_code,
    available_balance, savings_balance
FROM public.users;

-- 2. TRANSACTION HISTORY (Fixed! Includes income/outcome, signed_amount & display title)
CREATE OR REPLACE VIEW public.vw_user_transaction_history AS
SELECT
    t.transaction_id,
    t.user_id,
    t.tx_type,
    CASE
        WHEN t.tx_type IN ('income', 'savings_withdraw', 'debt_received')
          OR (t.tx_type = 'debt_repayment' AND d.direction = 'lending')
        THEN 'income'
        ELSE 'outcome'
    END AS flow_direction,
    CASE
        WHEN t.tx_type IN ('income', 'savings_withdraw', 'debt_received')
          OR (t.tx_type = 'debt_repayment' AND d.direction = 'lending')
        THEN t.amount
        ELSE -t.amount
    END AS signed_amount,
    t.amount,
    t.occurred_at,
    t.occurred_at::DATE AS tx_date,
    c.name              AS category_name,
    c.icon_name         AS category_icon,
    COALESCE(
        m.name,
        u2.first_name || ' ' || u2.second_name,
        ec.full_name,
        d.counterparty_entity_name,
        t.savings_vault,
        t.note,
        c.name
    ) AS display_title,
    t.note
FROM public.transactions t
JOIN public.categories c              ON c.category_id = t.category_id
LEFT JOIN public.merchants m          ON m.merchant_id = t.merchant_id
LEFT JOIN public.users u2             ON u2.user_id = t.counterparty_user_id
LEFT JOIN public.external_contacts ec ON ec.contact_id = t.counterparty_contact_id
LEFT JOIN public.debts d              ON d.debt_id = t.debt_id;

-- 3. SAVINGS ACTIVITY VIEW (Powers Savings & Stash screen)
CREATE OR REPLACE VIEW public.vw_savings_activity AS
SELECT
    t.transaction_id,
    t.user_id,
    COALESCE(t.savings_vault, 'General Stash') AS vault_name,
    t.tx_type,
    CASE WHEN t.tx_type = 'savings_deposit' THEN t.amount ELSE -t.amount END AS signed_amount,
    t.occurred_at,
    t.note
FROM public.transactions t
WHERE t.tx_type IN ('savings_deposit', 'savings_withdraw');

-- 4. ACTIVE DEBTS VIEW (Resolves Trackly User / External Person / Bank-Merchant)
CREATE OR REPLACE VIEW public.vw_active_debts AS
SELECT
    d.debt_id,
    d.user_id,
    d.direction,
    d.counterparty_type::TEXT AS counterparty_type,
    COALESCE(
        cu.first_name || ' ' || cu.second_name,
        ec.full_name,
        d.counterparty_entity_name
    ) AS counterparty_name,
    d.principal_amount,
    d.remaining_amount,
    d.status,
    d.due_date,
    (d.due_date - CURRENT_DATE) AS days_until_due,
    d.note,
    cu.username AS counterparty_username,
    COALESCE(
        (SELECT up.phone_number FROM public.user_phones up WHERE up.user_id = cu.user_id ORDER BY up.is_primary DESC LIMIT 1),
        ec.phone_number
    ) AS counterparty_phone,
    d.debt_date,
    d.counterparty_user_id,
    d.counterparty_contact_id,
    d.created_at
FROM public.debts d
LEFT JOIN public.users cu             ON cu.user_id = d.counterparty_user_id
LEFT JOIN public.external_contacts ec ON ec.contact_id = d.counterparty_contact_id;

-- 5. HOME SCREEN SUMMARY VIEW
CREATE OR REPLACE VIEW public.vw_home_summary AS
SELECT
    u.user_id,
    u.first_name,
    u.second_name,
    u.available_balance,
    u.savings_balance,
    u.currency_code,
    COALESCE((
        SELECT SUM(t.amount)
        FROM public.transactions t
        WHERE t.user_id = u.user_id
          AND t.tx_type = 'expense'
          AND t.occurred_at >= DATE_TRUNC('week', NOW())
    ), 0.00) AS this_week_spent,
    (
        SELECT jsonb_build_object(
            'counterparty_name', ad.counterparty_name,
            'remaining_amount', ad.remaining_amount,
            'days_until_due', ad.days_until_due,
            'due_date', ad.due_date
        )
        FROM public.vw_active_debts ad
        WHERE ad.user_id = u.user_id
          AND ad.status <> 'settled'
          AND ad.due_date IS NOT NULL
        ORDER BY ad.due_date ASC
        LIMIT 1
    ) AS due_soon
FROM public.users u;

-- 6. ANALYTICS DASHBOARD RPC (Supports top filter: 'weekly', 'monthly', 'all_time')
CREATE OR REPLACE FUNCTION public.fn_get_analytics_dashboard(p_period TEXT DEFAULT 'weekly')
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    v_start_date TIMESTAMPTZ;
    v_weeks      NUMERIC;
    v_expenses   NUMERIC(12,2);
    v_tx_count   INT;
    v_income     NUMERIC(12,2);
    v_pending    NUMERIC(12,2);
    v_due_week   INT;
    v_pending_count INT;
    v_categories JSONB;
    v_dist       JSONB;
BEGIN
    IF p_period IS NULL OR p_period NOT IN ('weekly', 'monthly', 'all_time') THEN
        RAISE EXCEPTION 'Unsupported analytics period: %', p_period;
    END IF;

    IF p_period = 'weekly' THEN
        v_start_date := DATE_TRUNC('week', NOW());
        v_weeks := 1;
    ELSIF p_period = 'monthly' THEN
        v_start_date := DATE_TRUNC('month', NOW());
        v_weeks := GREATEST(EXTRACT(DAY FROM NOW()) / 7.0, 1);
    ELSE -- 'all_time'
        v_start_date := TIMESTAMPTZ '1970-01-01 00:00:00+00';
        SELECT GREATEST(EXTRACT(EPOCH FROM (NOW() - MIN(occurred_at))) / 604800.0, 1)
          INTO v_weeks
          FROM public.transactions
         WHERE user_id = auth.uid();
        v_weeks := COALESCE(v_weeks, 1);
    END IF;

    -- Core KPIs
    SELECT COALESCE(SUM(amount), 0), COUNT(*)
      INTO v_expenses, v_tx_count
      FROM public.transactions
     WHERE user_id = auth.uid() AND tx_type = 'expense' AND occurred_at >= v_start_date;

    SELECT COALESCE(SUM(amount), 0)
      INTO v_income
      FROM public.transactions
     WHERE user_id = auth.uid() AND tx_type = 'income' AND occurred_at >= v_start_date;

    -- Pending Clearance (Unpaid Debts)
    SELECT COALESCE(SUM(remaining_amount), 0),
           COUNT(*),
           COUNT(*) FILTER (WHERE due_date BETWEEN CURRENT_DATE AND CURRENT_DATE + 7)
      INTO v_pending, v_pending_count, v_due_week
      FROM public.debts
     WHERE user_id = auth.uid() AND status <> 'settled' AND direction = 'borrowing';

    -- Top Categories (Donut Chart)
    SELECT COALESCE(jsonb_agg(row_to_json(cat_rows)), '[]'::JSONB)
      INTO v_categories
      FROM (
          SELECT
              c.name AS category_name,
              SUM(t.amount) AS total_spent,
              ROUND(100.0 * SUM(t.amount) / NULLIF(v_expenses, 0), 1) AS percentage
          FROM public.transactions t
          JOIN public.categories c ON c.category_id = t.category_id
          WHERE t.user_id = auth.uid()
            AND t.tx_type = 'expense'
            AND t.occurred_at >= v_start_date
          GROUP BY c.name
          ORDER BY total_spent DESC
      ) cat_rows;

    -- Expense Distribution: Normal vs Weekends (Egypt: Fri=5, Sat=6) vs Holidays
    SELECT COALESCE(jsonb_agg(row_to_json(dist_rows)), '[]'::JSONB)
      INTO v_dist
      FROM (
          SELECT
              day_bucket,
              SUM(amount) AS total_spent,
              ROUND(100.0 * SUM(amount) / NULLIF(v_expenses, 0), 1) AS percentage
          FROM (
              SELECT
                  t.amount,
                  CASE
                      WHEN EXISTS (SELECT 1 FROM public.public_holidays h WHERE h.holiday_date = t.occurred_at::DATE)
                          THEN 'Holidays'
                      WHEN EXTRACT(DOW FROM t.occurred_at) IN (5, 6)
                          THEN 'Weekends'
                      ELSE 'Normal'
                  END AS day_bucket
              FROM public.transactions t
              WHERE t.user_id = auth.uid()
                AND t.tx_type = 'expense'
                AND t.occurred_at >= v_start_date
          ) classified
          GROUP BY day_bucket
      ) dist_rows;

    RETURN jsonb_build_object(
        'period', p_period,
        'avg_weekly_expense', ROUND(v_expenses / v_weeks, 2),
        'total_expenses', v_expenses,
        'expense_tx_count', v_tx_count,
        'total_income', v_income,
        'net_period_savings', (v_income - v_expenses),
        'pending_clearance', v_pending,
        'pending_count', v_pending_count,
        'payments_due_this_week', v_due_week,
        'categories', v_categories,
        'expense_distribution', v_dist
    );
END;
$$;

-- 7. ANONYMIZED B2B BRAND INSIGHTS VIEW (Admin / SQL Editor only)
CREATE OR REPLACE VIEW public.vw_b2b_brand_insights AS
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
    COUNT(DISTINCT t.transaction_id) AS total_purchases,
    SUM(ti.quantity)                 AS total_units_sold,
    SUM(ti.quantity * ti.unit_price) AS total_revenue
FROM public.transaction_items ti
JOIN public.transactions t ON t.transaction_id = ti.transaction_id
JOIN public.users u        ON u.user_id = t.user_id
JOIN public.products p     ON p.product_id = ti.product_id
JOIN public.brands b       ON b.brand_id = p.brand_id
LEFT JOIN public.merchants m ON m.merchant_id = t.merchant_id
GROUP BY b.name, p.name, m.merchant_type, u.is_working, age_group;