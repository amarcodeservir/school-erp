  class AppConfig {
  /// SINGLE SOURCE OF TRUTH for the backend server.
  ///
  /// Change the server for a new client in exactly ONE place — or, better, set
  /// it at build time without touching code at all:
  ///   flutter build apk --dart-define=API_ORIGIN=https://yourschool.com
  ///   flutter run        --dart-define=API_ORIGIN=https://yourschool.com
  /// The default below is used when no --dart-define is passed (local dev).
  // static const String origin = String.fromEnvironment(
  //   'API_ORIGIN',
  //   defaultValue: 'https://multischoolv2.projectworlds.com',
  // );
  static const String origin = String.fromEnvironment(
    'API_ORIGIN',
    defaultValue: 'https://erp3.aserps.co.in/',
  );

  // Everything below is DERIVED from [origin] — never edit these per client.
  /// The base URL for your API calls
  static const String baseUrl = '$origin/api/v1';

  /// The base URL for your public storage files
  static const String storageBaseUrl = origin;

  // ───────────────────────────────────────────────────────────────────────────
  // APP DISPLAY TEXT — single place to edit per client at build time.
  // (When dynamic branding is ON, the live app name comes from the backend; the
  // values below are the offline/default fallbacks shown before that loads.)
  // Edit here, or override at build: --dart-define=APP_NAME="Heritage School"
  // ───────────────────────────────────────────────────────────────────────────

  /// Brand / app name — app bar, branding fallback.
  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Parent Student',
  );

  /// Big headline on the splash screen.
  static const String splashTitle = String.fromEnvironment(
    'APP_SPLASH_TITLE',
    defaultValue: 'Parent Portal',
  );

  /// Subtitle under the logo on the login screen.
  static const String loginSubtitle = String.fromEnvironment(
    'APP_SUBTITLE',
    defaultValue: 'Parent & Student Portal',
  );

  /// "Powered by" footer on the splash screen.
  static const String poweredBy = String.fromEnvironment(
    'APP_POWERED_BY',
    defaultValue: 'Powered by ProjectWorlds',
  );

  static String getImageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    if (cleanPath.startsWith('storage/')) {
      return '$storageBaseUrl/$cleanPath';
    } else {
      return '$storageBaseUrl/storage/$cleanPath';
    }
  }
}