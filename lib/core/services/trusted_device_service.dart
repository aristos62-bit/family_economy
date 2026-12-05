// ============================================================
// FILE: trusted_device_service.dart
// Path: lib/core/services/trusted_device_service.dart
// Ρόλος: Μνήμη συσκευής για το βιομετρικό fallback (AUD-009).
// - Όταν η συσκευή δεν μπορεί να ρωτήσει βιομετρικό, ο χρήστης δίνει
//   τον κωδικό **μία φορά**· το κλειδί `trusted_device_{uid}` θυμάται ότι
//   η συσκευή είναι έμπιστη (χωρίς λήξη).
// - Το σημάδι διαγράφεται σε αλλαγή κωδικού και σε διαγραφή λογαριασμού.
// - Best-effort: δεν πετά ποτέ, timeout 2s, όπως το SessionCleanupService.
// - Δεν είναι μυστικό: δεν χρησιμοποιεί flutter_secure_storage.
// ============================================================

import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_economy/core/utils/debug_config.dart';

typedef TrustedDevicePrefsLoader = Future<SharedPreferences> Function();

class TrustedDeviceService {
  TrustedDeviceService({TrustedDevicePrefsLoader? prefsLoader})
    : _prefsLoader = prefsLoader ?? SharedPreferences.getInstance;

  static final TrustedDeviceService instance = TrustedDeviceService();

  static const Duration _prefsTimeout = Duration(seconds: 2);

  final TrustedDevicePrefsLoader _prefsLoader;

  /// Κλειδί του σημαδιού εμπιστοσύνης για τον [uid].
  static String keyFor(String uid) => 'trusted_device_$uid';

  /// Είναι η συσκευή έμπιστη για τον [uid];
  Future<bool> isTrusted(String uid) async {
    if (uid.trim().isEmpty) return false;

    try {
      final prefs = await _prefsLoader().timeout(_prefsTimeout);
      final value = prefs.getString(keyFor(uid));
      return value != null && value.trim().isNotEmpty;
    } catch (e) {
      DebugConfig.print('⚠️ trusted device: read failed: $e');
      return false;
    }
  }

  /// Σημειώνει τη συσκευή ως έμπιστη (ISO-8601 UTC).
  Future<void> markTrusted(String uid) async {
    if (uid.trim().isEmpty) return;

    try {
      final prefs = await _prefsLoader().timeout(_prefsTimeout);
      await prefs
          .setString(keyFor(uid), DateTime.now().toUtc().toIso8601String())
          .timeout(_prefsTimeout);
    } catch (e) {
      DebugConfig.print('⚠️ trusted device: mark failed: $e');
    }
  }

  /// Αφαιρεί το σημάδι εμπιστοσύνης του [uid].
  Future<void> clear(String uid) async {
    if (uid.trim().isEmpty) return;

    try {
      final prefs = await _prefsLoader().timeout(_prefsTimeout);
      await prefs.remove(keyFor(uid)).timeout(_prefsTimeout);
    } catch (e) {
      DebugConfig.print('⚠️ trusted device: clear failed: $e');
    }
  }
}
