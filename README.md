# Trackly 💰

**Trackly** is a personal finance management mobile application built with Flutter and Supabase. It helps users track their income and expenses, manage savings, monitor debts, and understand their spending habits through financial analytics.

## ✨ Features

- **Dashboard:** View your available balance, savings, weekly expenses, upcoming dues, and recent transactions.
- **Income & Expenses:** Record and organize financial transactions.
- **Transaction History:** Browse and filter your previous transactions.
- **Savings Management:** Add money to savings, withdraw funds, and track savings activity.
- **Debt Management:** Track borrowed and lent money, manage due dates, and record repayments.
- **Person-to-Person Transactions:** Record transactions involving other Trackly users or external contacts.
- **Financial Analytics:** Explore weekly, monthly, and all-time financial statistics.
- **Spending Insights:** Analyze expenses by category and compare spending across normal days, weekends, and holidays.
- **Custom Categories:** Create and manage your own transaction categories.
- **User Profiles:** Manage personal information and contact details.

## 🛠️ Tech Stack

| Technology | Purpose |
|---|---|
| Flutter | Mobile application development |
| Dart | Programming language |
| Supabase | Backend and authentication |
| PostgreSQL | Database management |
| SQL / PLpgSQL | Database functions, triggers, and business logic |
| SharedPreferences | Local data persistence |

## 📁 Project Structure

```text
Trackly/
│
├── android/                 # Android platform files
├── ios/                     # iOS platform files
│
├── assets/
│   └── icons/               # Application icons
│
├── databasev2.1/            # Database setup and migrations
│   ├── 00_migrate_legacy_schema.sql
│   ├── 01_schema.sql
│   ├── 02_auth_and_triggers.sql
│   ├── 03_views_and_analytics.sql
│   ├── 04_rls_and_seed.sql
│   └── 05_seed_data.sql
│
├── lib/
│   ├── models/              # Data models
│   ├── screens/             # Application screens
│   │   ├── analytics/
│   │   ├── auth/
│   │   ├── dashboard/
│   │   ├── profile/
│   │   └── transaction/
│   │
│   ├── services/            # Authentication and database services
│   ├── utils/               # Helper functions and utilities
│   └── main.dart            # Application entry point
│
├── test/                    # Application tests
│
├── pubspec.yaml             # Dependencies and project configuration
├── README.md
└── LICENSE
```

## 🚀 Getting Started

Follow these steps to run Trackly locally.

### 1. Prerequisites

Make sure you have installed:

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- [Dart SDK](https://dart.dev/get-dart)
- [Android Studio](https://developer.android.com/studio) or [Visual Studio Code](https://code.visualstudio.com/)
- A [Supabase](https://supabase.com/) account

### 2. Clone the Repository

```bash
git clone https://github.com/mohamed-ali087/Trackly.git

cd Trackly
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Configure Supabase

Create a new project on [Supabase](https://supabase.com/).

Once your project is ready:

1. Open your Supabase Dashboard.
2. Go to **Project Settings → API Keys**.
3. Copy your Project URL.
4. Copy your Publishable Key (or legacy anon key).

### 5. Set Up the Database

Open the **SQL Editor** in your Supabase Dashboard.

For a new database, execute the SQL files inside `databasev2.1/` in the following order:

| Order | File |
|---|---|
| 1 | `01_schema.sql` |
| 2 | `02_auth_and_triggers.sql` |
| 3 | `03_views_and_analytics.sql` |
| 4 | `04_rls_and_seed.sql` |
| 5 | `05_seed_data.sql` |

**Important:** If you are upgrading an existing Trackly database from the previous schema, do not run the new schema file again. Start with `00_migrate_legacy_schema.sql`, then follow the migration instructions in the setup guide.

For more details, see [`trackly_setup_integration_guide.md`](trackly_setup_integration_guide.md).

### 6. Configure Environment Variables

Trackly supports Supabase configuration through Dart environment declarations.

Run the application using your own Supabase credentials:

```bash
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

**Security Note:**
- Only use your Supabase Publishable Key or legacy anon key in the mobile application.
- Never expose your Supabase `service_role` or secret key in client-side code.
- Keep Row Level Security (RLS) enabled and review database permissions before production deployment.

### 7. Run the Application

```bash
flutter run
```

You can also run the application directly from Android Studio or VS Code using a connected device or emulator.

## 🗄️ Database Overview

Trackly uses PostgreSQL through Supabase to manage its financial data.

The database includes:

- User profiles and contact information.
- Financial transactions and transaction items.
- Income and expense categories.
- Savings activities.
- Debt records and repayments.
- Merchants, brands, and products.
- Public holidays used in spending analytics.

The database also uses:

- **Triggers** to maintain financial balances and enforce transaction rules.
- **Stored Functions (RPCs)** to handle important financial operations.
- **Views** to simplify data retrieval for application screens.
- **Row Level Security (RLS)** to control access to user data.

## 🧪 Testing

Run the available Flutter tests using:

```bash
flutter test
```

To check the project for static analysis issues:

```bash
flutter analyze
```

## 📄 License

This project is licensed under the [MIT License](LICENSE).
