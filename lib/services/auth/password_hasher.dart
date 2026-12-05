import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Salted password hashing for the on-device account store.
///
/// SHA-256, HMAC-SHA256 and PBKDF2 are implemented here in pure Dart so the
/// prototype needs no extra dependency. When the backend is connected this
/// class stops being used: the server owns password hashing from then on.
class PasswordHasher {
  PasswordHasher._();

  static const int iterations = 12000;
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

  static String hash(String password, String saltBase64) {
    final salt = base64Decode(saltBase64);
    final derived = pbkdf2(utf8.encode(password), salt, iterations, _keyLength);
    return base64Encode(derived);
  }

  static bool verify(String password, String saltBase64, String expectedHash) {
    return _constantTimeEquals(hash(password, saltBase64), expectedHash);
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
    final blockCount = (keyLength / hLen).ceil();
    final output = <int>[];
    for (var block = 1; block <= blockCount; block++) {
      final blockIndex = <int>[
        (block >> 24) & 0xff,
        (block >> 16) & 0xff,
        (block >> 8) & 0xff,
        block & 0xff,
      ];
      var u = hmacSha256(password, <int>[...salt, ...blockIndex]);
      final t = List<int>.from(u);
      for (var i = 1; i < iterations; i++) {
        u = hmacSha256(password, u);
        for (var j = 0; j < hLen; j++) {
          t[j] ^= u[j];
        }
      }
      output.addAll(t);
    }
    return Uint8List.fromList(output.sublist(0, keyLength));
  }

  static Uint8List hmacSha256(List<int> key, List<int> message) {
    const blockSize = 64;
    var normalizedKey = List<int>.from(key);
    if (normalizedKey.length > blockSize) {
      normalizedKey = sha256(normalizedKey).toList();
    }
    while (normalizedKey.length < blockSize) {
      normalizedKey.add(0);
    }
    final inner = List<int>.generate(blockSize, (i) => normalizedKey[i] ^ 0x36);
    final outer = List<int>.generate(blockSize, (i) => normalizedKey[i] ^ 0x5c);
    return sha256(<int>[
      ...outer,
      ...sha256(<int>[...inner, ...message]),
    ]);
  }

  static Uint8List sha256(List<int> message) {
    final h = <int>[
      0x6a09e667,
      0xbb67ae85,
      0x3c6ef372,
      0xa54ff53a,
      0x510e527f,
      0x9b05688c,
      0x1f83d9ab,
      0x5be0cd19,
    ];
    final data = List<int>.from(message);
    final bitLength = data.length * 8;
    data.add(0x80);
    while (data.length % 64 != 56) {
      data.add(0);
    }
    for (var i = 7; i >= 0; i--) {
      data.add((bitLength >> (i * 8)) & 0xff);
    }

    final w = List<int>.filled(64, 0);
    for (var offset = 0; offset < data.length; offset += 64) {
      for (var t = 0; t < 16; t++) {
        final i = offset + t * 4;
        w[t] =
            ((data[i] << 24) |
                (data[i + 1] << 16) |
                (data[i + 2] << 8) |
                data[i + 3]) &
            0xffffffff;
      }
      for (var t = 16; t < 64; t++) {
        final s0 =
            _rotr(w[t - 15], 7) ^ _rotr(w[t - 15], 18) ^ (w[t - 15] >> 3);
        final s1 = _rotr(w[t - 2], 17) ^ _rotr(w[t - 2], 19) ^ (w[t - 2] >> 10);
        w[t] = (w[t - 16] + s0 + w[t - 7] + s1) & 0xffffffff;
      }

      var a = h[0], b = h[1], c = h[2], d = h[3];
      var e = h[4], f = h[5], g = h[6], hh = h[7];

      for (var t = 0; t < 64; t++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xffffffff) & g);
        final temp1 = (hh + s1 + ch + _k[t] + w[t]) & 0xffffffff;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;

        hh = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }

      h[0] = (h[0] + a) & 0xffffffff;
      h[1] = (h[1] + b) & 0xffffffff;
      h[2] = (h[2] + c) & 0xffffffff;
      h[3] = (h[3] + d) & 0xffffffff;
      h[4] = (h[4] + e) & 0xffffffff;
      h[5] = (h[5] + f) & 0xffffffff;
      h[6] = (h[6] + g) & 0xffffffff;
      h[7] = (h[7] + hh) & 0xffffffff;
    }

    final digest = Uint8List(32);
    for (var i = 0; i < 8; i++) {
      digest[i * 4] = (h[i] >> 24) & 0xff;
      digest[i * 4 + 1] = (h[i] >> 16) & 0xff;
      digest[i * 4 + 2] = (h[i] >> 8) & 0xff;
      digest[i * 4 + 3] = h[i] & 0xff;
    }
    return digest;
  }

  static int _rotr(int value, int shift) =>
      ((value >> shift) | (value << (32 - shift))) & 0xffffffff;

  static const List<int> _k = <int>[
    0x428a2f98,
    0x71374491,
    0xb5c0fbcf,
    0xe9b5dba5,
    0x3956c25b,
    0x59f111f1,
    0x923f82a4,
    0xab1c5ed5,
    0xd807aa98,
    0x12835b01,
    0x243185be,
    0x550c7dc3,
    0x72be5d74,
    0x80deb1fe,
    0x9bdc06a7,
    0xc19bf174,
    0xe49b69c1,
    0xefbe4786,
    0x0fc19dc6,
    0x240ca1cc,
    0x2de92c6f,
    0x4a7484aa,
    0x5cb0a9dc,
    0x76f988da,
    0x983e5152,
    0xa831c66d,
    0xb00327c8,
    0xbf597fc7,
    0xc6e00bf3,
    0xd5a79147,
    0x06ca6351,
    0x14292967,
    0x27b70a85,
    0x2e1b2138,
    0x4d2c6dfc,
    0x53380d13,
    0x650a7354,
    0x766a0abb,
    0x81c2c92e,
    0x92722c85,
    0xa2bfe8a1,
    0xa81a664b,
    0xc24b8b70,
    0xc76c51a3,
    0xd192e819,
    0xd6990624,
    0xf40e3585,
    0x106aa070,
    0x19a4c116,
    0x1e376c08,
    0x2748774c,
    0x34b0bcb5,
    0x391c0cb3,
    0x4ed8aa4a,
    0x5b9cca4f,
    0x682e6ff3,
    0x748f82ee,
    0x78a5636f,
    0x84c87814,
    0x8cc70208,
    0x90befffa,
    0xa4506ceb,
    0xbef9a3f7,
    0xc67178f2,
  ];
}
