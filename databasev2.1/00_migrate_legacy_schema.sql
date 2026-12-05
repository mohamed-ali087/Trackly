-- Upgrade the earlier Trackly schema to the columns and values used by v2.1.
-- Safe to run before 02_auth_and_triggers.sql on an existing installation.
BEGIN;

ALTER TABLE public.users
    ADD COLUMN IF NOT EXISTS available_balance NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS savings_balance NUMERIC(12, 2) NOT NULL DEFAULT 0.00;

UPDATE public.users
   SET available_balance = COALESCE(available_balance, 0.00),
       savings_balance = COALESCE(savings_balance, 0.00)
 WHERE available_balance IS NULL OR savings_balance IS NULL;

ALTER TABLE public.users
    ALTER COLUMN available_balance SET DEFAULT 0.00,
    ALTER COLUMN available_balance SET NOT NULL,
    ALTER COLUMN savings_balance SET DEFAULT 0.00,
    ALTER COLUMN savings_balance SET NOT NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'public.users'::regclass
          AND confrelid = 'auth.users'::regclass
          AND contype = 'f'
    ) THEN
        ALTER TABLE public.users
            ADD CONSTRAINT fk_users_auth
            FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
            NOT VALID;
    END IF;
END;
$$;

ALTER TABLE public.debts
    ADD COLUMN IF NOT EXISTS counterparty_type VARCHAR(20),
    ADD COLUMN IF NOT EXISTS counterparty_entity_name VARCHAR(120),
    ADD COLUMN IF NOT EXISTS debt_date DATE NOT NULL DEFAULT CURRENT_DATE;

UPDATE public.debts
   SET counterparty_type = CASE
       WHEN counterparty_user_id IS NOT NULL THEN 'trackly_user'
       WHEN counterparty_contact_id IS NOT NULL THEN 'external_person'
       ELSE 'entity'
   END
 WHERE counterparty_type IS NULL;

UPDATE public.debts
   SET debt_date = CASE
       WHEN due_date < CURRENT_DATE THEN due_date
       ELSE CURRENT_DATE
   END
 WHERE debt_date IS NULL;

ALTER TABLE public.debts
    ALTER COLUMN debt_date SET NOT NULL,
    DROP CONSTRAINT IF EXISTS debts_direction_check,
    DROP CONSTRAINT IF EXISTS debts_counterparty_type_check,
    DROP CONSTRAINT IF EXISTS chk_debt_single_counterparty,
    DROP CONSTRAINT IF EXISTS chk_debt_counterparty_match,
    DROP CONSTRAINT IF EXISTS chk_debt_dates;

UPDATE public.debts
   SET direction = CASE direction
       WHEN 'i_owe' THEN 'borrowing'
       WHEN 'owed_to_me' THEN 'lending'
       ELSE direction
   END;

UPDATE public.debts
   SET debt_date = due_date
 WHERE due_date IS NOT NULL
   AND due_date < debt_date;

ALTER TABLE public.debts
    ALTER COLUMN counterparty_type SET NOT NULL;

ALTER TABLE public.debts
    ADD CONSTRAINT debts_direction_check
        CHECK (direction IN ('lending', 'borrowing')),
    ADD CONSTRAINT debts_counterparty_type_check
        CHECK (counterparty_type IN ('trackly_user', 'external_person', 'entity')),
    ADD CONSTRAINT chk_debt_counterparty_match CHECK (
        (counterparty_type = 'trackly_user'
            AND counterparty_user_id IS NOT NULL
            AND counterparty_contact_id IS NULL
            AND counterparty_entity_name IS NULL)
        OR
        (counterparty_type = 'external_person'
            AND counterparty_user_id IS NULL
            AND counterparty_contact_id IS NOT NULL
            AND counterparty_entity_name IS NULL)
        OR
        (counterparty_type = 'entity'
            AND counterparty_user_id IS NULL
            AND counterparty_contact_id IS NULL
            AND counterparty_entity_name IS NOT NULL)
    ),
    ADD CONSTRAINT chk_debt_dates
        CHECK (due_date IS NULL OR due_date >= debt_date);

ALTER TABLE public.transactions
    DROP CONSTRAINT IF EXISTS transactions_tx_type_check;

ALTER TABLE public.transactions
    ADD COLUMN IF NOT EXISTS savings_vault VARCHAR(60);

UPDATE public.transactions
   SET tx_type = 'savings_deposit'
 WHERE tx_type = 'savings';

ALTER TABLE public.transactions
    ADD CONSTRAINT transactions_tx_type_check CHECK (tx_type IN (
        'expense', 'income',
        'savings_deposit', 'savings_withdraw',
        'debt_given', 'debt_received', 'debt_repayment'
    ));

CREATE INDEX IF NOT EXISTS idx_tx_type_user
    ON public.transactions (user_id, tx_type, occurred_at DESC);

COMMIT;
