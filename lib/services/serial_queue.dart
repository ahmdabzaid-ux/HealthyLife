import 'dart:async';

/// Runs async work one item at a time, in call order.
///
/// The local repositories all follow a read-modify-write pattern: read the
/// stored list, change it, write the whole list back. Two actions fired close
/// together (a fast double tap, an add while a delete is still saving) both
/// read the same list and the last write wins, so one of the changes is lost.
/// Wrapping each write in this queue makes those actions run in sequence.
///
/// The queue never fails as a whole: an error from one action goes back to
/// that action's caller and the next queued action still runs.
///
/// Use [SerialQueue.shared] for a queue that must cover every instance working
/// on the same stored data. The repositories are created per screen, so a queue
/// held as an instance field only serializes the writes made through that one
/// object.
class SerialQueue {
  SerialQueue();

  static final Map<String, SerialQueue> _shared = <String, SerialQueue>{};

  /// The one queue for [key]. Callers that touch the same stored list must ask
  /// for the same key.
  factory SerialQueue.shared(String key) =>
      _shared.putIfAbsent(key, SerialQueue.new);

  Future<void> _tail = Future<void>.value();

  /// Drops every shared queue. Tests call it so a queue that one test left
  /// running cannot hold up the next test in the same file.
  static void resetForTesting() {
    _shared.clear();
  }

  Future<T> run<T>(Future<T> Function() action) {
    final Completer<T> completer = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }
}
