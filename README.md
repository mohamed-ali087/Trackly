# trackly

Trackly Flutter application with Supabase Auth and PostgreSQL.

## Supabase setup

The app initializes Supabase before showing its login screen. Project settings
are in `lib/services/supabase_config.dart`; they can be overridden at build
time with `SUPABASE_URL` and `SUPABASE_ANON_KEY` dart-defines. Use only a
Supabase publishable/anon key in the app, never a service-role key.

For a new Supabase project, run the SQL files in `databasev2.1/` in order
(`01` through `05`). For an existing installation, do not rerun `01_schema.sql`
or drop the schema. Run `00_migrate_legacy_schema.sql` first, then
`02_auth_and_triggers.sql`, `03_views_and_analytics.sql`, and
`04_rls_and_seed.sql` in that order. Run `05_seed_data.sql` if the default
categories or holiday data are missing.

The signup trigger creates each profile in `public.users` and its optional
phone row. The app checks username availability through
`fn_is_username_available` before signup. Users sign in with their email and
password; usernames are profile identifiers, not login credentials. A new or
signed-out user is routed to login, while a restored Supabase session opens the
dashboard.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
