// ============================================================
// FILE: avg_cost_calculator_test.dart
// Path: test/unit/presentation/screens/options/oil/avg_cost_calculator_test.dart
// Ρόλος: Tests καθαρών υπολογισμών E169/E177.
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/presentation/screens/options/oil/avg_cost_calculator.dart';

OilPurchase _p(
  String id,
  String? date,
  double liters,
  double price,
) => OilPurchase(
  id: id,
  purchaseDate: date == null ? null : DateTime.parse(date),
  liters: liters,
  pricePerLiter: price,
);

void main() {
  group('computeTankFields (κοινή για edit/delete, λίστα ΜΕΤΑ την αλλαγή)', () {
    test('κενή λίστα → μηδέν και null ημερομηνία', () {
      final fields = computeTankFields(
        purchases: const [],
        currentLiters: 500,
        litersDelta: -500,
        capacity: 2000,
      );
      expect(fields.litersAtLastPurchase, 0);
      expect(fields.avgCostPerLiter, 0);
      expect(fields.lastPurchaseDate, isNull);
    });

    test('edit νεότερης: delta + μέσος όρος/ημερομηνία από τη νέα λίστα', () {
      final after = [
        _p('new', '2026-12-05T00:00:00.000Z', 700, 1.2345),
        _p('old', '2026-10-26T00:00:00.000Z', 600, 1.465),
      ];
      final fields = computeTankFields(
        purchases: after,
        currentLiters: 1222.2,
        litersDelta: 100,
        capacity: 2121,
      );
      expect(fields.litersAtLastPurchase, closeTo(1322.2, 1e-9));
      expect(fields.avgCostPerLiter, closeTo(1743.15 / 1300, 1e-9));
      expect(fields.lastPurchaseDate, DateTime.parse('2026-12-05T00:00:00.000Z'));
    });

    test('δύο διαδοχικές διορθώσεις: 600→700→750 (σενάριο 4)', () {
      final afterFirst = [
        _p('new', '2026-12-05T00:00:00.000Z', 700, 1.2345),
        _p('old', '2026-10-26T00:00:00.000Z', 600, 1.465),
      ];
      final first = computeTankFields(
        purchases: afterFirst,
        currentLiters: 1222.2,
        litersDelta: 100,
        capacity: 2121,
      );
      final afterSecond = [
        _p('new', '2026-12-05T00:00:00.000Z', 750, 1.2345),
        _p('old', '2026-10-26T00:00:00.000Z', 600, 1.465),
      ];
      final second = computeTankFields(
        purchases: afterSecond,
        currentLiters: first.litersAtLastPurchase,
        litersDelta: 50,
        capacity: 2121,
      );
      expect(first.litersAtLastPurchase, closeTo(1322.2, 1e-9));
      expect(second.litersAtLastPurchase, closeTo(1372.2, 1e-9));
      expect(second.avgCostPerLiter, closeTo(1804.875 / 1350, 1e-9));
    });

    test('fallback μέσου όρου όταν litersAtLast == 0', () {
      final fields = computeTankFields(
        purchases: [
          _p('new', '2026-12-05T00:00:00.000Z', 400, 1.30),
          _p('old', '2026-10-26T00:00:00.000Z', 600, 1.50),
        ],
        currentLiters: 0,
        litersDelta: 0,
        capacity: 2000,
      );
      expect(fields.litersAtLastPurchase, 0);
      expect(fields.avgCostPerLiter, closeTo(1420 / 1000, 1e-9));
    });

    test('clamp άνω στο capacity και κάτω στο 0', () {
      final upper = computeTankFields(
        purchases: [_p('a', '2026-12-05T00:00:00.000Z', 500, 1.2)],
        currentLiters: 1000,
        litersDelta: 200,
        capacity: 1100,
      );
      expect(upper.litersAtLastPurchase, 1100);

      final lower = computeTankFields(
        purchases: [_p('a', '2026-12-05T00:00:00.000Z', 500, 1.2)],
        currentLiters: 50,
        litersDelta: -100,
        capacity: 1100,
      );
      expect(lower.litersAtLastPurchase, 0);
    });

    test('capacity 0 δεν εφαρμόζει άνω clamp', () {
      final fields = computeTankFields(
        purchases: [_p('a', '2026-12-05T00:00:00.000Z', 500, 1.2)],
        currentLiters: 1000,
        litersDelta: 200,
        capacity: 0,
      );
      expect(fields.litersAtLastPurchase, 1200);
    });

    test('delete τελευταίας: λίστα μετά κενή → 0/null', () {
      final fields = computeTankFields(
        purchases: const [],
        currentLiters: 1222.2,
        litersDelta: -600,
        capacity: 2121,
      );
      expect(fields.litersAtLastPurchase, 0);
      expect(fields.avgCostPerLiter, 0);
      expect(fields.lastPurchaseDate, isNull);
    });

    test('delete νεότερης: delta αρνητικό και νέα ημερομηνία από τη λίστα μετά', () {
      final after = [
        _p('old', '2026-10-26T00:00:00.000Z', 600, 1.465),
      ];
      final fields = computeTankFields(
        purchases: after,
        currentLiters: 1222.2,
        litersDelta: -600,
        capacity: 2121,
      );
      expect(fields.litersAtLastPurchase, closeTo(622.2, 1e-9));
      expect(fields.avgCostPerLiter, closeTo(1.465, 1e-9));
      expect(fields.lastPurchaseDate, DateTime.parse('2026-10-26T00:00:00.000Z'));
    });

    test('μη νεότερη delete: delta 0, η λίστα μετά δίνει νεότερη', () {
      final after = [
        _p('new', '2026-12-05T00:00:00.000Z', 600, 1.30),
        _p('older2', '2026-09-01T00:00:00.000Z', 100, 1.40),
      ];
      final fields = computeTankFields(
        purchases: after,
        currentLiters: 900,
        litersDelta: 0,
        capacity: 2000,
      );
      expect(fields.litersAtLastPurchase, 900);
      expect(fields.lastPurchaseDate, DateTime.parse('2026-12-05T00:00:00.000Z'));
      expect(fields.avgCostPerLiter, closeTo((600 * 1.30 + 100 * 1.40) / 700, 1e-9));
    });

    test('ισοπαλία ημερομηνίας: id φθίνουσα και για lastPurchaseDate', () {
      final d = '2026-12-05T00:00:00.000Z';
      final fields = computeTankFields(
        purchases: [
          _p('a', d, 100, 1.0),
          _p('c', d, 100, 1.0),
          _p('b', d, 100, 1.0),
        ],
        currentLiters: 0,
        litersDelta: 0,
        capacity: 1000,
      );
      expect(fields.lastPurchaseDate, DateTime.parse(d));
      // Το id c είναι πρώτο, αλλά εδώ ελέγχεται έμμεσα μέσω editLitersDelta.
    });
  });

  group('editLitersDelta (E177)', () {
    final dec = DateTime.parse('2026-12-05T00:00:00.000Z');
    final oct = DateTime.parse('2026-10-26T00:00:00.000Z');

    test('edit νεότερης → delta new-old', () {
      final before = [
        _p('new', '2026-12-05T00:00:00.000Z', 600, 1.2345),
        _p('old', '2026-10-26T00:00:00.000Z', 600, 1.465),
      ];
      expect(editLitersDelta(before, 'new', dec, 700), 100);
    });

    test('edit μη νεότερης που μένει μη νεότερη → 0', () {
      final before = [
        _p('new', '2026-12-05T00:00:00.000Z', 600, 1.2345),
        _p('old', '2026-10-26T00:00:00.000Z', 600, 1.465),
      ];
      expect(editLitersDelta(before, 'old', oct, 700), 0);
    });

    test('E177: παλαιότερη γίνεται νεότερη → delta εφαρμόζεται', () {
      final before = [
        _p('new', '2026-12-05T00:00:00.000Z', 600, 1.2345),
        _p('old', '2026-10-26T00:00:00.000Z', 600, 1.465),
      ];
      final newDate = DateTime.parse('2026-12-26T00:00:00.000Z');
      expect(editLitersDelta(before, 'old', newDate, 700), 100);
    });

    test('νεότερη γίνεται παλαιότερη → delta εφαρμόζεται (ήταν νεότερη πριν)', () {
      final before = [
        _p('new', '2026-12-05T00:00:00.000Z', 600, 1.2345),
        _p('old', '2026-10-26T00:00:00.000Z', 600, 1.465),
      ];
      final olderDate = DateTime.parse('2026-09-01T00:00:00.000Z');
      expect(editLitersDelta(before, 'new', olderDate, 700), 100);
    });

    test('ισοπαλία ημερομηνίας: id φθίνουσα (b > a)', () {
      final before = [
        _p('a', '2026-12-05T00:00:00.000Z', 500, 1.2),
        _p('b', '2026-12-05T00:00:00.000Z', 500, 1.2),
        _p('c', '2026-11-01T00:00:00.000Z', 100, 1.3),
      ];
      // Το c με ημερομηνία ίδια με a/b παίρνει id c → νεότερο μετά.
      expect(
        editLitersDelta(before, 'c', DateTime.parse('2026-12-05T00:00:00.000Z'), 200),
        100,
      );
      // Το a δεν είναι ούτε latestBefore (b) ούτε latestAfter (b).
      expect(
        editLitersDelta(before, 'a', DateTime.parse('2026-12-05T00:00:00.000Z'), 600),
        0,
      );
      // Το b είναι νεότερο πριν και μετά.
      expect(
        editLitersDelta(before, 'b', DateTime.parse('2026-12-05T00:00:00.000Z'), 550),
        50,
      );
    });

    test('docId εκτός λίστας → null (κανένα write)', () {
      final before = [
        _p('only', '2026-12-05T00:00:00.000Z', 600, 1.2345),
      ];
      expect(editLitersDelta(before, 'missing', dec, 700), isNull);
      expect(editLitersDelta(const [], 'x', dec, 700), isNull);
    });

    test('μία αγορά → latest πριν και μετά, delta νέο-παλιό', () {
      final before = [
        _p('only', '2026-12-05T00:00:00.000Z', 600, 1.2345),
      ];
      expect(editLitersDelta(before, 'only', oct, 750), 150);
    });
  });
}
