class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://krgcgttdihlvevyfinay.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_gGZog9AFQTJWSPzlZbYk-g_v00fugnC',
  );

  static const String resetRedirectUrl = String.fromEnvironment(
    'SUPABASE_RESET_REDIRECT_URL',
  );
}
