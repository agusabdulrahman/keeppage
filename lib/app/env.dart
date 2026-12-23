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

  /// Browser API key, restricted to the Google Picker API and the web origin.
  static const String googleApiKey = String.fromEnvironment('GOOGLE_API_KEY');

  /// Google Cloud project number, the prefix of the OAuth client ID. The
  /// Picker needs it so picked files are granted to this app (drive.file).
  static String get googleAppId => googleWebClientId.split('-').first;

  static bool get hasDrivePicker =>
      googleApiKey.isNotEmpty && googleWebClientId.isNotEmpty;

  /// RevenueCat public SDK key (`goog_...` for Android). A `test_...` key is the
  /// Test Store and must not ship in a release build.
  static const String revenueCatApiKey = String.fromEnvironment(
    'REVENUECAT_API_KEY',
  );

  static bool get hasRevenueCat => revenueCatApiKey.isNotEmpty;

  /// Off until the app is on the Play Store: no Pro rows, no free limits, and
  /// RevenueCat is never configured. Turn on with `"ENABLE_SUBSCRIPTIONS": true`
  /// in the config file, together with the `goog_...` key.
  static const bool subscriptionsEnabled = bool.fromEnvironment(
    'ENABLE_SUBSCRIPTIONS',
  );

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
