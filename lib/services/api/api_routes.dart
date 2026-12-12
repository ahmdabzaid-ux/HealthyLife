/// The API paths, spelled exactly as the Swagger document lists them
/// (OpenAPI 3.0.1, HealthyPlatform.WebAPI, 36 operations).
///
/// A resource that is not listed here has no endpoint yet. The local store
/// keeps serving those features, and the gap is reported rather than guessed
/// at.
abstract final class ApiRoutes {
  // Auth
  static const String register = '/api/Auth/register';
  static const String verifyRegistrationOtp =
      '/api/Auth/verify-registration-otp';
  static const String resendRegistrationOtp =
      '/api/Auth/resend-registration-otp';
  static const String login = '/api/Auth/login';
  static const String googleLogin = '/api/Auth/google-login';
  static const String forgotPassword = '/api/Auth/forgot-password';
  static const String verifyOtp = '/api/Auth/verify-otp';
  static const String resetPassword = '/api/Auth/reset-password';

  // Cardio is written per session only: POST /api/Cardio creates one,
  // PUT/DELETE /api/Cardio/{id} replace and remove one. The day total below is
  // read-only for us; nothing writes it, so a session is never counted twice.
  static const String cardio = '/api/Cardio';
  static const String cardioToday = '/api/Cardio/today';
  static const String cardioWeekly = '/api/Cardio/weekly';
  static const String cardioHistory = '/api/Cardio/history';
  static String cardioSession(int id) => '/api/Cardio/$id';

  // Water
  static const String waterToday = '/api/Water/today';
  static const String water = '/api/Water';
  static const String waterWeekly = '/api/Water/weekly';
  static String waterEntry(int id) => '/api/Water/$id';

  // Sleep
  static const String sleep = '/api/Sleep';
  static const String sleepLatest = '/api/Sleep/latest';
  static const String sleepSummary = '/api/Sleep/summary';
  static const String sleepWeekly = '/api/Sleep/weekly';
  static String sleepEntry(int id) => '/api/Sleep/$id';

  // Profile and weight
  static const String profile = '/api/Profile';
  static const String weight = '/api/weight';

  // Nutrition and the rest of the platform
  static const String dashboard = '/api/Dashboard';
  static const String foodSearch = '/api/FoodSearch/foods';

  /// The logged food entries: name, grams, calories, meal and date.
  static const String foodLog = '/api/food-log';
  static const String nutritionMealPlan = '/api/nutrition/meal-plan';
  static const String nutritionMealPlanGenerate =
      '/api/nutrition/meal-plan/generate';
  static const String nutritionTodaySummary = '/api/nutrition/today-summary';
  static const String nutritionWeekly = '/api/nutrition/weekly';
  static String nutritionMealPlanItem(int id) =>
      '/api/nutrition/meal-plan/items/$id/eaten';
  static const String notifications = '/api/Notifications';
  static const String notificationsUnreadCount =
      '/api/Notifications/unread-count';
  static String notificationRead(int id) => '/api/Notifications/$id/read';
  static const String weatherForecast = '/WeatherForecast';
}
