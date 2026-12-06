/// The HTTP surface agreed with the team, in one place.
///
/// Nothing in this file is called yet. The app still runs entirely on the local
/// implementations: [AuthService.instance] is `LocalAuthService`, and water,
/// sleep, nutrition and workout history each use their `Local*` repository. The
/// routes below are the contract those classes stand in for, so a remote
/// implementation can be written without reading any other file.
///
/// Base addresses come from the build, never from source:
///
/// ```
/// flutter build apk \
///   --dart-define=HEALTHYLIFE_API_BASE_URL=https://api.example.com \
///   --dart-define=HEALTHYLIFE_AI_BASE_URL=https://ai.example.com
/// ```
///
/// When the addresses are empty the remote implementations must refuse to
/// start rather than fall back to a guessed host.
class ApiRoutes {
  ApiRoutes._();

  /// Main backend (accounts, profile, logs, meal plans).
  static const String baseUrl = String.fromEnvironment(
    'HEALTHYLIFE_API_BASE_URL',
  );

  /// FastAPI service for the AI predictions.
  static const String aiBaseUrl = String.fromEnvironment(
    'HEALTHYLIFE_AI_BASE_URL',
  );

  // ---------------------------------------------------------------------------
  // Auth - see AuthService in `services/auth_service.dart`
  // ---------------------------------------------------------------------------

  /// `POST /auth/register`
  /// Body: `{firstName, lastName, email, phoneNumber, dateOfBirth, password}`
  /// Response: `{account, accessToken, refreshToken}` (access token is a JWT).
  static const String register = '/auth/register';

  /// `POST /auth/login`
  /// Body: `{email, password}`
  /// Response: `{account, accessToken, refreshToken}`; `accessToken` is a JWT
  /// sent as `Authorization: Bearer <token>` on every other call.
  static const String login = '/auth/login';

  /// `POST /auth/forgot-password`
  /// Body: `{email}`. Response: `202` once the code has been sent.
  static const String forgotPassword = '/auth/forgot-password';

  /// `POST /auth/verify-otp`
  /// Body: `{email, code}`. Response: `{resetToken}`.
  static const String verifyOtp = '/auth/verify-otp';

  /// `POST /auth/reset-password`
  /// Body: `{resetToken, newPassword}`. Response: `204`.
  static const String resetPassword = '/auth/reset-password';

  /// `POST /auth/sign-out` (authenticated). Response: `204`.
  static const String signOut = '/auth/sign-out';

  /// `POST /auth/password` (authenticated): `{currentPassword, newPassword}`.
  static const String changePassword = '/auth/password';

  /// `DELETE /auth/account` (authenticated). Response: `204`.
  static const String deleteAccount = '/auth/account';

  // ---------------------------------------------------------------------------
  // Profile - see ProfileDataStore in `services/profile_data_store.dart`
  // ---------------------------------------------------------------------------

  /// `GET /profile` -> `{fullName, phoneNumber, emailAddress, dateOfBirth,
  /// gender, heightCm, currentWeightKg, targetWeightKg, activityLevel, goal}`
  static const String profile = '/profile';

  /// `PUT /profile` with the same body as `GET`.
  static const String updateProfile = '/profile';

  /// `GET /profile/weight` -> `[{recordedAt, weightKg}]` (weight history).
  static const String weightHistory = '/profile/weight';

  /// `POST /profile/weight` with `{weightKg, recordedAt}`.
  static const String addWeight = '/profile/weight';

  // ---------------------------------------------------------------------------
  // Sleep - see SleepRepository in `services/sleep_repository.dart`
  // ---------------------------------------------------------------------------

  /// `GET /sleep/today` -> the sleep records whose wake-up falls on today.
  static const String sleepToday = '/sleep/today';

  /// `GET /sleep/weekly` -> the last seven days of records.
  static const String sleepWeekly = '/sleep/weekly';

  /// `POST /sleep` with `{startAt, wakeUpAt, quality, notes}`.
  static const String sleepCreate = '/sleep';

  /// `DELETE /sleep/{id}`.
  static String sleepDelete(String id) => '/sleep/$id';

  // ---------------------------------------------------------------------------
  // Cardio - see WorkoutHistoryRepository in
  // `services/workout_history_repository.dart` (cardio sessions are workout
  // sessions of a cardio activity).
  // ---------------------------------------------------------------------------

  /// `GET /cardio/today`.
  static const String cardioToday = '/cardio/today';

  /// `GET /cardio/weekly`.
  static const String cardioWeekly = '/cardio/weekly';

  /// `POST /cardio` with `{activityId, startedAt, finishedAt, minutes,
  /// calories, notes}`.
  static const String cardioCreate = '/cardio';

  /// `DELETE /cardio/{id}`.
  static String cardioDelete(String id) => '/cardio/$id';

  // ---------------------------------------------------------------------------
  // Water - see WaterRepository in `services/water_repository.dart`
  // ---------------------------------------------------------------------------

  /// `GET /water/today` -> `{consumedMl, goalMl, entries}`.
  static const String waterToday = '/water/today';

  /// `GET /water/weekly` -> the last seven days.
  static const String waterWeekly = '/water/weekly';

  /// `POST /water` with `{amountMl, dateTime}`.
  static const String waterCreate = '/water';

  /// `DELETE /water/{id}`.
  static String waterDelete(String id) => '/water/$id';

  // ---------------------------------------------------------------------------
  // Food catalogue - see NutritionRepository in
  // `services/nutrition_repository.dart`
  // ---------------------------------------------------------------------------

  /// `GET /foodsearch?query=...` -> `[{id, name, nutrientsPer100g, servings}]`.
  static const String foodSearch = '/foodsearch';

  /// `GET /foods/{id}` -> one food.
  static String food(String id) => '/foods/$id';

  // ---------------------------------------------------------------------------
  // Nutrition - see NutritionRepository in `services/nutrition_repository.dart`
  // ---------------------------------------------------------------------------

  /// `POST /nutrition/meal-plan/generate` with the day's targets.
  static const String generateMealPlan = '/nutrition/meal-plan/generate';

  /// `GET /nutrition/meal-plan` -> the current plan for the signed-in user.
  static const String mealPlan = '/nutrition/meal-plan';

  /// `PUT /nutrition/meal-plan/items/{id}/eaten` with `{eaten}`.
  static String mealPlanItemEaten(String id) =>
      '/nutrition/meal-plan/items/$id/eaten';

  // ---------------------------------------------------------------------------
  // Notifications - see ReminderScheduler in
  // `services/reminders/reminder_scheduler.dart`
  // ---------------------------------------------------------------------------

  /// SignalR hub. The client connects with the JWT, listens for the server's
  /// reminder events and hands them to the scheduler. The hub path is the one
  /// the backend exposes; nothing in the app connects to it yet.
  static const String notificationHub = '/hubs/notifications';

  // ---------------------------------------------------------------------------
  // AI (FastAPI) - see WaterRepository.predictGoalMl and
  // NutritionRepository.predictFoodFromImage
  // ---------------------------------------------------------------------------

  /// `POST {aiBaseUrl}/water/predict`
  /// Body: `{age_years, weight_kg}`
  /// Response: `{goal_ml}`.
  static const String aiWaterPredict = '/water/predict';

  /// `POST {aiBaseUrl}/food/predict` as `multipart/form-data`:
  /// `image` (file), `portion_multiplier` (0.25 - 4), optional
  /// `dish_id_override`.
  /// Response: `{dish, confidence, grams, calories}`.
  static const String aiFoodPredict = '/food/predict';
}
