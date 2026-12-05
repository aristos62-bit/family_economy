// ============================================================
// FILE: app_lock_policy.dart
// Path: lib/core/utils/app_lock_policy.dart
// Ρόλος: Καθαρή απόφαση για το κλείδωμα της εφαρμογής όταν
// επιστρέφει από background (E109).
// - Χωρίς Flutter, Firebase ή I/O: ελέγχεται με unit tests.
// ============================================================

class AppLockPolicy {
  AppLockPolicy._();

  /// Χρόνος εκτός εφαρμογής πριν ζητηθεί βιομετρικό.
  ///
  /// 5″: απορροφά το lifecycle noise (system dialogs, file picker,
  /// notification shade) χωρίς να αφήνει ουσιαστικό παράθυρο έκθεσης.
  static const Duration grace = Duration(seconds: 5);

  static const String title = 'Κλειδωμένη εφαρμογή';
  static const String message =
      'Επιβεβαιώστε την ταυτότητά σας για να συνεχίσετε.';
  static const String failureMessage =
      'Η ταυτοποίηση ακυρώθηκε ή απέτυχε. Δοκιμάστε ξανά.';
  static const String unlockLabel = 'Ξεκλείδωμα';
  static const String signOutLabel = 'Αποσύνδεση';
  static const String unlockReason = 'Ξεκλείδωμα εφαρμογής';

  static const String passwordFallbackTitle = 'Απαιτείται κωδικός';
  static const String passwordFallbackMessage =
      'Η συσκευή δεν μπορεί να ζητήσει βιομετρικό. Δώστε μία φορά τον κωδικό '
      'του λογαριασμού για να συνεχίσετε σε αυτή τη συσκευή.';
  static const String passwordFallbackLabel = 'Κωδικός λογαριασμού';
  static const String passwordFallbackConfirm = 'Συνέχεια';
  static const String passwordRequiredMessage =
      'Απαιτείται ο κωδικός του λογαριασμού σε αυτή τη συσκευή. '
      'Πατήστε «Ξανά» για να τον δώσετε (χρειάζεται σύνδεση).';

  /// Αποφασίζει αν η εφαρμογή πρέπει να κλειδώσει στην επιστροφή.
  ///
  /// Κλειδώνει μόνο όταν **όλα** ισχύουν:
  /// - τα βιομετρικά είναι ενεργά,
  /// - υπάρχει συνδεδεμένος χρήστης,
  /// - υπάρχει διαθέσιμο βιομετρικό στη συσκευή (Web/Windows χωρίς
  ///   Windows Hello δεν κλειδώνουν ποτέ),
  /// - δεν τρέχει ήδη ταυτοποίηση και δεν είναι ήδη κλειδωμένη,
  /// - η απουσία είναι τουλάχιστον [grace].
  static bool shouldLock({
    required bool enabled,
    required bool hasUser,
    required bool available,
    required bool authenticating,
    required bool alreadyLocked,
    required Duration away,
  }) {
    if (!enabled) return false;
    if (!hasUser || !available) return false;
    if (authenticating || alreadyLocked) return false;
    return away >= grace;
  }

  /// `true` όταν η συσκευή δεν μπορεί να ρωτήσει βιομετρικό και δεν έχει
  /// σημάδι εμπιστοσύνης → απαιτείται ο κωδικός μία φορά ανά συσκευή.
  static bool requiresPasswordFallback({
    required bool enabled,
    required bool available,
    required bool trusted,
  }) => enabled && !available && !trusted;
}
