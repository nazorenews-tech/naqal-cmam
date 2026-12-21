class AppConfig {
  /// Backend API URL passed at build time via:
  /// flutter build apk --dart-define=AURA_API_BASE_URL=https://api.yourdomain.com
  /// Zero provider API keys are ever stored in the mobile app.
  static const String apiBaseUrl = String.fromEnvironment(
    'AURA_API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const String clientApiKey = String.fromEnvironment(
    'AURA_CLIENT_API_KEY',
    defaultValue: '',
  );
}
