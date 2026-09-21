import 'package:local_auth/local_auth.dart';

import '../core/app_strings.dart';

class LocalUnlockService {
  LocalUnlockService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<bool> unlock() async {
    final supported = await _auth.isDeviceSupported();
    if (!supported) {
      return true;
    }
    return _auth.authenticate(
      localizedReason: AppStrings.unlockReason,
      biometricOnly: false,
      persistAcrossBackgrounding: true,
    );
  }
}
