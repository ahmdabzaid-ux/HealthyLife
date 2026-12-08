import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

/// Salted password hashing for the on-device account store.
///
/// PBKDF2-HMAC-SHA256, built on `package:crypto` so the SHA-256 and HMAC inner
/// loops run over typed data instead of boxed integers. The work is expensive
/// on purpose: [defaultIterations] follows OWASP's floor for this algorithm.
/// Because that is far too much work for a frame, [hashInBackground] runs it on
/// a separate isolate and is what the auth service uses.
///
/// When the backend is connected the server owns password hashing and this
/// class stops being used.
class PasswordHasher {
  PasswordHasher._();

  /// OWASP's current floor for PBKDF2-HMAC-SHA256 (600,000 iterations).
  static const int defaultIterations = 600000;

  /// What earlier builds of the app used. Accounts hashed with it still verify,
  /// and are re-hashed with [defaultIterations] on the next successful sign-in.
  static const int legacyIterations = 12000;

  static const int _keyLength = 32;
  static const int _saltLength = 16;

  static String newSalt() {
    final random = Random.secure();
    final bytes = Uint8List(_saltLength);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return base64Encode(bytes);
  }

  /// Derives the stored hash. Blocking: call [hashInBackground] from the app.
  static String hash(
    String password,
    String saltBase64, {
    int iterations = defaultIterations,
  }) {
    final salt = base64Decode(saltBase64);
    final derived = pbkdf2(utf8.encode(password), salt, iterations, _keyLength);
    return base64Encode(derived);
  }

  /// Same as [hash], on a separate isolate so the UI keeps its frames.
  static Future<String> hashInBackground(
    String password,
    String saltBase64, {
    int iterations = defaultIterations,
  }) => Isolate.run(() => hash(password, saltBase64, iterations: iterations));

  static bool verify(
    String password,
    String saltBase64,
    String expectedHash, {
    int iterations = defaultIterations,
  }) {
    return _constantTimeEquals(
      hash(password, saltBase64, iterations: iterations),
      expectedHash,
    );
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// PBKDF2 with HMAC-SHA256 as the pseudorandom function (RFC 2898).
  static Uint8List pbkdf2(
    List<int> password,
    List<int> salt,
    int iterations,
    int keyLength,
  ) {
    const hLen = 32;
    if (iterations < 1) {
      throw ArgumentError.value(
        iterations,
        'iterations',
        'Must be at least 1.',
      );
    }
    final hmac = crypto.Hmac(crypto.sha256, password);
    final blockCount = (keyLength / hLen).ceil();
    final output = Uint8List(blockCount * hLen);
    final blockIndex = Uint8List(4);
    final message = Uint8List(salt.length + 4)..setAll(0, salt);

    for (var block = 1; block <= blockCount; block++) {
      blockIndex[0] = (block >> 24) & 0xff;
      blockIndex[1] = (block >> 16) & 0xff;
      blockIndex[2] = (block >> 8) & 0xff;
      blockIndex[3] = block & 0xff;
      message.setAll(salt.length, blockIndex);

      var u = Uint8List.fromList(hmac.convert(message).bytes);
      final t = Uint8List.fromList(u);
      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < hLen; j++) {
          t[j] ^= u[j];
        }
      }
      output.setAll((block - 1) * hLen, t);
    }
    return Uint8List.sublistView(output, 0, keyLength);
  }

  static Uint8List hmacSha256(List<int> key, List<int> message) =>
      Uint8List.fromList(
        crypto.Hmac(crypto.sha256, key).convert(message).bytes,
      );

  static Uint8List sha256(List<int> message) =>
      Uint8List.fromList(crypto.sha256.convert(message).bytes);
}
