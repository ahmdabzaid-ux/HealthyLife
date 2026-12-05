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
class SerialQueue {
  Future<void> _tail = Future<void>.value();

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
