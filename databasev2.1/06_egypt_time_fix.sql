-- ============================================================================
-- 06_egypt_time_fix.sql : Make every timestamp follow Egypt time
-- RUN ONCE in the Supabase SQL Editor (the data fix in step 2 must not be
-- repeated, or those rows will be shifted twice).
-- ============================================================================

-- 1. Database default timezone = Egypt.
--    Weekly / monthly boundaries, CURRENT_DATE, ::DATE casts and the
--    weekend/holiday buckets in the views and analytics RPC now use Cairo
--    time instead of UTC. Takes effect for new connections.
ALTER DATABASE postgres SET timezone TO 'Africa/Cairo';

-- 2. One-time data fix for rows the old app wrote with the device clock but
--    without a timezone (Postgres read them as UTC, so they are 2-3h off):
--    opening balance, added funds and debt repayments.
UPDATE public.transactions t
   SET occurred_at = (t.occurred_at AT TIME ZONE 'UTC') AT TIME ZONE 'Africa/Cairo'
 WHERE t.tx_type = 'debt_repayment'
    OR (t.tx_type = 'income' AND (
            t.note = 'Initial account balance'
         OR t.category_id IN (
                SELECT c.category_id
                  FROM public.categories c
                 WHERE c.name IN ('Opening Balance', 'Added Funds')
            )
       ));

-- 3. Debt ledger rows were stamped with midnight UTC of the debt date.
--    Use the real creation time of the debt instead.
UPDATE public.transactions t
   SET occurred_at = d.created_at
  FROM public.debts d
 WHERE d.debt_id = t.debt_id
   AND t.tx_type IN ('debt_given', 'debt_received');

-- 4. fn_create_debt: stamp the ledger transaction with NOW() (real time)
--    instead of midnight of the debt date.
CREATE OR REPLACE FUNCTION public.fn_create_debt(
    p_direction         TEXT,
    p_counterparty_type TEXT,
    p_amount            NUMERIC(12,2),
    p_debt_date         DATE DEFAULT CURRENT_DATE,
    p_due_date          DATE DEFAULT NULL,
    p_note              TEXT DEFAULT NULL,
    p_username          TEXT DEFAULT NULL,
    p_external_name     TEXT DEFAULT NULL,
    p_external_phone    TEXT DEFAULT NULL,
    p_entity_name       TEXT DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_cp_user_id    UUID;
    v_cp_contact_id BIGINT;
    v_debt_id       BIGINT;
    v_cat_id        BIGINT;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication is required to create a debt.';
    END IF;
    IF p_direction IS NULL OR p_direction NOT IN ('lending', 'borrowing') THEN
        RAISE EXCEPTION 'Debt direction must be lending or borrowing.';
    END IF;
    IF p_counterparty_type IS NULL
       OR p_counterparty_type NOT IN ('trackly_user', 'external_person', 'entity') THEN
        RAISE EXCEPTION 'Unsupported debt counterparty type.';
    END IF;
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'Debt amount must be greater than zero.';
    END IF;

    IF p_counterparty_type = 'trackly_user' THEN
        SELECT user_id INTO v_cp_user_id FROM public.fn_lookup_trackly_user(p_username);
        IF v_cp_user_id IS NULL THEN
            RAISE EXCEPTION 'Trackly user "%" not found.', p_username;
        END IF;

    ELSIF p_counterparty_type = 'external_person' THEN
        INSERT INTO public.external_contacts (owner_user_id, full_name, phone_number)
        VALUES (auth.uid(), TRIM(p_external_name), NULLIF(TRIM(p_external_phone), ''))
        ON CONFLICT (owner_user_id, full_name)
        DO UPDATE SET phone_number = COALESCE(EXCLUDED.phone_number, external_contacts.phone_number)
        RETURNING contact_id INTO v_cp_contact_id;
    END IF;

    INSERT INTO public.debts (
        user_id, counterparty_type, counterparty_user_id, counterparty_contact_id,
        counterparty_entity_name, direction, principal_amount, remaining_amount,
        debt_date, due_date, note
    ) VALUES (
        auth.uid(), p_counterparty_type, v_cp_user_id, v_cp_contact_id,
        CASE WHEN p_counterparty_type = 'entity' THEN TRIM(p_entity_name) ELSE NULL END,
        p_direction, p_amount, p_amount,
        COALESCE(p_debt_date, CURRENT_DATE), p_due_date, p_note
    )
    RETURNING debt_id INTO v_debt_id;

    SELECT category_id INTO v_cat_id
      FROM public.categories
     WHERE user_id IS NULL AND category_type = 'debt'
     LIMIT 1;

    IF v_cat_id IS NULL THEN
        RAISE EXCEPTION 'The default Debt category is missing. Run 05_seed_data.sql.';
    END IF;

    INSERT INTO public.transactions (
        user_id, category_id, tx_type,
        counterparty_user_id, counterparty_contact_id, debt_id,
        amount, occurred_at, note
    ) VALUES (
        auth.uid(), v_cat_id,
        CASE WHEN p_direction = 'lending' THEN 'debt_given' ELSE 'debt_received' END,
        v_cp_user_id, v_cp_contact_id, v_debt_id,
        p_amount, NOW(),
        COALESCE(p_note, CASE WHEN p_counterparty_type = 'entity' THEN p_entity_name ELSE NULL END)
    );

    RETURN v_debt_id;
END;
$$;