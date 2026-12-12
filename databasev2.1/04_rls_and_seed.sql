-- ============================================================================
-- 04_supabase_rls.sql : Trackly Production Row Level Security (PostgreSQL 17 / Supabase)
-- @author: Trackly Team 
-- version: 2.1
-- ============================================================================
-- Run this in the Supabase SQL Editor AFTER:
--   1. 01_schema.sql
--   2. 02_auth_and_triggers.sql
--   3. 03_views_and_analytics.sql
--
-- Best Practices Applied:
--   * RLS enabled on every public table (default-deny for anon & authenticated)
--   * Explicit role grants (anon revoked; authenticated granted least privilege)
--   * (SELECT auth.uid()) InitPlan wrapper so Postgres evaluates UID once per query
--   * Supporting indexes on RLS owner columns
--   * security_invoker = true on all user-facing views
--   * B2B analytics view locked to admin / service_role / SQL Editor only
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. ENABLE ROW LEVEL SECURITY ON ALL PUBLIC TABLES
-- ----------------------------------------------------------------------------
ALTER TABLE public.users             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_phones       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.external_contacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.brands            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.merchants         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.debts             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transaction_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.public_holidays   ENABLE ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- 2. SUPPORTING INDEXES FOR RLS OWNER COLUMNS
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_user_phones_user_id   ON public.user_phones (user_id);
CREATE INDEX IF NOT EXISTS idx_ext_contacts_owner_id ON public.external_contacts (owner_user_id);
CREATE INDEX IF NOT EXISTS idx_categories_user_id    ON public.categories (user_id);

-- ----------------------------------------------------------------------------
-- 3. LEAST-PRIVILEGE TABLE GRANTS (Defense-in-Depth)
-- ----------------------------------------------------------------------------
-- Remove public/anon access from all app tables
REVOKE ALL ON TABLE
    public.users,
    public.user_phones,
    public.external_contacts,
    public.categories,
    public.brands,
    public.merchants,
    public.products,
    public.debts,
    public.transactions,
    public.transaction_items,
    public.public_holidays
FROM anon;

-- Grant only what signed-in (authenticated) users need
GRANT SELECT, UPDATE               ON TABLE public.users             TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.user_phones       TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.external_contacts TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.categories        TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.debts             TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.transactions      TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.transaction_items TO authenticated;

-- Shared catalogs: authenticated users can read, add & update entries (UPSERT)
GRANT SELECT, INSERT, UPDATE ON TABLE public.brands          TO authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.merchants       TO authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.products        TO authenticated;
GRANT SELECT         ON TABLE public.public_holidays TO authenticated;

-- Sequence usage for IDENTITY columns on INSERT
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated;

-- ----------------------------------------------------------------------------
-- 4. PRIVATE USER-OWNED TABLE POLICIES
-- ----------------------------------------------------------------------------

-- 4a. public.users (Insert is handled by auth trigger fn_handle_new_auth_user)
DROP POLICY IF EXISTS "users_select_own" ON public.users;
DROP POLICY IF EXISTS "users_select_authenticated" ON public.users;
CREATE POLICY "users_select_authenticated"
ON public.users
FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "users_update_own" ON public.users;
CREATE POLICY "users_update_own"
ON public.users
FOR UPDATE
TO authenticated
USING ((SELECT auth.uid()) = user_id)
WITH CHECK ((SELECT auth.uid()) = user_id);

-- 4b. public.user_phones
DROP POLICY IF EXISTS "user_phones_manage_own" ON public.user_phones;
CREATE POLICY "user_phones_manage_own"
ON public.user_phones
FOR ALL
TO authenticated
USING ((SELECT auth.uid()) = user_id)
WITH CHECK ((SELECT auth.uid()) = user_id);

-- 4c. public.external_contacts
DROP POLICY IF EXISTS "external_contacts_manage_own" ON public.external_contacts;
CREATE POLICY "external_contacts_manage_own"
ON public.external_contacts
FOR ALL
TO authenticated
USING ((SELECT auth.uid()) = owner_user_id)
WITH CHECK ((SELECT auth.uid()) = owner_user_id);

-- 4d. public.debts
DROP POLICY IF EXISTS "debts_manage_own" ON public.debts;
CREATE POLICY "debts_manage_own"
ON public.debts
FOR ALL
TO authenticated
USING ((SELECT auth.uid()) = user_id)
WITH CHECK ((SELECT auth.uid()) = user_id);

-- 4e. public.transactions
DROP POLICY IF EXISTS "transactions_manage_own" ON public.transactions;
CREATE POLICY "transactions_manage_own"
ON public.transactions
FOR ALL
TO authenticated
USING ((SELECT auth.uid()) = user_id)
WITH CHECK ((SELECT auth.uid()) = user_id);

-- 4f. public.transaction_items (Ownership verified via parent transaction)
DROP POLICY IF EXISTS "transaction_items_manage_own" ON public.transaction_items;
CREATE POLICY "transaction_items_manage_own"
ON public.transaction_items
FOR ALL
TO authenticated
USING (
    transaction_id IN (
        SELECT t.transaction_id
        FROM public.transactions t
        WHERE t.user_id = (SELECT auth.uid())
    )
)
WITH CHECK (
    transaction_id IN (
        SELECT t.transaction_id
        FROM public.transactions t
        WHERE t.user_id = (SELECT auth.uid())
    )
);

-- ----------------------------------------------------------------------------
-- 5. CATEGORIES POLICIES (Global defaults + Private custom categories)
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "categories_select_global_or_own" ON public.categories;
CREATE POLICY "categories_select_global_or_own"
ON public.categories
FOR SELECT
TO authenticated
USING (user_id IS NULL OR (SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "categories_insert_own" ON public.categories;
CREATE POLICY "categories_insert_own"
ON public.categories
FOR INSERT
TO authenticated
WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "categories_update_own" ON public.categories;
CREATE POLICY "categories_update_own"
ON public.categories
FOR UPDATE
TO authenticated
USING ((SELECT auth.uid()) = user_id)
WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "categories_delete_own" ON public.categories;
CREATE POLICY "categories_delete_own"
ON public.categories
FOR DELETE
TO authenticated
USING ((SELECT auth.uid()) = user_id);

-- ----------------------------------------------------------------------------
-- 6. SHARED CATALOG POLICIES (Brands, Merchants, Products, Holidays)
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "brands_select_authenticated" ON public.brands;
CREATE POLICY "brands_select_authenticated"
ON public.brands
FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "brands_insert_authenticated" ON public.brands;
CREATE POLICY "brands_insert_authenticated"
ON public.brands
FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "merchants_select_authenticated" ON public.merchants;
CREATE POLICY "merchants_select_authenticated"
ON public.merchants
FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "merchants_insert_authenticated" ON public.merchants;
CREATE POLICY "merchants_insert_authenticated"
ON public.merchants
FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "products_select_authenticated" ON public.products;
CREATE POLICY "products_select_authenticated"
ON public.products
FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "products_insert_authenticated" ON public.products;
CREATE POLICY "products_insert_authenticated"
ON public.products
FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "brands_update_authenticated" ON public.brands;
CREATE POLICY "brands_update_authenticated"
ON public.brands
FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "merchants_update_authenticated" ON public.merchants;
CREATE POLICY "merchants_update_authenticated"
ON public.merchants
FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "products_update_authenticated" ON public.products;
CREATE POLICY "products_update_authenticated"
ON public.products
FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "holidays_select_authenticated" ON public.public_holidays;
CREATE POLICY "holidays_select_authenticated"
ON public.public_holidays
FOR SELECT
TO authenticated
USING (true);

-- ----------------------------------------------------------------------------
-- 7. VIEWS SECURITY (Force Views to Respect Caller RLS Policies)
-- ----------------------------------------------------------------------------
ALTER VIEW public.vw_user_profiles            SET (security_invoker = true);
ALTER VIEW public.vw_user_transaction_history SET (security_invoker = true);
ALTER VIEW public.vw_savings_activity         SET (security_invoker = true);
ALTER VIEW public.vw_active_debts             SET (security_invoker = true);
ALTER VIEW public.vw_home_summary             SET (security_invoker = true);

REVOKE ALL ON public.vw_user_profiles            FROM anon;
REVOKE ALL ON public.vw_user_transaction_history FROM anon;
REVOKE ALL ON public.vw_savings_activity         FROM anon;
REVOKE ALL ON public.vw_active_debts             FROM anon;
REVOKE ALL ON public.vw_home_summary             FROM anon;

GRANT SELECT ON public.vw_user_profiles            TO authenticated;
GRANT SELECT ON public.vw_user_transaction_history TO authenticated;
GRANT SELECT ON public.vw_savings_activity         TO authenticated;
GRANT SELECT ON public.vw_active_debts             TO authenticated;
GRANT SELECT ON public.vw_home_summary             TO authenticated;

-- Lock B2B brand insights strictly to admin / SQL Editor / service_role
REVOKE ALL ON public.vw_b2b_brand_insights FROM PUBLIC, anon, authenticated;

-- ----------------------------------------------------------------------------
-- 8. RPC FUNCTION EXECUTION PERMISSIONS
-- ----------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.fn_lookup_trackly_user(TEXT) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.fn_is_username_available(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fn_delete_current_account() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.fn_transfer_savings(TEXT, NUMERIC, TEXT, TEXT) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.fn_create_debt(TEXT, TEXT, NUMERIC, DATE, DATE, TEXT, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.fn_add_transaction(NUMERIC, BIGINT, TEXT, TEXT, TEXT, TEXT, BOOLEAN, TEXT, TEXT, TEXT, TEXT, NUMERIC, TEXT) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.fn_get_analytics_dashboard(TEXT) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.fn_lookup_trackly_user(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_is_username_available(TEXT) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_delete_current_account() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_transfer_savings(TEXT, NUMERIC, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_create_debt(TEXT, TEXT, NUMERIC, DATE, DATE, TEXT, TEXT, TEXT, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_add_transaction(NUMERIC, BIGINT, TEXT, TEXT, TEXT, TEXT, BOOLEAN, TEXT, TEXT, TEXT, TEXT, NUMERIC, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_get_analytics_dashboard(TEXT) TO authenticated;

-- ============================================================================
-- OPTIONAL VERIFICATION QUERIES (Uncomment and run in SQL Editor to audit)
-- ============================================================================
-- 1. Check that NO public table has RLS disabled (should return 0 rows):
-- SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND rowsecurity = false;
--
-- 2. List all active RLS policies on your public tables:
-- SELECT tablename, policyname, cmd, roles FROM pg_policies WHERE schemaname = 'public' ORDER BY tablename, policyname;