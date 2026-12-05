import 'package:local_auth/local_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:family_economy/core/utils/debug_config.dart';

class BiometricAuthService {
  BiometricAuthService._();
  static final BiometricAuthService instance = BiometricAuthService._();

  final LocalAuthentication _auth = LocalAuthentication();

  /// Μπορεί η συσκευή να ρωτήσει **πραγματικά** βιομετρικό;
  ///
  /// `canCheckBiometrics` δηλώνει μόνο hardware· το enrollment ελέγχεται με
  /// `getAvailableBiometrics()`. Στο Windows (Windows Hello: βιομετρικό ή PIN)
  /// αρκεί το `canCheckBiometrics`. Σε σφάλμα επιστρέφεται ό,τι ξέρουμε ήδη
  /// από το `canCheckBiometrics` (AUD-009).
  Future<bool> isAvailable() async {
    var canCheck = false;
    try {
      canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return false;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        return true;
      }
      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } catch (e) {
      DebugConfig.print('⚠️ biometric availability check failed: $e');
      return canCheck;
    }
  }

  /// Ζητάει δακτυλικό / Face ID
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
      );
    } catch (e, st) {
      DebugConfig.print('❌ Biometric authenticate exception: $e');
      DebugConfig.print('❌ type: ${e.runtimeType}');
      DebugConfig.print('$st');
      return false;
    }
  }
}
