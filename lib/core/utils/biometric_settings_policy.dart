// ============================================================
// FILE: biometric_settings_policy.dart
// Path: lib/core/utils/biometric_settings_policy.dart
// Ρόλος: Καθαρή απόφαση αν μια αλλαγή στις βιομετρικές ρυθμίσεις
// αδυνατίζει την προστασία και απαιτεί επιβεβαίωση.
// - Χωρίς Flutter, Firebase ή I/O: ελέγχεται με unit tests.
// ============================================================

class BiometricSettingsPolicy {
  BiometricSettingsPolicy._();

  static const String confirmReason =
      'Επιβεβαίωση αλλαγής βιομετρικής προστασίας';
  static const String cancelledMessage =
      'Η ταυτοποίηση ακυρώθηκε ή απέτυχε. Οι ρυθμίσεις δεν άλλαξαν.';

  static const String passwordPromptTitle = 'Επιβεβαίωση ταυτότητας';
  static const String passwordPromptMessage =
      'Για να απενεργοποιήσετε τη βιομετρική είσοδο, δώστε τον κωδικό '
      'του λογαριασμού σας.';
  static const String passwordLabel = 'Κωδικός πρόσβασης';
  static const String passwordConfirm = 'Επιβεβαίωση';

  /// `true` όταν η μετάβαση από [fromEnabled] σε [toEnabled] μειώνει την
  /// προστασία (ενεργά → ανενεργά).
  ///
  /// Η ενεργοποίηση δεν απαιτείται εδώ: το dialog ζητά ήδη βιομετρικό
  /// όταν ανάβει το switch.
  static bool requiresAuthentication({
    required bool fromEnabled,
    required bool toEnabled,
  }) {
    if (!fromEnabled) return false;
    return !toEnabled;
  }
}
