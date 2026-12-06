import 'package:flutter/foundation.dart';

/// Lets a pushed screen ask the home shell to show one of its tabs.
///
/// Profile is pushed on top of the shell, so its shortcuts cannot reach the
/// shell's tab index directly. A screen calls [request] and then pops back to
/// the shell, which listens for the change.
class HomeTabController {
  HomeTabController._();

  static const int home = 0;
  static const int nutrition = 1;
  static const int workouts = 2;
  static const int sleep = 3;
  static const int progress = 4;

  /// The tab the shell should show next; null when nothing was requested.
  static final ValueNotifier<int?> requested = ValueNotifier<int?>(null);

  static void request(int index) => requested.value = index;

  /// Clears the request so the same tab can be requested again later.
  static void consume() => requested.value = null;
}
