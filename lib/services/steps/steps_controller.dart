import 'package:flutter/foundation.dart';

import 'steps_service.dart';
import 'steps_snapshot.dart';
import 'steps_store.dart';

/// Owns the steps card state: asks the system, reads the count, keeps today's
/// number on the device and tells the screen when something changed.
class StepsController extends ChangeNotifier {
  StepsController({
    required StepsService service,
    StepsStore? store,
    DateTime Function()? clock,
    // A named parameter cannot be private, so the field is assigned here.
    // ignore: prefer_initializing_formals
  }) : _service = service,
       _store = store ?? StepsStore(),
       _clock = clock ?? DateTime.now;

  final StepsService _service;
  final StepsStore _store;
  final DateTime Function() _clock;

  StepsSnapshot _snapshot = const StepsSnapshot.loading();
  StepsSnapshot get snapshot => _snapshot;

  bool _busy = false;

  /// Reads the card state.
  ///
  /// [askPermission] is true the first time the screen opens and when the user
  /// taps the card: the system then shows its own permission sheet.
  Future<void> load({bool askPermission = false}) async {
    if (_busy) return;
    _busy = true;
    try {
      final int goal = await _store.goal();
      final StepsAvailability availability = await _service.availability();
      if (availability == StepsAvailability.unsupported) {
        _set(StepsSnapshot(state: StepsCardState.unsupported, goal: goal));
        return;
      }

      final StepsPermission permission = askPermission
          ? await _service.requestPermission()
          : await _service.checkPermission();
      if (permission == StepsPermission.denied) {
        _set(StepsSnapshot(state: StepsCardState.denied, goal: goal));
        return;
      }
      if (permission == StepsPermission.unknown) {
        // Never asked yet: the card invites the user to tap it.
        _set(StepsSnapshot(state: StepsCardState.noData, goal: goal));
        return;
      }

      final DateTime now = _clock();
      final int? steps = await _service.readTodaySteps();
      if (steps != null) {
        await _store.saveTodaySteps(now, steps);
        _set(
          StepsSnapshot(
            state: StepsCardState.data,
            steps: steps,
            goal: goal,
            updatedAt: now,
          ),
        );
        return;
      }

      // The system has nothing for today yet; a count saved earlier today is
      // still the truth for this card.
      final int? cached = await _store.todaySteps(now);
      _set(
        cached == null
            ? StepsSnapshot(state: StepsCardState.noData, goal: goal)
            : StepsSnapshot(
                state: StepsCardState.data,
                steps: cached,
                goal: goal,
                updatedAt: now,
              ),
      );
    } finally {
      _busy = false;
    }
  }

  /// Asks the system for the permission and reloads the card.
  Future<void> requestAccess() => load(askPermission: true);

  /// Opens the system settings page for this app.
  Future<void> openSettings() => _service.openSettings();

  void _set(StepsSnapshot next) {
    _snapshot = next;
    notifyListeners();
  }
}
