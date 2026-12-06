import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted key/value storage for the values that must not sit in
/// SharedPreferences.
///
/// Two things live here: the account records (they carry the password hash and
/// salt) and the session that keeps a user signed in. SharedPreferences is a
/// plain XML file that Android's auto-backup copies and that anyone with file
/// system access can read, so neither belongs there.
///
/// [instance] is replaceable so tests can run without a platform channel.
abstract class SecureStore {
  static SecureStore instance = const PlatformSecureStore();

  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// The real store: Keychain on iOS, AES-GCM with RSA-OAEP key wrapping on
/// Android (the plugin default), backed by the platform keystore.
class PlatformSecureStore implements SecureStore {
  const PlatformSecureStore();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    // Values written here must not travel to another device through a backup,
    // and the session must be readable only while the device is unlocked.
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Test double. Nothing is encrypted because nothing leaves memory.
class InMemorySecureStore implements SecureStore {
  InMemorySecureStore([Map<String, String>? initial])
    : _values = <String, String>{...?initial};

  final Map<String, String> _values;

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}
