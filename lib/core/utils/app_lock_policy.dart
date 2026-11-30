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

  static const String modeAlways = 'always';
  static const String modeOnDemand = 'on_demand';

  static const String title = 'Κλειδωμένη εφαρμογή';
  static const String message =
      'Επιβεβαιώστε την ταυτότητά σας για να συνεχίσετε.';
  static const String failureMessage =
      'Η ταυτοποίηση ακυρώθηκε ή απέτυχε. Δοκιμάστε ξανά.';
  static const String unlockLabel = 'Ξεκλείδωμα';
  static const String signOutLabel = 'Αποσύνδεση';
  static const String unlockReason = 'Ξεκλείδωμα εφαρμογής';

  /// Αποφασίζει αν η εφαρμογή πρέπει να κλειδώσει στην επιστροφή.
  ///
  /// Κλειδώνει μόνο όταν **όλα** ισχύουν:
  /// - τα βιομετρικά είναι ενεργά και το mode είναι `always`,
  /// - υπάρχει συνδεδεμένος χρήστης,
  /// - υπάρχει διαθέσιμο βιομετρικό στη συσκευή (Web/Windows χωρίς
  ///   Windows Hello δεν κλειδώνουν ποτέ),
  /// - δεν τρέχει ήδη ταυτοποίηση και δεν είναι ήδη κλειδωμένη,
  /// - η απουσία είναι τουλάχιστον [grace].
  static bool shouldLock({
    required bool enabled,
    required String mode,
    required bool hasUser,
    required bool available,
    required bool authenticating,
    required bool alreadyLocked,
    required Duration away,
  }) {
    if (!enabled) return false;
    if (mode != modeAlways) return false;
    if (!hasUser || !available) return false;
    if (authenticating || alreadyLocked) return false;
    return away >= grace;
  }
}
