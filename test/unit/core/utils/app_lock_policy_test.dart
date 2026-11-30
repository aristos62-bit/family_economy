import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/app_lock_policy.dart';

void main() {
  bool lock({
    bool enabled = true,
    String mode = AppLockPolicy.modeAlways,
    bool hasUser = true,
    bool available = true,
    bool authenticating = false,
    bool alreadyLocked = false,
    Duration away = const Duration(seconds: 10),
  }) =>
      AppLockPolicy.shouldLock(
        enabled: enabled,
        mode: mode,
        hasUser: hasUser,
        available: available,
        authenticating: authenticating,
        alreadyLocked: alreadyLocked,
        away: away,
      );

  group('AppLockPolicy.shouldLock', () {
    test('κλειδώνει με ενεργά βιομετρικά, always, χρήστη και 10″', () {
      expect(lock(), isTrue);
    });

    test('δεν κλειδώνει πριν το grace', () {
      expect(lock(away: const Duration(seconds: 4)), isFalse);
    });

    test('κλειδώνει ακριβώς στο όριο grace', () {
      expect(lock(away: AppLockPolicy.grace), isTrue);
    });

    test('δεν κλειδώνει όταν είναι disabled', () {
      expect(lock(enabled: false), isFalse);
    });

    test('δεν κλειδώνει σε on_demand', () {
      expect(lock(mode: AppLockPolicy.modeOnDemand), isFalse);
    });

    test('δεν κλειδώνει χωρίς συνδεδεμένο χρήστη', () {
      expect(lock(hasUser: false), isFalse);
    });

    test('δεν κλειδώνει χωρίς διαθέσιμο βιομετρικό (Web/Windows)', () {
      expect(lock(available: false), isFalse);
    });

    test('δεν κλειδώνει όσο τρέχει ταυτοποίηση', () {
      expect(lock(authenticating: true), isFalse);
    });

    test('δεν ξανακλειδώνει όταν είναι ήδη κλειδωμένο', () {
      expect(lock(alreadyLocked: true), isFalse);
    });

    test('άγνωστο mode δεν κλειδώνει', () {
      expect(lock(mode: 'never'), isFalse);
    });
  });
}
