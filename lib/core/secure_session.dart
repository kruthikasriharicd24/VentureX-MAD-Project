import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keystore-backed session storage.
///
/// The AES-256-GCM key lives in the Android Keystore via
/// `flutter_secure_storage`; the user id is encrypted before it is written,
/// so neither the key nor a plain session token is present in app storage.
class SecureSession {
  SecureSession({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _keyKey = 'venturex.session.aes_gcm_key.v2';
  static const _tokenKey = 'venturex.session.token.v2';
  static const _ivKey = 'venturex.session.iv.v2';
  static final Uint8List _associatedData = utf8.encode('venturex.session.v2');

  Future<int?> readUserId() async {
    final encodedKey = await _storage.read(key: _keyKey);
    final token = await _storage.read(key: _tokenKey);
    final encodedIv = await _storage.read(key: _ivKey);
    if (encodedKey == null || token == null || encodedIv == null) return null;
    try {
      final cipher = Encrypter(
        AES(Key.fromBase64(encodedKey), mode: AESMode.gcm),
      );
      final plain = cipher.decrypt(
        Encrypted.fromBase64(token),
        iv: IV.fromBase64(encodedIv),
        associatedData: _associatedData,
      );
      return int.tryParse(plain);
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<void> saveUserId(int userId) async {
    final key = Key.fromSecureRandom(32);
    final iv = IV.fromSecureRandom(12);
    final cipher = Encrypter(AES(key, mode: AESMode.gcm));
    final token = cipher.encrypt(
      '$userId',
      iv: iv,
      associatedData: _associatedData,
    );
    await _storage.write(key: _keyKey, value: key.base64);
    await _storage.write(key: _ivKey, value: iv.base64);
    await _storage.write(key: _tokenKey, value: token.base64);
  }

  Future<void> clear() async {
    await _storage.delete(key: _keyKey);
    await _storage.delete(key: _ivKey);
    await _storage.delete(key: _tokenKey);
  }
}
