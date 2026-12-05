# trackly

Trackly Flutter application with Supabase Auth and PostgreSQL.

## Supabase setup

The app initializes Supabase before showing its login screen. Project settings
are in `lib/services/supabase_config.dart`; they can be overridden at build
time with `SUPABASE_URL` and `SUPABASE_ANON_KEY` dart-defines. Use only a
Supabase publishable/anon key in the app, never a service-role key.

Before using signup or username login, deploy the SQL files in `databasev2.1/`
to the Supabase SQL Editor in numbered order (`01` through `05`). These scripts
create the profile trigger and the RPCs called by the app. A new or signed-out
user is routed to login, while a restored Supabase session opens the dashboard.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
