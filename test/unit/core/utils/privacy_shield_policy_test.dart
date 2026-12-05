// ============================================================
// FILE: privacy_shield_policy_test.dart
// Path: test/unit/core/utils/privacy_shield_policy_test.dart
// Ρόλος: Tests του κανόνα καλύμματος ιδιωτικότητας (AUD-017).
// ============================================================

import 'dart:ui' show AppLifecycleState;

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/privacy_shield_policy.dart';

void main() {
  bool next(AppLifecycleState state, {bool current = false}) =>
      PrivacyShieldPolicy.obscuredAfter(state, current: current);

  group('PrivacyShieldPolicy.obscuredAfter', () {
    test('hidden → true', () {
      expect(next(AppLifecycleState.hidden), isTrue);
    });

    test('paused → true', () {
      expect(next(AppLifecycleState.paused), isTrue);
    });

    test('resumed → false (από true)', () {
      expect(next(AppLifecycleState.resumed, current: true), isFalse);
    });

    test('resumed → false (από false)', () {
      expect(next(AppLifecycleState.resumed), isFalse);
    });

    test('inactive → αμετάβλητο (true)', () {
      expect(next(AppLifecycleState.inactive, current: true), isTrue);
    });

    test('inactive → αμετάβλητο (false)', () {
      expect(next(AppLifecycleState.inactive), isFalse);
    });

    test('detached → αμετάβλητο (true)', () {
      expect(next(AppLifecycleState.detached, current: true), isTrue);
    });

    test('detached → αμετάβλητο (false)', () {
      expect(next(AppLifecycleState.detached), isFalse);
    });
  });
}
