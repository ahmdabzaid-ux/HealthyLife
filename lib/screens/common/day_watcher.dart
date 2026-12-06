import 'package:flutter/widgets.dart';

/// Watches for the calendar day changing while a screen is open.
///
/// Screens that show "today" capture the date once, so an app left open past
/// midnight keeps writing to yesterday. There is no timer: the check runs after
/// a frame and when the app comes back to the foreground, which covers both a
/// screen left open and a phone picked up the next morning.
class DayWatcher {
  DayWatcher(this.onDayChanged) : _day = _dateOnly(DateTime.now());

  /// Called once for every new calendar day.
  final void Function(DateTime newDay) onDayChanged;

  DateTime _day;
  bool _scheduled = false;

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Checks now and returns true when the day moved on.
  bool check() {
    final today = _dateOnly(DateTime.now());
    if (today == _day) return false;
    _day = today;
    onDayChanged(today);
    return true;
  }

  /// Checks after the current frame, for calling from `build`.
  ///
  /// A rebuild is already in progress there, so [onDayChanged] must not call
  /// `setState` before the frame ends.
  void scheduleCheck() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      check();
    });
  }
}
