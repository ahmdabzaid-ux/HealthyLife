import '../app_feedback.dart';
import '../auth_service.dart';
import 'api_client.dart';
import 'api_exception.dart';

/// Sends a local write to the backend, without letting the backend decide
/// whether the write happened.
///
/// Every module keeps its data on the device first, exactly as before, and
/// mirrors it to the API afterwards. With no signed-in account there is
/// nothing to mirror to and nothing is sent. When the server is unreachable,
/// refuses or answers something unexpected, the failure is logged and the
/// local write stands: the user's tap is never lost because the network is
/// down.
class ApiSync {
  ApiSync({ApiClient? client}) : client = client ?? ApiClient.shared;

  /// The one instance the app uses. Replaceable so tests can inject a client.
  static ApiSync instance = ApiSync();

  final ApiClient client;

  /// True when there is an account to send data for.
  bool get isSignedIn => AuthService.instance.currentAccount != null;

  /// Runs [call] when someone is signed in, and never throws.
  Future<void> attempt(
    String where,
    Future<void> Function(ApiClient client) call,
  ) async {
    if (!isSignedIn) return;
    try {
      await call(client);
    } on ApiException catch (error) {
      // The message is the server's; the local write already happened.
      AppLog.warn('lib/services/api/api_sync.dart $where', error);
    } catch (error) {
      AppLog.warn('lib/services/api/api_sync.dart $where', error);
    }
  }
}
