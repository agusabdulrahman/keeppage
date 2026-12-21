/// Build-time configuration, passed with
/// `flutter run --dart-define-from-file=config/supabase.json`.
///
/// Without it the app runs offline on sample data (used by tests and CI).
abstract final class Env {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Publishable key (`sb_publishable_...`). Safe in the client: every table
  /// is protected by RLS. Never put the service_role / secret key here.
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Google OAuth Web client ID (public). Used later by the Google Picker.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
