// ============================================================
// FILE: biometric_settings_policy.dart
// Path: lib/core/utils/biometric_settings_policy.dart
// Ρόλος: Καθαρή απόφαση αν μια αλλαγή στις βιομετρικές ρυθμίσεις
// αδυνατίζει την προστασία και απαιτεί επιβεβαίωση.
// - Χωρίς Flutter, Firebase ή I/O: ελέγχεται με unit tests.
// ============================================================

class BiometricSettingsPolicy {
  BiometricSettingsPolicy._();

  static const String modeAlways = 'always';
  static const String modeOnDemand = 'on_demand';

  static const String confirmReason =
      'Επιβεβαίωση αλλαγής βιομετρικής προστασίας';
  static const String cancelledMessage =
      'Η ταυτοποίηση ακυρώθηκε ή απέτυχε. Οι ρυθμίσεις δεν άλλαξαν.';

  /// `true` όταν η μετάβαση από [fromEnabled]/[fromMode] σε
  /// [toEnabled]/[toMode] μειώνει την προστασία:
  /// - ενεργά → ανενεργά,
  /// - `always` → `on_demand` (παύει το αυτόματο κλείδωμα).
  ///
  /// Η ενεργοποίηση δεν απαιτείται εδώ: το dialog ζητά ήδη βιομετρικό
  /// όταν ανάβει το switch.
  static bool requiresAuthentication({
    required bool fromEnabled,
    required String fromMode,
    required bool toEnabled,
    required String toMode,
  }) {
    if (!fromEnabled) return false;
    if (!toEnabled) return true;
    return fromMode == modeAlways && toMode == modeOnDemand;
  }
}
