// ============================================================
// FILE: privacy_shield_policy.dart
// Path: lib/core/utils/privacy_shield_policy.dart
// Ρόλος: Καθαρή απόφαση για το κάλυμμα ιδιωτικότητας (AUD-017).
// - Χωρίς Flutter binding, Firebase ή I/O: ελέγχεται με unit tests.
// - `hidden`/`paused` → κρύβουμε· `resumed` → δείχνουμε·
//   `inactive`/`detached` → αμετάβλητο.
// ============================================================

import 'dart:ui' show AppLifecycleState;

class PrivacyShieldPolicy {
  PrivacyShieldPolicy._();

  /// Επιστρέφει το νέο `obscured` για την [state].
  ///
  /// Το `inactive` σημαίνει «ορατό χωρίς focus» (system dialog, app
  /// switcher, αλλαγή παραθύρου σε desktop/Web) — δεν καλύπτουμε εκεί.
  static bool obscuredAfter(
    AppLifecycleState state, {
    required bool current,
  }) {
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        return true;
      case AppLifecycleState.resumed:
        return false;
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        return current;
    }
  }
}
