import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class BiometricService {
  BiometricService();

  final LocalAuthentication _auth = LocalAuthentication();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const String _enabledKey = 'biometric_enabled';
  static const String _userIdKey = 'biometric_user_id';

  Future<bool> isAvailable() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final biometrics = await _auth.canCheckBiometrics;
      final enrolled = await _auth.getAvailableBiometrics();

      return supported && biometrics && enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate() async {
    try {
      if (!await isAvailable()) return false;

      return await _auth.authenticate(
        localizedReason: 'Authenticate to access FreshMart POS',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> enableForUser(String userId) async {
    await _storage.write(key: _userIdKey, value: userId);
    await _storage.write(key: _enabledKey, value: 'true');
  }

  Future<bool> isEnabledForUser(String userId) async {
    final enabled = await _storage.read(key: _enabledKey);
    final savedUserId = await _storage.read(key: _userIdKey);

    return enabled == 'true' && savedUserId == userId;
  }

  Future<void> disable() async {
    await _storage.delete(key: _enabledKey);
    await _storage.delete(key: _userIdKey);
  }
}
