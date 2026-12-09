import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/steps/fake_steps_service.dart';
import 'package:healthylife/services/steps/steps_controller.dart';
import 'package:healthylife/services/steps/steps_service.dart';
import 'package:healthylife/services/steps/steps_snapshot.dart';
import 'package:healthylife/services/steps/steps_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  StepsController controller(FakeStepsService service) =>
      StepsController(service: service, store: StepsStore());

  test('a device without a health store shows the unsupported state', () async {
    final FakeStepsService service = FakeStepsService(
      availabilityAnswer: StepsAvailability.unsupported,
    );
    final StepsController steps = controller(service);

    await steps.load(askPermission: true);

    expect(steps.snapshot.state, StepsCardState.unsupported);
    expect(service.requestCount, 0);
  });

  test('a refused permission shows the denied state', () async {
    final FakeStepsService service = FakeStepsService(
      permission: StepsPermission.denied,
      steps: 4000,
    );
    final StepsController steps = controller(service);

    await steps.load(askPermission: true);

    expect(steps.snapshot.state, StepsCardState.denied);
    expect(service.requestCount, 1);
  });

  test(
    'a granted permission with no readings yet shows the empty state',
    () async {
      final FakeStepsService service = FakeStepsService(steps: null);
      final StepsController steps = controller(service);

      await steps.load(askPermission: true);

      expect(steps.snapshot.state, StepsCardState.noData);
    },
  );

  test('today steps are read, shown and saved', () async {
    final FakeStepsService service = FakeStepsService(steps: 7432);
    final StepsController steps = controller(service);

    await steps.load(askPermission: true);

    expect(steps.snapshot.state, StepsCardState.data);
    expect(steps.snapshot.steps, 7432);
    expect(steps.snapshot.goal, StepsSnapshot.defaultGoal);
    expect(steps.snapshot.progress, closeTo(0.7432, 0.0001));

    final int? saved = await StepsStore().todaySteps(DateTime.now());
    expect(saved, 7432);
  });

  test('a count saved earlier today survives an empty reading', () async {
    final FakeStepsService service = FakeStepsService(steps: 5210);
    final StepsController steps = controller(service);
    await steps.load(askPermission: true);

    service.steps = null;
    await steps.load();

    expect(steps.snapshot.state, StepsCardState.data);
    expect(steps.snapshot.steps, 5210);
  });

  test('yesterday count is not shown as today', () async {
    final StepsStore store = StepsStore();
    await store.saveTodaySteps(
      DateTime.now().subtract(const Duration(days: 1)),
      9000,
    );

    final FakeStepsService service = FakeStepsService(steps: null);
    final StepsController steps = StepsController(
      service: service,
      store: store,
    );

    await steps.load(askPermission: true);

    expect(steps.snapshot.state, StepsCardState.noData);
  });

  test('a saved goal is used for the ring', () async {
    final StepsStore store = StepsStore();
    await store.setGoal(8000);

    final FakeStepsService service = FakeStepsService(steps: 4000);
    final StepsController steps = StepsController(
      service: service,
      store: store,
    );

    await steps.load(askPermission: true);

    expect(steps.snapshot.goal, 8000);
    expect(steps.snapshot.progress, closeTo(0.5, 0.0001));
  });

  test('the first load asks for permission, later loads only check', () async {
    final FakeStepsService service = FakeStepsService(steps: 100);
    final StepsController steps = controller(service);

    await steps.load(askPermission: true);
    await steps.load();

    expect(service.requestCount, 1);
    expect(steps.snapshot.state, StepsCardState.data);
  });
}
