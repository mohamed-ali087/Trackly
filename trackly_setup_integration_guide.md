# Trackly — Complete Database, Supabase & Flutter Setup Guide

This guide covers deploying the SQL files in `databasev2.1/` and connecting the **Trackly** Flutter app to Supabase.

---

## Step 1: Organize Your Project Folder Structure

Flutter does **not** run or bundle `.sql` files inside the mobile app. The checked-in `databasev2.1/` files are deployment scripts for Supabase PostgreSQL.

```text
Trackly/
├── databasev2.1/
│   ├── 00_migrate_legacy_schema.sql # Data-preserving upgrade from the earlier schema
│   ├── 01_schema.sql                 # Tables, constraints, and core indexes
│   ├── 02_auth_and_triggers.sql      # Auth sync trigger, balance/debt guards, RPCs
│   ├── 03_views_and_analytics.sql    # Dashboard views & period-filtered Analytics RPC
│   ├── 04_rls_and_seed.sql           # Row Level Security and grants
│   └── 05_seed_data.sql              # Global categories & 2026–2027 Egyptian holidays
├── lib/
│   ├── main.dart                     # Initializes Supabase
│   ├── services/
│   │   └── trackly_service.dart      # (Optional) Clean wrapper for all DB calls
│   └── screens/                      # Your Flutter UI screens
├── pubspec.yaml                      # Add supabase_flutter here
└── TRACKLY_SETUP_GUIDE.md            # This guide
```

---

## Step 2: Deploy the SQL Files to Supabase

1. Log in to [Supabase](https://supabase.com/) and open your **Trackly** project.
2. In the left sidebar, click **SQL Editor** → **New query**.
3. For a new project only, copy, paste, and **Run** each file one by one in this exact order. Do not run destructive schema-drop commands against a database containing data:

| Order | File Name | What It Creates | What to Expect |
| :---: | :--- | :--- | :--- |
| **1** | `01_schema.sql` | 11 tables + indexes | If Supabase warns about RLS, click **Run without RLS** or **Run and enable RLS** (File 4 configures RLS properly). |
| **2** | `02_auth_and_triggers.sql` | Auto-profile trigger, wallet/debt trigger, 4 RPCs | `Success. No rows returned` |
| **3** | `03_views_and_analytics.sql` | 6 views + `fn_get_analytics_dashboard` RPC | `Success. No rows returned` |
| **4** | `04_rls_and_seed.sql` | RLS policies, least-privilege grants, `security_invoker` | `Success. No rows returned` |
| **5** | `05_seed_data.sql` | Default categories (incl. `Bills`) + Egyptian holidays | `Success. No rows returned` |

For an existing installation created with the earlier Trackly schema, first run
`00_migrate_legacy_schema.sql` to add/backfill the v2.1 columns and values. Then
run `02_auth_and_triggers.sql`, `03_views_and_analytics.sql`, and
`04_rls_and_seed.sql` in that order. This removes the old signup and repayment
triggers before creating their v2.1 replacements. Do not rerun `01_schema.sql`
or drop the schema on an existing installation. Run `05_seed_data.sql` if the
default categories or holiday data are missing.

The earlier schema had no stored wallet balances, so the migration initializes
those new fields to zero; existing v2.1 balances are retained.

### Quick Verification in SQL Editor
Run these two quick checks in the SQL Editor to confirm everything is locked down and seeded:

```sql
-- 1. Should return 0 rows (confirms RLS is enabled on every public table)
SELECT tablename
FROM pg_tables
WHERE schemaname = 'public' AND rowsecurity = false;

-- 2. Should show your 9 global categories (Food, Transport, Bills, etc.)
SELECT category_id, name, category_type FROM public.categories WHERE user_id IS NULL;
```

---

## Step 3: Recommended Supabase Dashboard Settings

### 1. Authentication Settings (Handling Passwords & Email)
Supabase Auth (`auth.users`) automatically hashes all passwords with **bcrypt**—never add a password column to `public.users`.

1. Go to **Authentication** → **Providers** → **Email**.
2. Keep **Enable Email provider** turned **ON**.
3. Turn **OFF** **Confirm email** during development and your project demo.
   * *Why?* Supabase's free tier has a strict hourly email rate limit. Turning this off lets new users sign up and log in immediately without waiting for a verification email.
4. Click **Save**.

### 2. Get Your API Keys
1. Go to **Project Settings** (gear icon) → **API Keys** (or **API**).
2. Copy these two values:
   * **Project URL** (e.g., `https://abcdefghijklm.supabase.co`)
   * **Publishable Key** (`sb_publishable_...` or `anon` public key)

> **Security Rule:** **NEVER** put your `service_role` / Secret key inside your Flutter app. Your Flutter app should only ever use the **Publishable / `anon` key**, because Row Level Security (`04_rls_and_seed.sql`) protects every user's data.

---

## Step 4: Connect Your Flutter Project to Supabase

### 1. Add the Supabase Package
Open `pubspec.yaml` in your Flutter project and add `supabase_flutter` under `dependencies`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  supabase_flutter: ^2.18.3
```

Then run this command in your VS Code / Android Studio terminal:

```bash
flutter pub get
```

### 2. Initialize Supabase in `lib/main.dart`
Update your `main()` function in `lib/main.dart` so Supabase initializes before the app launches:

```dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://YOUR_PROJECT_ID.supabase.co',
    anonKey: 'YOUR_PUBLISHABLE_OR_ANON_KEY',
  );

  runApp(const TracklyApp());
}

// Global shortcut you can import anywhere in your app
final supabase = Supabase.instance.client;
```

*(Note: Depending on your `supabase_flutter` version, the key parameter is named `anonKey:`.)*

---

## Step 5: Ready-to-Use Flutter Queries for Every Trackly Screen

You can place these calls directly in your screens or inside a `lib/services/trackly_service.dart` file.

### 1. Sign Up & Sign In (Auth)
When `signUp` runs, your PostgreSQL trigger (`fn_handle_new_auth_user`) automatically creates the matching row in `public.users` and `public.user_phones`.

```dart
// SIGN UP
await supabase.auth.signUp(
  email: 'omar@example.com',
  password: 'StrongPassword123!',
  data: {
    'username': 'omarmansour',
    'first_name': 'Omar',
    'second_name': 'Mansour',
    'dob': '2004-05-14',
    'is_working': true,
    'dependents_count': 0,
    'phone_number': '+20 100 456 7890',
    'initial_balance': 24850.00,
  },
);

// SIGN IN
await supabase.auth.signInWithPassword(
  email: 'omar@example.com',
  password: 'StrongPassword123!',
);

// SIGN OUT
await supabase.auth.signOut();
```

### 2. Home Screen
```dart
// Returns available_balance, savings_balance, this_week_spent, and due_soon
final home = await supabase
    .from('vw_home_summary')
    .select()
    .single();
```

### 3. Transaction History Screen
```dart
// Returns flow_direction ('income'/'outcome'), signed_amount (+/-), tx_date, category_name, display_title
final history = await supabase
    .from('vw_user_transaction_history')
    .select()
    .order('occurred_at', ascending: false);
```

### 4. Add Transaction Screen (Merchant / Person + Optional Brand, Product & Items)
```dart
await supabase.rpc('fn_add_transaction', params: {
  'p_amount': 65.0,
  'p_category_id': 1,             // e.g., Food
  'p_tx_type': 'expense',         // 'expense' or 'income'
  'p_target_mode': 'merchant',    // 'merchant', 'person', or 'none'
  'p_merchant_type': 'supermarket',
  'p_brand_name': 'Oreo',         // optional
  'p_product_name': 'Oreo 6-Pack',// optional
  'p_item_qty': 2,                // optional (defaults to 1)
  'p_note': 'Quick snack run',
});
```

### 5. Auto-Fill Trackly User by Username (Debts & Person Transactions)
```dart
final result = await supabase.rpc('fn_lookup_trackly_user', params: {
  'p_username': 'karim_m',
});
// Returns: [{ user_id, username, full_name, primary_phone }]
```

### 6. Savings & Stash Screen (Add Funds / Withdraw / Quick Stash)
PostgreSQL automatically blocks adding more than `available_balance` or withdrawing more than `savings_balance`.

```dart
// Deposit or Withdraw
await supabase.rpc('fn_transfer_savings', params: {
  'p_action': 'deposit',          // 'deposit' or 'withdraw'
  'p_amount': 500.0,
  'p_vault_name': 'Emergency Fund',
  'p_note': 'Quick stash',
});

// Load Savings Activity list
final savingsActivity = await supabase
    .from('vw_savings_activity')
    .select()
    .order('occurred_at', ascending: false);
```

### 7. Debts Screen (Lending / Borrowing + Trackly User / External / Bank-Merchant)
```dart
// Create a Debt
await supabase.rpc('fn_create_debt', params: {
  'p_direction': 'borrowing',          // 'lending' or 'borrowing'
  'p_counterparty_type': 'trackly_user', // 'trackly_user', 'external_person', or 'entity'
  'p_username': 'karim_m',             // used if trackly_user
  'p_external_name': null,             // used if external_person
  'p_external_phone': null,            // used if external_person
  'p_entity_name': null,               // used if entity (Bank or Merchant)
  'p_amount': 1500.0,
  'p_due_date': '2026-12-15',
  'p_note': 'Settling next week',
});

// Load Active Debts
final debts = await supabase
    .from('vw_active_debts')
    .select()
    .order('due_date', ascending: true);
```

### 8. Analytics Dashboard (`Weekly` / `Monthly` / `All time`)
```dart
final analytics = await supabase.rpc('fn_get_analytics_dashboard', params: {
  'p_period': 'weekly', // 'weekly', 'monthly', or 'all_time'
});
// Returns JSON with: avg_weekly_expense, total_expenses, expense_tx_count,
// total_income, net_period_savings, pending_clearance, payments_due_this_week,
// categories (Donut chart), and expense_distribution (Normal / Weekends / Holidays)
```

---

## Step 6: Handling Database Errors Gracefully in Flutter

Because your triggers enforce financial rules (e.g., *"Insufficient available balance"* or *"Cannot withdraw more than savings balance"*), wrap your RPC calls in a `try / catch (PostgrestException)` block to show the exact database error message in a Flutter `SnackBar`:

```dart
try {
  await supabase.rpc('fn_transfer_savings', params: {
    'p_action': 'withdraw',
    'p_amount': 99999.0,
  });
} on PostgrestException catch (e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(e.message)),
  );
}
```
made by trackly team.
