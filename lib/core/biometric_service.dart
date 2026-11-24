import 'package:local_auth/local_auth.dart';

/// Optional biometric unlock. The app is fully usable without it.
class BiometricService {
  BiometricService({LocalAuthentication? localAuthentication})
      : _auth = localAuthentication ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<bool> isAvailable() async {
    try {
      return await _auth.canCheckBiometrics &&
          await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({
    String reason = 'Unlock VentureX',
  }) async {
    if (!await isAvailable()) return false;
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
