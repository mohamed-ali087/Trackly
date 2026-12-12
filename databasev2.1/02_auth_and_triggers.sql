-- ============================================================================
-- 02_auth_and_triggers.sql : Auth Sync, Balance/Debt Guards & UI RPCs
-- @author: Mohannad El-Shahiedy
-- version: 2.1
-- ============================================================================

-- 1. AUTO-CREATE PROFILE WHEN A USER SIGNS UP VIA SUPABASE AUTH
CREATE OR REPLACE FUNCTION public.fn_handle_new_auth_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_meta JSONB := COALESCE(NEW.raw_user_meta_data, '{}'::JSONB);
BEGIN
    INSERT INTO public.users (
        user_id, username, email, first_name, second_name,
        dob, is_working, dependents_count, available_balance
    ) VALUES (
        NEW.id,
        COALESCE(
            NULLIF(LOWER(TRIM(v_meta->>'username')), ''),
            'user_' || LEFT(NEW.id::TEXT, 8)
        ),
        NEW.email,
        COALESCE(NULLIF(TRIM(v_meta->>'first_name'), ''), 'Trackly'),
        COALESCE(NULLIF(TRIM(v_meta->>'second_name'), ''), 'User'),
        COALESCE(NULLIF(v_meta->>'dob', '')::DATE, DATE '2000-01-01'),
        COALESCE((v_meta->>'is_working')::BOOLEAN, FALSE),
        COALESCE((v_meta->>'dependents_count')::SMALLINT, 0),
        COALESCE((v_meta->>'initial_balance')::NUMERIC, 0.00)
    );

    -- Optional primary phone captured during sign-up
    IF NULLIF(TRIM(v_meta->>'phone_number'), '') IS NOT NULL THEN
        INSERT INTO public.user_phones (user_id, phone_number, label, is_primary)
        VALUES (NEW.id, TRIM(v_meta->>'phone_number'), 'Primary', TRUE);
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.fn_is_username_available(p_username TEXT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT NULLIF(TRIM(p_username), '') IS NOT NULL
       AND NOT EXISTS (
           SELECT 1
           FROM public.users u
           WHERE LOWER(u.username) = LOWER(TRIM(p_username))
       );
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP TRIGGER IF EXISTS trg_on_auth_user_created ON auth.users;
CREATE TRIGGER trg_on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.fn_handle_new_auth_user();


-- 2. MASTER BALANCE, SAVINGS & DEBT REPAYMENT TRIGGER
CREATE OR REPLACE FUNCTION public.fn_process_transaction()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_avail     NUMERIC(12, 2);
    v_savings   NUMERIC(12, 2);
    v_debt_rem  NUMERIC(12, 2);
    v_debt_dir  VARCHAR(15);
BEGIN
    -- Lock the user's wallet row to prevent race conditions
    SELECT available_balance, savings_balance
      INTO v_avail, v_savings
      FROM public.users
     WHERE user_id = NEW.user_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'User profile not found.';
    END IF;

    -- Apply balance & savings rules by transaction type
    IF NEW.tx_type = 'income' OR NEW.tx_type = 'debt_received' THEN
        UPDATE public.users
           SET available_balance = available_balance + NEW.amount
         WHERE user_id = NEW.user_id;

    ELSIF NEW.tx_type = 'expense' OR NEW.tx_type = 'debt_given' THEN
        IF NEW.amount > v_avail THEN
            RAISE EXCEPTION 'Insufficient available balance (% EGP available, % EGP requested).',
                TO_CHAR(v_avail, 'FM99,999,999,990.00'),
                TO_CHAR(NEW.amount, 'FM99,999,999,990.00');
        END IF;
        UPDATE public.users
           SET available_balance = available_balance - NEW.amount
         WHERE user_id = NEW.user_id;

    ELSIF NEW.tx_type = 'savings_deposit' THEN
        IF NEW.amount > v_avail THEN
            RAISE EXCEPTION 'Cannot add more to savings than available balance (% EGP available).',
                TO_CHAR(v_avail, 'FM99,999,999,990.00');
        END IF;
        UPDATE public.users
           SET available_balance = available_balance - NEW.amount,
               savings_balance   = savings_balance + NEW.amount
         WHERE user_id = NEW.user_id;

    ELSIF NEW.tx_type = 'savings_withdraw' THEN
        IF NEW.amount > v_savings THEN
            RAISE EXCEPTION 'Cannot withdraw more than savings balance (% EGP stashed).',
                TO_CHAR(v_savings, 'FM99,999,999,990.00');
        END IF;
        UPDATE public.users
           SET savings_balance   = savings_balance - NEW.amount,
               available_balance = available_balance + NEW.amount
         WHERE user_id = NEW.user_id;

    ELSIF NEW.tx_type = 'debt_repayment' THEN
        IF NEW.debt_id IS NULL THEN
            RAISE EXCEPTION 'debt_repayment requires a valid debt_id.';
        END IF;

        SELECT remaining_amount, direction
          INTO v_debt_rem, v_debt_dir
          FROM public.debts
         WHERE debt_id = NEW.debt_id AND user_id = NEW.user_id
         FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Debt ID % not found for this user.', NEW.debt_id;
        END IF;

        IF NEW.amount > v_debt_rem THEN
            RAISE EXCEPTION 'Repayment (%) exceeds remaining debt (%).',
                TO_CHAR(NEW.amount, 'FM99,999,999,990.00'),
                TO_CHAR(v_debt_rem, 'FM99,999,999,990.00');
        END IF;

        -- Borrowing = I pay them back (deduct balance); Lending = they pay me back (add balance)
        IF v_debt_dir = 'borrowing' THEN
            IF NEW.amount > v_avail THEN
                RAISE EXCEPTION 'Insufficient available balance to repay debt.';
            END IF;
            UPDATE public.users
               SET available_balance = available_balance - NEW.amount
             WHERE user_id = NEW.user_id;
        ELSE
            UPDATE public.users
               SET available_balance = available_balance + NEW.amount
             WHERE user_id = NEW.user_id;
        END IF;

        UPDATE public.debts
           SET remaining_amount = remaining_amount - NEW.amount,
               status = CASE
                            WHEN remaining_amount - NEW.amount = 0 THEN 'settled'
                            ELSE 'partially_paid'
                        END
         WHERE debt_id = NEW.debt_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_apply_debt_repayment ON public.transactions;
DROP TRIGGER IF EXISTS trg_process_transaction ON public.transactions;
CREATE TRIGGER trg_process_transaction
BEFORE INSERT ON public.transactions
FOR EACH ROW
EXECUTE FUNCTION public.fn_process_transaction();


-- 3. RPC: LOOK UP A TRACKLY USER BY USERNAME (Auto-fills Name & Phone in UI)
CREATE OR REPLACE FUNCTION public.fn_lookup_trackly_user(p_username TEXT)
RETURNS TABLE (
    user_id       UUID,
    username      VARCHAR,
    full_name     TEXT,
    primary_phone VARCHAR
)
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT
        u.user_id,
        u.username,
        (u.first_name || ' ' || u.second_name) AS full_name,
        (SELECT up.phone_number
           FROM public.user_phones up
          WHERE up.user_id = u.user_id
          ORDER BY up.is_primary DESC, up.phone_id ASC
          LIMIT 1) AS primary_phone
    FROM public.users u
    WHERE LOWER(u.username) = LOWER(TRIM(p_username))
      AND u.user_id <> auth.uid()
    LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.fn_delete_current_account()
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication is required to delete an account.';
    END IF;

    DELETE FROM auth.users
     WHERE id = auth.uid();

    IF NOT FOUND THEN
        RAISE EXCEPTION 'The authenticated account could not be found.';
    END IF;
END;
$$;


-- 4. RPC: SAVINGS TRANSFER (Powers Savings & Stash: Add Funds / Withdraw / Quick Stash)
CREATE OR REPLACE FUNCTION public.fn_transfer_savings(
    p_action     TEXT,          -- 'deposit' or 'withdraw'
    p_amount     NUMERIC(12,2),
    p_vault_name TEXT DEFAULT 'General Stash',
    p_note       TEXT DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_cat_id BIGINT;
    v_tx_id  BIGINT;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication is required to transfer savings.';
    END IF;
    IF p_action IS NULL OR p_action NOT IN ('deposit', 'withdraw') THEN
        RAISE EXCEPTION 'Savings action must be deposit or withdraw.';
    END IF;
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'Savings amount must be greater than zero.';
    END IF;

    SELECT category_id INTO v_cat_id
      FROM public.categories
     WHERE user_id IS NULL AND category_type = 'savings'
     LIMIT 1;

    IF v_cat_id IS NULL THEN
        RAISE EXCEPTION 'The default Savings category is missing. Run 05_seed_data.sql.';
    END IF;

    INSERT INTO public.transactions (
        user_id, category_id, tx_type, amount, savings_vault, note
    ) VALUES (
        auth.uid(),
        v_cat_id,
        CASE WHEN p_action = 'deposit' THEN 'savings_deposit' ELSE 'savings_withdraw' END,
        p_amount,
        COALESCE(NULLIF(TRIM(p_vault_name), ''), 'General Stash'),
        p_note
    )
    RETURNING transaction_id INTO v_tx_id;

    RETURN v_tx_id;
END;
$$;


-- 5. RPC: CREATE DEBT (Handles Trackly User, External Person, or Bank/Merchant + Updates Balance)
CREATE OR REPLACE FUNCTION public.fn_create_debt(
    p_direction         TEXT,          -- 'lending' or 'borrowing'
    p_counterparty_type TEXT,          -- 'trackly_user', 'external_person', 'entity'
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

    -- Log the matching ledger transaction (Trigger automatically validates & updates balance!)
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
        p_amount, COALESCE(p_debt_date::TIMESTAMPTZ, NOW()),
        COALESCE(p_note, CASE WHEN p_counterparty_type = 'entity' THEN p_entity_name ELSE NULL END)
    );

    RETURN v_debt_id;
END;
$$;


-- 6. RPC: ADD TRANSACTION (Obeys Add Transaction UI: Person/Merchant + Brand + Product + Items)
CREATE OR REPLACE FUNCTION public.fn_add_transaction(
    p_amount            NUMERIC(12,2),
    p_category_id       BIGINT,
    p_tx_type           TEXT DEFAULT 'expense', -- 'expense' or 'income'
    p_target_mode       TEXT DEFAULT 'merchant', -- 'merchant', 'person', or 'none'
    p_merchant_type     TEXT DEFAULT NULL,
    p_brand_name        TEXT DEFAULT NULL,
    p_is_trackly_user   BOOLEAN DEFAULT FALSE,
    p_username          TEXT DEFAULT NULL,
    p_person_name       TEXT DEFAULT NULL,
    p_person_phone      TEXT DEFAULT NULL,
    p_product_name      TEXT DEFAULT NULL,
    p_item_qty          NUMERIC(10,2) DEFAULT 1,
    p_note              TEXT DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_brand_id      BIGINT;
    v_merchant_id   BIGINT;
    v_cp_user_id    UUID;
    v_cp_contact_id BIGINT;
    v_product_id    BIGINT;
    v_tx_id         BIGINT;
BEGIN
    -- Optional Brand
    IF NULLIF(TRIM(p_brand_name), '') IS NOT NULL THEN
        INSERT INTO public.brands (name)
        VALUES (TRIM(p_brand_name))
        ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name
        RETURNING brand_id INTO v_brand_id;
    END IF;

    -- Target: Merchant vs Person
    IF p_target_mode = 'merchant' AND NULLIF(TRIM(p_merchant_type), '') IS NOT NULL THEN
        INSERT INTO public.merchants (name, merchant_type, brand_id)
        VALUES (
            COALESCE(NULLIF(TRIM(p_brand_name), ''), INITCAP(REPLACE(p_merchant_type, '_', ' '))),
            p_merchant_type,
            v_brand_id
        )
        ON CONFLICT (name, merchant_type) DO UPDATE SET brand_id = COALESCE(EXCLUDED.brand_id, merchants.brand_id)
        RETURNING merchant_id INTO v_merchant_id;

    ELSIF p_target_mode = 'person' THEN
        IF p_is_trackly_user THEN
            SELECT user_id INTO v_cp_user_id FROM public.fn_lookup_trackly_user(p_username);
            IF v_cp_user_id IS NULL THEN
                RAISE EXCEPTION 'Trackly user "%" not found.', p_username;
            END IF;
        ELSIF NULLIF(TRIM(p_person_name), '') IS NOT NULL THEN
            INSERT INTO public.external_contacts (owner_user_id, full_name, phone_number)
            VALUES (auth.uid(), TRIM(p_person_name), NULLIF(TRIM(p_person_phone), ''))
            ON CONFLICT (owner_user_id, full_name)
            DO UPDATE SET phone_number = COALESCE(EXCLUDED.phone_number, external_contacts.phone_number)
            RETURNING contact_id INTO v_cp_contact_id;
        END IF;
    END IF;

    -- Insert master transaction (Trigger validates & updates available_balance!)
    INSERT INTO public.transactions (
        user_id, category_id, tx_type,
        merchant_id, counterparty_user_id, counterparty_contact_id,
        amount, note
    ) VALUES (
        auth.uid(), p_category_id, p_tx_type,
        v_merchant_id, v_cp_user_id, v_cp_contact_id,
        p_amount, p_note
    )
    RETURNING transaction_id INTO v_tx_id;

    -- Optional Product & Items breakdown
    IF NULLIF(TRIM(p_product_name), '') IS NOT NULL THEN
        INSERT INTO public.products (name, brand_id, default_category_id)
        VALUES (TRIM(p_product_name), v_brand_id, p_category_id)
        ON CONFLICT (name, brand_id) DO UPDATE SET name = EXCLUDED.name
        RETURNING product_id INTO v_product_id;

        INSERT INTO public.transaction_items (transaction_id, product_id, quantity, unit_price)
        VALUES (
            v_tx_id,
            v_product_id,
            GREATEST(COALESCE(p_item_qty, 1), 1),
            ROUND(p_amount / GREATEST(COALESCE(p_item_qty, 1), 1), 2)
        );
    END IF;

    RETURN v_tx_id;
END;
$$;