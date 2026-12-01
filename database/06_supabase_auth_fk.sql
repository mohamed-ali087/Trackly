-- ============================================================================
-- 06_supabase_auth_fk.sql : Link Trackly Users Table to Supabase Auth & Verify RLS
-- ============================================================================

-- 1. LINK PUBLIC.USERS TO AUTH.USERS
-- Ensure users table user_id references auth.users(id) for automatic cleanup
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.table_constraints
        WHERE constraint_name = 'fk_users_auth'
          AND table_name = 'users'
    ) THEN
        ALTER TABLE users
        ADD CONSTRAINT fk_users_auth
        FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
    END IF;
END $$;

-- 2. ENABLE ROW LEVEL SECURITY ON ALL USER TABLES
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_phones ENABLE ROW LEVEL SECURITY;
ALTER TABLE external_contacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE debts ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE transaction_items ENABLE ROW LEVEL SECURITY;

-- 3. ENSURE RLS SECURITY INVOKER ON DASHBOARD VIEWS
ALTER VIEW vw_user_profiles SET (security_invoker = true);
