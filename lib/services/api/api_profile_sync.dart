import '../profile_data_store.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// Sends the profile to `PUT /api/Profile` after it is saved on the device.
///
/// The API takes the body metrics (gender, height, target weight, activity
/// level and goal) and nothing else, so a profile that does not hold all of
/// them is left on the device. The name, phone, email and date of birth have
/// no field in `UpdateProfileDto` and stay local.
class ApiProfileSync {
  ApiProfileSync({ApiSync? sync}) : _override = sync;

  static ApiProfileSync instance = ApiProfileSync();

  final ApiSync? _override;

  /// Read on each call, so the app always uses the sync in force rather than
  /// the one that existed when this object was built.
  ApiSync get _sync => _override ?? ApiSync.instance;

  Future<void> push(ProfileData profile) async {
    final Map<String, Object>? body = profilePayload(profile);
    if (body == null) return;
    await _sync.attempt(
      'profile.update',
      (ApiClient client) =>
          client.put(ApiRoutes.profile, body: body, authenticated: true),
    );
  }

  /// The body `UpdateProfileDto` accepts, or null when the profile cannot fill
  /// it or a value is outside the range the API documents.
  ///
  /// The API's enums carry numbers only in the Swagger document, with no names.
  /// The app's values are mapped in their natural order; the backend team
  /// should confirm the direction, especially the five activity levels.
  static Map<String, Object>? profilePayload(ProfileData profile) {
    final int? gender = genderValue(profile.gender);
    final int? activity = activityValue(profile.activityLevel);
    final int? goal = goalValue(profile.goal);
    final double? height = profile.heightCm;
    final double? target = profile.targetWeightKg;
    if (gender == null || activity == null || goal == null) return null;
    if (height == null || height < 50 || height > 250) return null;
    if (target == null || target < 20 || target > 300) return null;

    final double? current = profile.currentWeightKg;
    return <String, Object>{
      'gender': gender,
      'heightCm': height,
      'targetWeightKg': target,
      'activityLevel': activity,
      'goal': goal,
      if (current != null && current >= 20 && current <= 300)
        'currentWeightKg': current,
    };
  }

  /// `male` 1, `female` 2.
  static int? genderValue(String? gender) => switch (gender) {
    'male' => 1,
    'female' => 2,
    _ => null,
  };

  /// The API's five levels, confirmed by the backend team on 12 December 2026:
  /// 1 Sedentary, 2 LightlyActive, 3 ModeratelyActive, 4 VeryActive,
  /// 5 ExtraActive. The app offers three, so they sit where its own activity
  /// factors (1.375, 1.55, 1.725) belong: low 1, moderate 3, high 4. The
  /// backend pinned low and high; moderate is the middle level by name.
  static int? activityValue(String? level) => switch (level) {
    'low' => 1,
    'moderate' => 3,
    'high' => 4,
    _ => null,
  };

  /// `lose` 1, `maintain` 2, `gain` 3.
  static int? goalValue(String? goal) => switch (goal) {
    'lose' => 1,
    'maintain' => 2,
    'gain' => 3,
    _ => null,
  };
}
