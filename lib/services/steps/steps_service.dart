/// Whether this device can give the app step counts at all.
enum StepsAvailability { available, unsupported }

/// What the user has decided about the health permission.
enum StepsPermission { granted, denied, unknown }

/// The one door to the phone's step data.
///
/// The screens only ever talk to this interface, so widget tests and the design
/// previews run on a fake without a phone.
abstract class StepsService {
  /// Whether HealthKit or Health Connect exists on this device.
  Future<StepsAvailability> availability();

  /// The current answer without asking the user anything.
  Future<StepsPermission> checkPermission();

  /// Asks the system for read access to steps. The system only shows its own
  /// sheet the first time; afterwards this returns the stored answer.
  Future<StepsPermission> requestPermission();

  /// Steps walked since local midnight. Null when the system has no data yet.
  Future<int?> readTodaySteps();

  /// Opens this app's page in the system settings so a refused permission can
  /// be changed.
  Future<void> openSettings();
}
