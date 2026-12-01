-- ============================================================================
-- 02_triggers.sql : Automatic Debt Repayment & Validation Trigger
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_apply_debt_repayment()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_remaining NUMERIC(12, 2);
BEGIN
    -- Lock the target debt row and fetch its current remaining balance
    SELECT remaining_amount
      INTO v_remaining
      FROM debts
     WHERE debt_id = NEW.debt_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Debt ID % does not exist.', NEW.debt_id;
    END IF;

    IF NEW.amount > v_remaining THEN
        RAISE EXCEPTION 'Repayment amount (%) exceeds remaining debt (%).',
            NEW.amount, v_remaining;
    END IF;

    -- Subtract payment and update status automatically
    UPDATE debts
       SET remaining_amount = remaining_amount - NEW.amount,
           status = CASE
                        WHEN remaining_amount - NEW.amount = 0 THEN 'settled'
                        ELSE 'partially_paid'
                    END
     WHERE debt_id = NEW.debt_id;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_apply_debt_repayment
BEFORE INSERT ON transactions
FOR EACH ROW
WHEN (NEW.tx_type = 'debt_repayment' AND NEW.debt_id IS NOT NULL)
EXECUTE FUNCTION fn_apply_debt_repayment();