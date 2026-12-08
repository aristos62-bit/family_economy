import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/period_lease_policy.dart';

void main() {
  group('PeriodLeasePolicy — E118', () {
    test('ίδιο κλειδί: δύο κάτοχοι, μόνο ο τελευταίος κλείνει', () {
      final releases = <String>[];
      final policy = PeriodLeasePolicy(
        onRelease: (key, remaining, isLast) {
          releases.add('$key:$remaining:$isLast');
        },
      );

      final first = policy.acquire('Μήνας');
      final second = policy.acquire('Μήνας');

      expect(policy.holdersOf('Μήνας'), 2);
      expect(first.release(), isFalse);
      expect(policy.holdersOf('Μήνας'), 1);
      expect(second.release(), isTrue);
      expect(policy.holdersOf('Μήνας'), 0);
      expect(releases, ['Μήνας:1:false', 'Μήνας:0:true']);
    });

    test('διπλό release είναι no-op', () {
      final policy = PeriodLeasePolicy();
      final lease = policy.acquire('P');

      expect(lease.release(), isTrue);
      expect(lease.isReleased, isTrue);
      expect(lease.release(), isFalse);
      expect(policy.holdersOf('P'), 0);
    });

    test('release άγνωστου κλειδιού δεν ειδοποιεί', () {
      var calls = 0;
      final policy = PeriodLeasePolicy(
        onRelease: (_, _, _) => calls++,
      );

      expect(policy.release('άγνωστο'), isFalse);
      expect(calls, 0);
    });

    test('releaseAll κάνει τα εκκρεμή leases inert', () {
      final policy = PeriodLeasePolicy();
      final lease = policy.acquire('P');

      policy.releaseAll();
      expect(policy.isEmpty, isTrue);
      expect(lease.release(), isFalse);
      expect(policy.holdersOf('P'), 0);
    });

    test('ανεξάρτητα κλειδιά μετρούν χωριστά', () {
      final policy = PeriodLeasePolicy();
      final month = policy.acquire('Μήνας');
      final year = policy.acquire('Έτος');

      expect(month.release(), isTrue);
      expect(policy.holdersOf('Έτος'), 1);
      expect(year.release(), isTrue);
      expect(policy.isEmpty, isTrue);
    });
  });
}
