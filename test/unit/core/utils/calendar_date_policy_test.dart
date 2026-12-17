// ============================================================
// FILE: calendar_date_policy_test.dart
// Path: test/unit/core/utils/calendar_date_policy_test.dart
// Ρόλος: E140 — ημερολογιακή αριθμητική χωρίς DST σφάλματα.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/calendar_date_policy.dart';

void main() {
  group('CalendarDatePolicy.dateOnly', () {
    test('μηδενίζει ώρα, λεπτά, δευτερόλεπτα και κλάσματα', () {
      expect(
        CalendarDatePolicy.dateOnly(DateTime(2026, 10, 25, 23, 59, 59, 999)),
        DateTime(2026, 10, 25),
      );
    });
  });

  group('CalendarDatePolicy.dayAfter', () {
    test('επιστρέφει τα μεσάνυχτα της επόμενης ημερομηνίας', () {
      expect(
        CalendarDatePolicy.dayAfter(DateTime(2026, 5, 31)),
        DateTime(2026, 6, 1),
      );
      expect(
        CalendarDatePolicy.dayAfter(DateTime(2026, 12, 31, 23, 30)),
        DateTime(2027, 1, 1),
      );
    });

    test('αλλαγή ώρας φθινοπώρου (25/10/2026): όχι 23:00 της ίδιας ημέρας', () {
      final result = CalendarDatePolicy.dayAfter(DateTime(2026, 10, 25));
      expect(result, DateTime(2026, 10, 26));
      expect(result.hour, 0);
      expect(result.minute, 0);
      expect(result.day, 26);
      expect(result.month, 10);
    });

    test('αλλαγή ώρας άνοιξης (29/3/2026): όχι 01:00 της επόμενης', () {
      final result = CalendarDatePolicy.dayAfter(DateTime(2026, 3, 29));
      expect(result, DateTime(2026, 3, 30));
      expect(result.hour, 0);
      expect(result.minute, 0);
      expect(result.day, 30);
      expect(result.month, 3);
    });

    test('η ημερομηνία εισόδου δεν αλλάζει (immutable)', () {
      final date = DateTime(2026, 10, 25, 23, 30);
      CalendarDatePolicy.dayAfter(date);
      expect(date, DateTime(2026, 10, 25, 23, 30));
    });
  });

  group('CalendarDatePolicy.addDays — E140 follow-up', () {
    test('προσθέτει ημερολογιακές ημέρες και επιστρέφει μεσάνυχτα', () {
      final result =
          CalendarDatePolicy.addDays(DateTime(2026, 12, 30, 23, 30), 6);
      expect(result, DateTime(2027, 1, 5));
      expect(result.hour, 0);
      expect(result.minute, 0);
    });

    test('αλλαγή ώρας φθινοπώρου: 10/10 + 29 = 8/11 (ημερολογιακά πεδία)', () {
      final result = CalendarDatePolicy.addDays(DateTime(2026, 10, 10), 29);
      expect(result.year, 2026);
      expect(result.month, 11);
      expect(result.day, 8);
      expect(result.hour, 0);
      expect(result.minute, 0);
    });

    test('αλλαγή ώρας άνοιξης: 28/3 + 2 = 30/3 (ημερολογιακά πεδία)', () {
      final result =
          CalendarDatePolicy.addDays(DateTime(2026, 3, 28, 14, 15), 2);
      expect(result.year, 2026);
      expect(result.month, 3);
      expect(result.day, 30);
      expect(result.hour, 0);
      expect(result.minute, 0);
    });

    test('αλλαγή μήνα/έτους: 31/12 + 1 = 1/1', () {
      expect(
        CalendarDatePolicy.addDays(DateTime(2026, 12, 31), 1),
        DateTime(2027, 1, 1),
      );
    });

    test('η ημερομηνία εισόδου δεν αλλάζει (immutable)', () {
      final date = DateTime(2026, 10, 10, 23, 59);
      CalendarDatePolicy.addDays(date, 29);
      expect(date, DateTime(2026, 10, 10, 23, 59));
    });
  });

  group('CalendarDatePolicy.startOfWeek / endOfWeek — E141', () {
    test('Δευτέρα πρωί και βράδυ → ίδιο εύρος Δευτέρας–Κυριακής', () {
      final morning = DateTime(2026, 12, 14, 8, 15);
      final evening = DateTime(2026, 12, 14, 23, 45);

      for (final now in [morning, evening]) {
        final start = CalendarDatePolicy.startOfWeek(now);
        final end = CalendarDatePolicy.endOfWeek(now);
        expect(start, DateTime(2026, 12, 14));
        expect(end, DateTime(2026, 12, 20));
        expect(start.hour, 0);
        expect(start.minute, 0);
        expect(end.hour, 0);
        expect(end.minute, 0);
      }
    });

    test('Τετάρτη → Δευτέρα της ίδιας εβδομάδας και Κυριακή', () {
      final now = DateTime(2026, 12, 16, 19, 30);
      expect(CalendarDatePolicy.startOfWeek(now), DateTime(2026, 12, 14));
      expect(CalendarDatePolicy.endOfWeek(now), DateTime(2026, 12, 20));
    });

    test('Κυριακή ανήκει στην ίδια εβδομάδα', () {
      final now = DateTime(2026, 12, 20, 22, 5);
      expect(CalendarDatePolicy.startOfWeek(now), DateTime(2026, 12, 14));
      expect(CalendarDatePolicy.endOfWeek(now), DateTime(2026, 12, 20));
    });

    test('αλλαγή μήνα/έτους (1/1/2026 → Δευτέρα 29/12/2025)', () {
      final now = DateTime(2026, 1, 1, 9, 30);
      expect(CalendarDatePolicy.startOfWeek(now), DateTime(2025, 12, 29));
      expect(CalendarDatePolicy.endOfWeek(now), DateTime(2026, 1, 4));
    });

    test('εβδομάδα αλλαγής ώρας άνοιξης: μεσάνυχτα χωρίς +24h', () {
      final now = DateTime(2026, 3, 25, 18, 20);
      final start = CalendarDatePolicy.startOfWeek(now);
      final end = CalendarDatePolicy.endOfWeek(now);
      expect(start, DateTime(2026, 3, 23));
      expect(end, DateTime(2026, 3, 29));
      expect(start.hour, 0);
      expect(end.hour, 0);
    });
  });
}
