// ============================================================
// FILE: scheduled_check_policy_test.dart
// Path: test/unit/core/utils/scheduled_check_policy_test.dart
// Ρόλος: Tests της πολιτικής AUD-046 (ασφαλής στιγμή διαλόγων,
// online rising edge, φίλτρο «Κλείσιμο» αναφορών).
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/scheduled_check_policy.dart';

void main() {
  bool canShow({
    bool resumed = true,
    bool locked = false,
    bool obscured = false,
    bool routeIsCurrent = true,
    bool onHomeTab = true,
  }) {
    return ScheduledCheckPolicy.canShowDialogs(
      resumed: resumed,
      locked: locked,
      obscured: obscured,
      routeIsCurrent: routeIsCurrent,
      onHomeTab: onHomeTab,
    );
  }

  group('ScheduledCheckPolicy.canShowDialogs', () {
    test('όλοι οι όροι true → ασφαλές', () {
      expect(canShow(), isTrue);
    });

    test('resumed false → μη ασφαλές', () {
      expect(canShow(resumed: false), isFalse);
    });

    test('locked true → μη ασφαλές', () {
      expect(canShow(locked: true), isFalse);
    });

    test('obscured true → μη ασφαλές', () {
      expect(canShow(obscured: true), isFalse);
    });

    test('routeIsCurrent false → μη ασφαλές', () {
      expect(canShow(routeIsCurrent: false), isFalse);
    });

    test('onHomeTab false → μη ασφαλές', () {
      expect(canShow(onHomeTab: false), isFalse);
    });
  });

  group('ScheduledCheckPolicy.canContinueDialogs', () {
    bool canContinue({
      bool resumed = true,
      bool locked = false,
      bool obscured = false,
      bool onHomeTab = true,
    }) {
      return ScheduledCheckPolicy.canContinueDialogs(
        resumed: resumed,
        locked: locked,
        obscured: obscured,
        onHomeTab: onHomeTab,
      );
    }

    test('όλοι οι όροι true → ασφαλές (και χωρίς routeIsCurrent)', () {
      expect(canContinue(), isTrue);
    });

    test('resumed false → false', () {
      expect(canContinue(resumed: false), isFalse);
    });

    test('locked true → false', () {
      expect(canContinue(locked: true), isFalse);
    });

    test('obscured true → false', () {
      expect(canContinue(obscured: true), isFalse);
    });

    test('onHomeTab false → false', () {
      expect(canContinue(onHomeTab: false), isFalse);
    });
  });

  group('ScheduledCheckPolicy.shouldStartFlow', () {
    test('pending && !running && safe → true', () {
      expect(
        ScheduledCheckPolicy.shouldStartFlow(
          pending: true,
          running: false,
          safe: true,
        ),
        isTrue,
      );
    });

    test('χωρίς pending → false', () {
      expect(
        ScheduledCheckPolicy.shouldStartFlow(
          pending: false,
          running: false,
          safe: true,
        ),
        isFalse,
      );
    });

    test('ήδη running → false (καμία διπλή είσοδος)', () {
      expect(
        ScheduledCheckPolicy.shouldStartFlow(
          pending: true,
          running: true,
          safe: true,
        ),
        isFalse,
      );
    });

    test('μη ασφαλής στιγμή → false', () {
      expect(
        ScheduledCheckPolicy.shouldStartFlow(
          pending: true,
          running: false,
          safe: false,
        ),
        isFalse,
      );
    });
  });

  group('ScheduledCheckPolicy.isOnlineRisingEdge', () {
    test('offline → online → true', () {
      expect(
        ScheduledCheckPolicy.isOnlineRisingEdge(
          wasOnline: false,
          isOnline: true,
        ),
        isTrue,
      );
    });

    test('online → online → false', () {
      expect(
        ScheduledCheckPolicy.isOnlineRisingEdge(
          wasOnline: true,
          isOnline: true,
        ),
        isFalse,
      );
    });

    test('online → offline → false', () {
      expect(
        ScheduledCheckPolicy.isOnlineRisingEdge(
          wasOnline: true,
          isOnline: false,
        ),
        isFalse,
      );
    });

    test('offline → offline → false', () {
      expect(
        ScheduledCheckPolicy.isOnlineRisingEdge(
          wasOnline: false,
          isOnline: false,
        ),
        isFalse,
      );
    });
  });

  group('ScheduledCheckPolicy.shouldRunResumeCheck', () {
    final now = DateTime(2026, 12, 17, 12, 0, 0);

    test('χωρίς προηγούμενο έλεγχο → true', () {
      expect(
        ScheduledCheckPolicy.shouldRunResumeCheck(
          lastCheckAt: null,
          now: now,
        ),
        isTrue,
      );
    });

    test('πριν περάσουν 30″ → false', () {
      expect(
        ScheduledCheckPolicy.shouldRunResumeCheck(
          lastCheckAt: now.subtract(const Duration(seconds: 29)),
          now: now,
        ),
        isFalse,
      );
    });

    test('ακριβώς στα 30″ → true', () {
      expect(
        ScheduledCheckPolicy.shouldRunResumeCheck(
          lastCheckAt: now.subtract(const Duration(seconds: 30)),
          now: now,
        ),
        isTrue,
      );
    });

    test('πάνω από 30″ → true', () {
      expect(
        ScheduledCheckPolicy.shouldRunResumeCheck(
          lastCheckAt: now.subtract(const Duration(seconds: 31)),
          now: now,
        ),
        isTrue,
      );
    });
  });

  group('ScheduledCheckPolicy.shouldShowFailure', () {
    test('αποτυχία αναφοράς που δεν κλείστηκε → true', () {
      expect(
        ScheduledCheckPolicy.shouldShowFailure(
          uuid: 'tx-1',
          isReferenceFailure: true,
          dismissedReferenceFailures: const <String>{},
        ),
        isTrue,
      );
    });

    test('αποτυχία αναφοράς που κλείστηκε → false', () {
      expect(
        ScheduledCheckPolicy.shouldShowFailure(
          uuid: 'tx-1',
          isReferenceFailure: true,
          dismissedReferenceFailures: const <String>{'tx-1'},
        ),
        isFalse,
      );
    });

    test('αποτυχία αναφοράς για άλλο uuid → true', () {
      expect(
        ScheduledCheckPolicy.shouldShowFailure(
          uuid: 'tx-2',
          isReferenceFailure: true,
          dismissedReferenceFailures: const <String>{'tx-1'},
        ),
        isTrue,
      );
    });

    test('ανεπαρκές υπόλοιπο (όχι αναφορά) → πάντα true', () {
      expect(
        ScheduledCheckPolicy.shouldShowFailure(
          uuid: 'tx-1',
          isReferenceFailure: false,
          dismissedReferenceFailures: const <String>{'tx-1'},
        ),
        isTrue,
      );
    });
  });
}
