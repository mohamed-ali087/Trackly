-- ============================================================================
-- 05_supabase_rls.sql : Row Level Security Policies for Trackly
-- ============================================================================

-- 1. PRIVATE USER-OWNED TABLES (Users only see & edit their own rows)
CREATE POLICY "Users manage own profile" ON users
    FOR ALL TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users manage own phones" ON user_phones
    FOR ALL TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users manage own external contacts" ON external_contacts
    FOR ALL TO authenticated
    USING (auth.uid() = owner_user_id)
    WITH CHECK (auth.uid() = owner_user_id);

CREATE POLICY "Users manage own debts" ON debts
    FOR ALL TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users manage own transactions" ON transactions
    FOR ALL TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- 2. TRANSACTION ITEMS (Checks ownership through the parent transaction)
CREATE POLICY "Users manage own transaction items" ON transaction_items
    FOR ALL TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM transactions t
            WHERE t.transaction_id = transaction_items.transaction_id
              AND t.user_id = auth.uid()
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM transactions t
            WHERE t.transaction_id = transaction_items.transaction_id
              AND t.user_id = auth.uid()
        )
    );

-- 3. CATEGORIES (Read global + own; edit only own)
CREATE POLICY "Read global and own categories" ON categories
    FOR SELECT TO authenticated
    USING (user_id IS NULL OR auth.uid() = user_id);

CREATE POLICY "Manage own custom categories" ON categories
    FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Update or delete own categories" ON categories
    FOR UPDATE TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Delete own categories" ON categories
    FOR DELETE TO authenticated
    USING (auth.uid() = user_id);

-- 4. SHARED CATALOG TABLES (Logged-in users can read & add new entries)
CREATE POLICY "Authenticated read brands"   ON brands    FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated add brands"    ON brands    FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Authenticated read merchants" ON merchants FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated add merchants"  ON merchants FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Authenticated read products" ON products  FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated add products"  ON products  FOR INSERT TO authenticated WITH CHECK (true);

<<<<<<< HEAD
=======
ALTER TABLE brands ENABLE ROW LEVEL SECURITY;
ALTER TABLE merchants ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;

>>>>>>> flutter/supabase_integration
-- 5. MAKE USER DASHBOARD VIEWS RESPECT RLS (PostgreSQL 15+ / 17)
ALTER VIEW vw_user_profiles         SET (security_invoker = true);
ALTER VIEW vw_spending_by_category  SET (security_invoker = true);
ALTER VIEW vw_spending_by_weekday   SET (security_invoker = true);
ALTER VIEW vw_top_merchants         SET (security_invoker = true);
ALTER VIEW vw_active_debts          SET (security_invoker = true);

-- Keep B2B analytics private to admins/SQL Editor (not regular app users)
REVOKE ALL ON vw_b2b_brand_insights FROM anon, authenticated;