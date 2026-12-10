import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:healthylife/services/steps/steps_service.dart';
import 'package:healthylife/services/steps/steps_service_factory.dart';
import 'package:healthylife/services/steps/steps_service_health.dart' as device;
import 'package:healthylife/services/steps/steps_service_stub.dart' as stub;

/// Stands in for the phone's health store so the service can be driven
/// through every answer the system gives, including the ones that fail.
class _FakeHealth extends Health {
  int configureCount = 0;
  Object? configureError;
  Object? permissionError;
  Object? stepsError;

  bool? permissionsAnswer;
  bool authorizationAnswer = true;
  int stepsAnswer = 0;

  int stepsCalls = 0;
  DateTime? askedStart;
  DateTime? askedEnd;
  int installCalls = 0;
  bool healthConnectAvailable = true;

  @override
  Future<void> configure() async {
    configureCount += 1;
    if (configureError != null) throw configureError!;
  }

  @override
  Future<bool?> hasPermissions(
    List<HealthDataType> types, {
    List<HealthDataAccess>? permissions,
  }) async {
    if (permissionError != null) throw permissionError!;
    return permissionsAnswer;
  }

  @override
  Future<bool> requestAuthorization(
    List<HealthDataType> types, {
    List<HealthDataAccess>? permissions,
  }) async {
    if (permissionError != null) throw permissionError!;
    return authorizationAnswer;
  }

  @override
  Future<int> getTotalStepsInInterval(
    DateTime startTime,
    DateTime endTime, {
    bool includeManualEntry = true,
  }) async {
    stepsCalls += 1;
    askedStart = startTime;
    askedEnd = endTime;
    if (stepsError != null) throw stepsError!;
    return stepsAnswer;
  }

  @override
  Future<bool> isHealthConnectAvailable() async => healthConnectAvailable;

  @override
  Future<void> installHealthConnect() async => installCalls += 1;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UnsupportedStepsService', () {
    test('reports a device with no health store and never asks for anything', () async {
      const StepsService service = stub.UnsupportedStepsService();

      expect(await service.availability(), StepsAvailability.unsupported);
      expect(await service.checkPermission(), StepsPermission.unknown);
      expect(await service.requestPermission(), StepsPermission.unknown);
      expect(await service.readTodaySteps(), isNull);
      await service.openSettings();
    });

    test('the stub factory returns that service', () async {
      final StepsService service = stub.createStepsService();

      expect(service, isA<stub.UnsupportedStepsService>());
      expect(await service.availability(), StepsAvailability.unsupported);
    });
  });

  test('the platform factory picks the health service on a device build', () {
    expect(createStepsService(), isA<device.HealthStepsService>());
  });

  group('HealthStepsService', () {
    late _FakeHealth health;
    late device.HealthStepsService service;

    setUp(() {
      health = _FakeHealth();
      service = device.HealthStepsService(health: health);
    });

    test('a platform without HealthKit or Health Connect is unsupported', () async {
      // The test host is neither Android nor iOS, which is the desktop case.
      expect(await service.availability(), StepsAvailability.unsupported);
    });

    test('configure runs once however many calls are made', () async {
      await service.availability();
      await service.checkPermission();
      await service.readTodaySteps();
      await service.openSettings();

      expect(health.configureCount, 1);
    });

    test('a granted permission reads as granted', () async {
      health.permissionsAnswer = true;
      expect(await service.checkPermission(), StepsPermission.granted);
    });

    test('a refused permission reads as denied', () async {
      health.permissionsAnswer = false;
      expect(await service.checkPermission(), StepsPermission.denied);
    });

    test('no answer from the system reads as unknown', () async {
      health.permissionsAnswer = null;
      expect(await service.checkPermission(), StepsPermission.unknown);
    });

    test('asking the user returns their answer', () async {
      health.authorizationAnswer = true;
      expect(await service.requestPermission(), StepsPermission.granted);

      health.authorizationAnswer = false;
      expect(await service.requestPermission(), StepsPermission.denied);
    });

    test('today means from local midnight until now', () async {
      health.stepsAnswer = 4321;

      expect(await service.readTodaySteps(), 4321);

      final DateTime now = DateTime.now();
      expect(health.askedStart, DateTime(now.year, now.month, now.day));
      expect(health.askedEnd!.isBefore(health.askedStart!), isFalse);
    });

    test('no steps yet is null, never zero', () async {
      health.stepsAnswer = 0;
      expect(await service.readTodaySteps(), isNull);

      health.stepsAnswer = -5;
      expect(await service.readTodaySteps(), isNull);
    });

    test('a failing health store degrades instead of crashing', () async {
      health.configureError = StateError('no health store');

      expect(await service.availability(), StepsAvailability.unsupported);
      expect(await service.checkPermission(), StepsPermission.unknown);
      expect(await service.requestPermission(), StepsPermission.denied);
      expect(await service.readTodaySteps(), isNull);
      await service.openSettings();
    });

    test('a failing read after a good configure also degrades', () async {
      health.stepsError = StateError('read failed');
      health.permissionError = StateError('permission failed');

      expect(await service.readTodaySteps(), isNull);
      expect(await service.checkPermission(), StepsPermission.unknown);
      expect(await service.requestPermission(), StepsPermission.denied);
    });

    test('opening settings is best effort and never throws', () async {
      await service.openSettings();
      expect(health.configureCount, 1);
    });
  });
}
