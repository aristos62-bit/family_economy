// ============================================================
// FILE: auth_session_policy_test.dart
// Path: test/unit/core/utils/auth_session_policy_test.dart
// Ρόλος: Καθαρή πολιτική αντίδρασης σε αλλαγή auth state (AUD-013).
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/auth_session_policy.dart';

void main() {
  group('AuthSessionPolicy.decide - AUD-013', () {
    test('ίδιος χρήστης → none', () {
      expect(
        AuthSessionPolicy.decide(
          trackedUid: 'A',
          nextUid: 'A',
          expectedSignOutUid: null,
        ),
        AuthSessionAction.none,
      );
    });

    test('null → null → none', () {
      expect(
        AuthSessionPolicy.decide(
          trackedUid: null,
          nextUid: null,
          expectedSignOutUid: null,
        ),
        AuthSessionAction.none,
      );
    });

    test('null → A → signedIn', () {
      expect(
        AuthSessionPolicy.decide(
          trackedUid: null,
          nextUid: 'A',
          expectedSignOutUid: null,
        ),
        AuthSessionAction.signedIn,
      );
    });

    test('A → null χωρίς expected → sessionExpired', () {
      expect(
        AuthSessionPolicy.decide(
          trackedUid: 'A',
          nextUid: null,
          expectedSignOutUid: null,
        ),
        AuthSessionAction.sessionExpired,
      );
    });

    test('A → null με expected A → expectedSignOut', () {
      expect(
        AuthSessionPolicy.decide(
          trackedUid: 'A',
          nextUid: null,
          expectedSignOutUid: 'A',
        ),
        AuthSessionAction.expectedSignOut,
      );
    });

    test('A → null με expected B → sessionExpired', () {
      expect(
        AuthSessionPolicy.decide(
          trackedUid: 'A',
          nextUid: null,
          expectedSignOutUid: 'B',
        ),
        AuthSessionAction.sessionExpired,
      );
    });

    test('A → B χωρίς expected → accountSwitched', () {
      expect(
        AuthSessionPolicy.decide(
          trackedUid: 'A',
          nextUid: 'B',
          expectedSignOutUid: null,
        ),
        AuthSessionAction.accountSwitched,
      );
    });

    test('A → B με expected A → signedIn (η σελίδα σύνδεσης πλοηγείται)', () {
      expect(
        AuthSessionPolicy.decide(
          trackedUid: 'A',
          nextUid: 'B',
          expectedSignOutUid: 'A',
        ),
        AuthSessionAction.signedIn,
      );
    });

    test('A → A με expected A → none (token refresh δεν καταναλώνει expected)', () {
      expect(
        AuthSessionPolicy.decide(
          trackedUid: 'A',
          nextUid: 'A',
          expectedSignOutUid: 'A',
        ),
        AuthSessionAction.none,
      );
    });
  });
}
