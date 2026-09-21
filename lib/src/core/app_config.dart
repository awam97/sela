class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'SELA_API_BASE_URL',
    defaultValue: 'https://sela-plus.ly/api/v1/',
  );
}
