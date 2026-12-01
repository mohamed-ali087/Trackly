# trackly

Trackly Flutter application with Supabase Auth and PostgreSQL.

## Supabase configuration

Initialize the Flutter app with compile-time environment values:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your_publishable_anon_key \
  --dart-define=SUPABASE_RESET_REDIRECT_URL=https://your-app.example/reset-password
```

Do not use a Supabase service-role key in the app. The app accesses its own
Supabase PostgreSQL tables through the authenticated SDK client and RLS. It
does not support external PostgreSQL connection credentials; such credentials
must never be placed in Flutter or ordinary local storage.

Apply SQL files to Supabase in numerical order. `07_supabase_auth_profile.sql`
creates authenticated profiles, username login lookup, and account deletion
through database functions. Configure the password recovery redirect URL in
Supabase Auth settings to match `SUPABASE_RESET_REDIRECT_URL`.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
