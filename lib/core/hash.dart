import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

/// Offline credential hashing.
///
/// New credentials use PBKDF2-HMAC-SHA256 (60 000 iterations, 256-bit key).
/// Legacy SHA-256 rows written by v1 are still accepted and transparently
/// upgraded on the next successful sign-in, so existing installs survive the
/// schema migration.
class Hash {
  Hash._();

  static final Random _random = Random.secure();
  static const int pbkdf2Iterations = 60000;
  static const int pbkdf2KeyBytes = 32;
  static const String _pbkdf2Prefix = 'pbkdf2-sha256';

  static String salt() => List.generate(
        16,
        (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();

  static String sha256(String value) =>
      crypto.sha256.convert(utf8.encode(value)).toString();

  static String hashPassword(String password, String salt) =>
      '$_pbkdf2Prefix\$$pbkdf2Iterations\$${pbkdf2(password, salt)}';

  static bool isLegacy(String stored) => !stored.startsWith(_pbkdf2Prefix);

  static bool verify(String password, String salt, String expectedHash) {
    if (expectedHash.isEmpty) return false;
    if (isLegacy(expectedHash)) return sha256(salt + password) == expectedHash;
    final parts = expectedHash.split(r'$');
    if (parts.length != 3) return false;
    final iterations = int.tryParse(parts[1]) ?? 0;
    if (iterations <= 0) return false;
    final actual = pbkdf2(
      password,
      salt,
      iterations: iterations,
      keyLength: base64.decode(parts[2]).length,
    );
    return _constantTimeEquals(actual, parts[2]);
  }

  /// Deterministic PBKDF2-HMAC-SHA256, base64 encoded.
  static String pbkdf2(
    String password,
    String salt, {
    int iterations = pbkdf2Iterations,
    int keyLength = pbkdf2KeyBytes,
  }) {
    final hmac = crypto.Hmac(crypto.sha256, utf8.encode(password));
    final saltBytes = utf8.encode(salt);
    final blockCount = (keyLength / 32).ceil();
    final derived = <int>[];

    for (var block = 1; block <= blockCount; block++) {
      final input = <int>[...saltBytes, ..._bigEndian(block)];
      var u = hmac.convert(input).bytes;
      final t = Uint8List.fromList(u);
      for (var round = 1; round < iterations; round++) {
        u = hmac.convert(u).bytes;
        for (var i = 0; i < t.length; i++) {
          t[i] ^= u[i];
        }
      }
      derived.addAll(t.take(keyLength - derived.length));
    }
    return base64.encode(derived);
  }

  static List<int> _bigEndian(int value) => [
        (value >> 24) & 0xFF,
        (value >> 16) & 0xFF,
        (value >> 8) & 0xFF,
        value & 0xFF,
      ];

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return difference == 0;
  }
}
