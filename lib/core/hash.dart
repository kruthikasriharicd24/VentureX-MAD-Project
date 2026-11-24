import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;

/// Offline demo credential hashing: random 16-byte salt + SHA-256.
class Hash {
  Hash._();

  static final Random _random = Random.secure();

  static String salt() => List.generate(
        16,
        (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();

  static String sha256(String value) =>
      crypto.sha256.convert(utf8.encode(value)).toString();

  static String hashPassword(String password, String salt) =>
      sha256(salt + password);

  static bool verify(String password, String salt, String expectedHash) =>
      hashPassword(password, salt).toLowerCase() == expectedHash.toLowerCase();
}
