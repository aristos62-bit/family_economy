// ============================================================
// FILE: stats3_policy_test.dart
// Path: test/unit/core/utils/stats3_policy_test.dart
// Ρόλος: Tests για την ημερολογιακή σύγκριση και τους κλεισμένους
// μήνες της «Σύνολα ανά Μήνα» (stats3).
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/stats3_policy.dart';

void main() {
  group('Stats3Policy.isOnOrBeforeToday', () {
    final today = DateTime(2026, 12, 8);

    test('today at 00:00 is included', () {
      expect(
        Stats3Policy.isOnOrBeforeToday(DateTime(2026, 12, 8), today),
        isTrue,
      );
    });

    test('today with time is included', () {
      expect(
        Stats3Policy.isOnOrBeforeToday(
          DateTime(2026, 12, 8, 10, 30, 45, 123),
          today,
        ),
        isTrue,
      );
    });

    test('today at end of day is included', () {
      expect(
        Stats3Policy.isOnOrBeforeToday(
          DateTime(2026, 12, 8, 23, 59, 59, 999),
          today,
        ),
        isTrue,
      );
    });

    test('yesterday is included', () {
      expect(
        Stats3Policy.isOnOrBeforeToday(DateTime(2026, 12, 7, 23, 59), today),
        isTrue,
      );
    });

    test('tomorrow at 00:00 is excluded', () {
      expect(
        Stats3Policy.isOnOrBeforeToday(DateTime(2026, 12, 9), today),
        isFalse,
      );
    });

    test('future month is excluded', () {
      expect(
        Stats3Policy.isOnOrBeforeToday(DateTime(2027, 1, 1), today),
        isFalse,
      );
    });

    test('today parameter with time is normalized', () {
      expect(
        Stats3Policy.isOnOrBeforeToday(
          DateTime(2026, 12, 8, 23, 0),
          DateTime(2026, 12, 8, 1, 0),
        ),
        isTrue,
      );
    });
  });

  group('Stats3Policy.isClosedMonth', () {
    final now = DateTime(2026, 12, 8, 10, 30);

    test('previous month is closed', () {
      expect(
        Stats3Policy.isClosedMonth(year: 2026, month: 11, now: now),
        isTrue,
      );
    });

    test('current month is not closed', () {
      expect(
        Stats3Policy.isClosedMonth(year: 2026, month: 12, now: now),
        isFalse,
      );
    });

    test('future month is not closed', () {
      expect(
        Stats3Policy.isClosedMonth(year: 2027, month: 1, now: now),
        isFalse,
      );
    });

    test('January is not closed in January', () {
      expect(
        Stats3Policy.isClosedMonth(
          year: 2026,
          month: 1,
          now: DateTime(2026, 1, 15),
        ),
        isFalse,
      );
    });

    test('previous month is closed on the first day of the month', () {
      expect(
        Stats3Policy.isClosedMonth(
          year: 2026,
          month: 11,
          now: DateTime(2026, 12, 1),
        ),
        isTrue,
      );
    });

    test('all months of a past year are closed', () {
      for (var month = 1; month <= 12; month++) {
        expect(
          Stats3Policy.isClosedMonth(year: 2025, month: month, now: now),
          isTrue,
        );
      }
    });

    test('December of a past year is closed', () {
      expect(
        Stats3Policy.isClosedMonth(year: 2025, month: 12, now: now),
        isTrue,
      );
    });

    test('future year is not closed', () {
      expect(
        Stats3Policy.isClosedMonth(year: 2027, month: 12, now: now),
        isFalse,
      );
    });
  });
}
