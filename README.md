<div align="center">

# ⚡ Trackly — Personal Finance & Expense Analytics

**Money in Focus. Life in Control.**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL_17.12-3ECF8E?style=for-the-badge&logo=supabase&logoColor=11181C)](https://supabase.com)
[![RLS Enabled](https://img.shields.io/badge/Security-Row_Level_Security-1F2937?style=for-the-badge&logo=postgresql&logoColor=3ECF8E)](#security--row-level-security)
[![Schema](https://img.shields.io/badge/Schema-v2.1_Production-831843?style=for-the-badge)](#database-architecture)

<br />

<img src="docs/images/hero_banner.jpeg" alt="Meet Trackly — Money in Focus. Life in Control" width="100%" />

</div>

---

## Overview

**Trackly** is a cross-platform personal finance and expense analytics mobile application built with **Flutter** and **Supabase (PostgreSQL 17.12)**. Rather than acting as a payment transfer gateway, Trackly serves as an intelligent personal ledger and behavioral analytics engine—helping users track daily expenses, manage dedicated savings vaults, monitor peer-to-peer and institutional debts, and uncover spending patterns across weekdays, weekends, and public holidays.

---

## The Problem

<div align="center">
  <img src="docs/images/problem_statement.jpeg" alt="Where does your money go? Problem Statement" width="100%" />
</div>

Managing everyday finances across cash, cards, and informal loans quickly becomes overwhelming without a unified system:

* **Untracked Expenses:** Small daily purchases at cafes, pharmacies, and supermarkets add up without clear visibility.
* **Unclear Spending Habits:** Users rarely know *which categories* or *which days of the week* drive their highest outflows.
* **Scattered Financial Records:** Income, receipts, and savings goals live across separate notes, messages, and bank apps.
* **Forgotten Debts:** Informal lending and borrowing with friends or installments lack due-date reminders and partial-repayment tracking.

---

## Core Features

<div align="center">
  <img src="docs/images/core_features.jpeg" alt="Trackly Core Features Overview" width="100%" />
</div>

### 1. Income & Expense Tracking
* Log **expenses** and **income** with real-time wallet balance updates.
* Associate transactions with **merchants**, **brands**, **categories** (Food, Transport, Health, Fun, Shopping, Bills, or custom user categories), and **itemized products** (`quantity` × `unit_price`).

### 2. Master Transaction Ledger
* Unified chronological history (`vw_user_transaction_history`) displaying signed cashflows (`+` / `-`), category icons, merchant or counterparty names, and notes.
* Supports 7 distinct ledger operations: `expense`, `income`, `savings_deposit`, `savings_withdraw`, `debt_given`, `debt_received`, and `debt_repayment`.

### 3. Behavioral Financial Analytics
* **Period Filtering:** Switch seamlessly between **Weekly**, **Monthly**, and **All-Time** KPIs via a single PostgreSQL RPC (`fn_get_analytics_dashboard`).
* **Category Breakdown:** Visualizes top spending categories with exact amounts and percentage shares.
* **Calendar-Aware Expense Distribution:** Automatically classifies spending into **Weekdays**, **Weekends** (Friday & Saturday), and **Public Holidays** (`public_holidays` table).

### 4. Savings & Stash Vaults
* Allocate funds from `available_balance` into named savings vaults (e.g., *Emergency Fund*, *Annual Vacation Goal*, *Gadget Vault*) or withdraw back to available funds with one-tap quick-stash presets (`+100`, `+500`, `+1000`, `+2500`).

### 5. Debt & IOU Management
* Track both **Lending** (money owed to you) and **Borrowing** (money you owe) across three counterparty types:
  * **Trackly Users** (looked up by `@username` with auto-filled name and phone)
  * **External Contacts** (stored in `external_contacts`)
  * **Entities** (banks, fiber providers, or installment plans)
* Supports partial repayments with automatic remaining-balance calculation and status transitions (`open` → `partially_paid` → `settled`), plus **Due Soon** alerts on the Home dashboard.

---

## Brand Identity

<div align="center">
  <img src="docs/images/brand_identity.jpeg" alt="Trackly Brand Identity — T, Tracking, Progress" width="100%" />
</div>

The Trackly mark merges the initial **T** with an upward trajectory arrow—representing **Tracking** everyday financial habits and measurable **Progress** toward personal savings goals.

---

## Database Architecture

<div align="center">
  <img src="docs/images/database_schema.jpg" alt="Trackly Supabase PostgreSQL 17.12 Database Schema ERD" width="100%" />
</div>

Trackly is backed by a **3NF-normalized PostgreSQL 17.12** schema on Supabase consisting of **11 core tables**, **6 views**, **7 RPC functions**, and **2 lifecycle triggers**.

### Core Tables

| Table | Purpose | Key Constraints & Relations |
| :--- | :--- | :--- |
| `public.users` | User profile, demographics & dual balances (`available_balance`, `savings_balance`) | `1:1` FK to `auth.users(id) ON DELETE CASCADE`; `CHECK` non-negative balances |
| `public.user_phones` | 1NF primary and secondary phone numbers per user | `N:1` FK to `public.users`; `UNIQUE (user_id, phone_number)` |
| `public.external_contacts` | Non-Trackly people for P2P transactions & debts | `N:1` FK to `public.users`; `UNIQUE (owner_user_id, full_name)` |
| `public.categories` | Global default categories (`user_id IS NULL`) + user custom categories | `UNIQUE NULLS NOT DISTINCT (user_id, name)` |
| `public.brands` | Commercial brand catalog powering B2B insights | `UNIQUE (name)` |
| `public.merchants` | Stores, cafes, pharmacies, gyms & cinemas linked to brands | `UNIQUE (name, merchant_type)`; FK to `public.brands` |
| `public.products` | Specific items linked to brands and default categories | `UNIQUE NULLS NOT DISTINCT (name, brand_id)` |
| `public.debts` | Lending/borrowing records with remaining balance & due dates | Exclusive-arc `CHECK` (`trackly_user`, `external_person`, or `entity`) |
| `public.transactions` | Master financial ledger driving balances, savings & analytics | Single-target `CHECK` across merchant, Trackly user, or external contact |
| `public.transaction_items` | Optional itemized receipt breakdown per transaction | Composite PK `(transaction_id, product_id)` |
| `public.public_holidays` | Official national & cultural holiday calendar (2026–2027) | PK `holiday_date` for Analytics holiday spending bucket |

---

### ACID Automation & Concurrency Control

All balance mutations happen inside PostgreSQL rather than client-side Dart code:

* **Atomic Balance & Debt Trigger (`fn_process_transaction`):** Fires `BEFORE INSERT` on `public.transactions`, validates sufficient funds, updates `available_balance` and `savings_balance`, and deducts `debts.remaining_amount` on repayments.
* **Row-Level Locking (`FOR UPDATE`):** Locks the target `public.users` wallet row and `public.debts` row during transaction processing to prevent race conditions or double-spending under concurrent requests.
* **Exclusive-Arc Integrity (`chk_debt_counterparty_match`):** Enforces at the database level that every debt links to *strictly one* counterparty type (`trackly_user`, `external_person`, or `entity`) and blocks self-debts (`chk_debt_not_self`).
* **B2B Brand Insights (`vw_b2b_brand_insights`):** Aggregates anonymized product sales, merchant types, age brackets (`18-24`, `25-34`, `35+`), and employment status across `transaction_items`.

---

### Security & Row Level Security

* **Supabase Auth Sync (`trg_on_auth_user_created`):** Passwords stay isolated in `auth.users`; new sign-ups automatically provision `public.users` and primary `public.user_phones` rows.
* **Default-Deny RLS:** All `anon` table privileges are revoked, and every table enforces `(SELECT auth.uid())` policies for `authenticated` users.
* **Invoker-Scoped Views:** All user-facing views (`vw_home_summary`, `vw_user_transaction_history`, `vw_active_debts`, `vw_savings_activity`, `vw_user_profiles`) run with `security_invoker = true`, while `vw_b2b_brand_insights` is locked to admin/service roles.

---

## Project Structure

```text
trackly/
├── lib/                          # Flutter application source code (UI, state & Supabase services)
├── database/
│   ├── 00_migrate_legacy_schema.sql   # Upgrades earlier schema versions to v2.1
│   ├── 01_schema.sql                  # 11 normalized tables, constraints & performance indexes
│   ├── 02_auth_and_triggers.sql       # Auth sync trigger, ACID wallet trigger & transactional RPCs
│   ├── 03_views_and_analytics.sql     # Home, History, Debts, Savings, Analytics & B2B views
│   ├── 04_supabase_rls.sql            # Least-privilege grants, RLS policies & security_invoker views
│   ├── 05_seed_data.sql               # Default global categories & 2026–2027 holiday calendar
│   └── 06_decoy_demo_data.sql         # Idempotent presentation dataset & demo accounts
├── docs/
│   └── images/                   # Presentation & documentation visuals
├── pubspec.yaml
└── README.md
```

---

## Getting Started

### 1. Database Setup (Supabase)
Create a new project in [Supabase](https://supabase.com) and run the SQL scripts inside the **SQL Editor** in exact order:

```sql
-- Run sequentially in Supabase SQL Editor:
1. database/01_schema.sql
2. database/02_auth_and_triggers.sql
3. database/03_views_and_analytics.sql
4. database/04_supabase_rls.sql
5. database/05_seed_data.sql
6. database/06_decoy_demo_data.sql   -- Optional: loads demo accounts & sample KPIs
```

### 2. Run the Flutter App

```bash
# Clone the repository
git clone [https://github.com/](https://github.com/)<your-username>/trackly.git
cd trackly

# Install Flutter packages
flutter pub get

# Launch with your Supabase credentials
flutter run \
  --dart-define=SUPABASE_URL=[https://your-project-id.supabase.co](https://your-project-id.supabase.co) \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

> **Demo Presenter Account (if `06_decoy_demo_data.sql` is loaded):**  
> Email: `omar@trackly.app` · Password: `Trackly@1234`

---

## Team Members

* **Mohannad El-Shahiedy**
* **Mohammad Ali**
* **Amr Khaled**
* **Moaz El-Zaidy**
* **Assem Hamdy**
* **Omar Gomaa**
