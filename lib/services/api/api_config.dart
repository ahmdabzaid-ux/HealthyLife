/// Where the backend lives, in one place.
///
/// The app talks to HealthyPlatform.WebAPI. The address is a build-time
/// setting as well as a default, so a local run can point at a development
/// server without editing code:
///
///   flutter run --dart-define=HEALTHYLIFE_API_BASE_URL=http://localhost:5080
///
/// Everything that needs a URL goes through [uri], so no screen or service
/// builds one by hand.
class ApiConfig {
  const ApiConfig({
    this.baseUrl = defaultBaseUrl,
    this.requestTimeout = const Duration(seconds: 20),
  });

  /// The deployed backend, checked live on 11 December 2026: 36 operations,
  /// JWT bearer enforced, Arabic validation messages.
  static const String defaultBaseUrl =
      'https://healthyplatform-api-mohamed-btawh9crdjbgh6cs.spaincentral-01.azurewebsites.net';

  static const String _baseUrlOverride = String.fromEnvironment(
    'HEALTHYLIFE_API_BASE_URL',
  );

  /// The configuration the app runs with.
  static const ApiConfig live = ApiConfig(
    baseUrl: _baseUrlOverride == '' ? defaultBaseUrl : _baseUrlOverride,
  );

  final String baseUrl;

  /// How long one call may take before it counts as a timeout, so a dead
  /// network does not leave a screen spinning forever.
  final Duration requestTimeout;

  /// The full URL for an API path such as `/api/Auth/login`.
  Uri uri(String path) {
    final String root = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final String tail = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$root$tail');
  }
}
