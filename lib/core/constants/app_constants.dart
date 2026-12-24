const String kBaseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'https://rd.sgwa.net/api/v1/app',
);

class AppConstants {
  AppConstants._();

  static const String defaultBaseUrl = kBaseUrl;

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 60);

  static const String tokenKey = 'auth_token';
  static const String languageCodeKey = 'active_language_code';
  static const String themeModeKey = 'theme_mode';
  static const String customBaseUrlKey = 'custom_base_url';
}
