/// App metadata shown in Settings > About.
///
/// Keep [appVersion] in step with the version in pubspec.yaml. When the app is
/// published this should come from the store metadata instead.
class AppInfo {
  AppInfo._();

  static const String name = 'HealthyLife';
  static const String version = '1.0.0 (1)';
  static const String descriptionEn =
      'HealthyLife helps you follow your workouts, water, sleep and nutrition '
      'in one place.';
  static const String descriptionAr =
      'HealthyLife يساعدك على متابعة التمارين والمياه والنوم والتغذية في مكان واحد.';
}
