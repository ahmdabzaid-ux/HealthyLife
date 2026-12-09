import 'package:flutter/foundation.dart';

/// One thing that went wrong with the data saved on this device.
class DataIssue {
  const DataIssue({required this.area, required this.recovered, this.cause});

  /// The part of the app the data belongs to, in the user's language, such as
  /// "المياه" or "النوم".
  final String area;

  /// True when the last good copy was restored and nothing was lost.
  final bool recovered;

  /// The technical reason, for the log only.
  final String? cause;

  @override
  String toString() =>
      'DataIssue(area: $area, recovered: $recovered, cause: $cause)';
}

/// Collects problems with the data saved on the device so a screen can tell
/// the user, instead of the data disappearing without a word.
///
/// A restored backup is only logged: the user lost nothing, so there is
/// nothing to interrupt them with. Data that could not be restored at all is
/// queued and shown once, and the app keeps working with what is left.
class DataIntegrity extends ChangeNotifier {
  DataIntegrity();

  static DataIntegrity instance = DataIntegrity();

  final List<DataIssue> _pending = <DataIssue>[];

  /// Everything reported in this session, oldest first.
  final List<DataIssue> _history = <DataIssue>[];

  List<DataIssue> get history => List<DataIssue>.unmodifiable(_history);

  bool get hasPending => _pending.isNotEmpty;

  /// The next problem the user has to hear about, if any.
  DataIssue? get next => _pending.isEmpty ? null : _pending.first;

  void report(DataIssue issue) {
    _history.add(issue);
    if (issue.recovered) {
      if (kDebugMode) {
        debugPrint('Recovered data for ${issue.area}: ${issue.cause}');
      }
      return;
    }
    if (kDebugMode) {
      debugPrint('Lost data for ${issue.area}: ${issue.cause}');
    }
    _pending.add(issue);
    notifyListeners();
  }

  /// Marks the current problem as seen so the next one can be shown.
  void dismiss() {
    if (_pending.isEmpty) return;
    _pending.removeAt(0);
    notifyListeners();
  }

  /// Test helper: forget everything.
  void clear() {
    _pending.clear();
    _history.clear();
  }
}
