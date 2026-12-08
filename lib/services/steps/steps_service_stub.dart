import 'steps_service.dart';

/// Used where the phone's health store does not exist (web, desktop builds).
class UnsupportedStepsService implements StepsService {
  const UnsupportedStepsService();

  @override
  Future<StepsAvailability> availability() async =>
      StepsAvailability.unsupported;

  @override
  Future<StepsPermission> checkPermission() async => StepsPermission.unknown;

  @override
  Future<StepsPermission> requestPermission() async => StepsPermission.unknown;

  @override
  Future<int?> readTodaySteps() async => null;

  @override
  Future<void> openSettings() async {}
}

StepsService createStepsService() => const UnsupportedStepsService();
