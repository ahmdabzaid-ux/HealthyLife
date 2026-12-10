import 'package:healthylife/services/steps/steps_service.dart';

/// A steps service for tests and design previews: no phone, no permissions.
class FakeStepsService implements StepsService {
  FakeStepsService({
    this.availabilityAnswer = StepsAvailability.available,
    this.permission = StepsPermission.granted,
    this.steps,
  });

  final StepsAvailability availabilityAnswer;
  StepsPermission permission;

  /// Null means the system has no data for today.
  int? steps;

  /// Set when the fake should behave as if the system sheet was shown.
  int requestCount = 0;
  int settingsOpened = 0;

  @override
  Future<StepsAvailability> availability() async => availabilityAnswer;

  @override
  Future<StepsPermission> checkPermission() async => permission;

  @override
  Future<StepsPermission> requestPermission() async {
    requestCount += 1;
    return permission;
  }

  @override
  Future<int?> readTodaySteps() async => steps;

  @override
  Future<void> openSettings() async => settingsOpened += 1;
}
