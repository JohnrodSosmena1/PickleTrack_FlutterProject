/// Supabase Configuration for PickleTrack.
///
/// You can supply your Supabase project credentials in one of two ways:
///
/// 1. **Directly in this file** (convenient for local development):
///    Replace the default strings below with your actual Project URL and Anon Key.
///
/// 2. **Via compile-time environment variables (`--dart-define`)**:
///    ```bash
///    flutter run -d chrome \
///      --dart-define=SUPABASE_URL=https://your-project-id.supabase.co \
///      --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
///    ```
///
/// If valid credentials are not provided, PickleTrack automatically runs in
/// **Local Demo Mode** with pre-seeded data so you can test features immediately.
class SupabaseConfig {
  /// Your Supabase Project URL.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://qubetzfuwagmrqkdwkcp.supabase.co',
  );

  /// Your Supabase Public Anonymous API Key (anon public key).
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InF1YmV0emZ1d2FnbXJxa2R3a2NwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTQyMDAyNTksImV4cCI6MjEwOTc3NjI1OX0.Tm3k_GRblN5UBG6f8FegEMlRSR0NL6MfM-rGaCgmJjo',
  );

  /// Checks if the configured Supabase credentials are valid live values
  /// (not the default placeholders).
  static bool get isConfigured {
    final hasValidUrl = supabaseUrl.isNotEmpty &&
        supabaseUrl.startsWith('https://') &&
        !supabaseUrl.contains('placeholder') &&
        !supabaseUrl.contains('xyzcompany');

    final hasValidKey = supabaseAnonKey.isNotEmpty &&
        !supabaseAnonKey.contains('placeholder') &&
        supabaseAnonKey.length > 20;

    return hasValidUrl && hasValidKey;
  }
}
