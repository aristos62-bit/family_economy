// ============================================================
// FILE: avg_cost_calculator_test.dart
// Path: test/unit/presentation/screens/options/oil/avg_cost_calculator_test.dart
// Ρόλος: Tests καθαρών υπολογισμών E169/E177.
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/presentation/screens/options/oil/avg_cost_calculator.dart';
import 'package:family_economy/presentation/screens/options/oil/tank_calculations.dart';
import 'package:family_economy/presentation/screens/options/oil/tank_type.dart';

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

  group('deleteLitersDelta (E173)', () {
    final dec = DateTime.parse('2026-12-05T00:00:00.000Z');
    final oct = DateTime.parse('2026-10-26T00:00:00.000Z');

    test('delete νεότερης → -liters', () {
      final before = [
        _p('new', '2026-12-05T00:00:00.000Z', 600, 1.2345),
        _p('old', '2026-10-26T00:00:00.000Z', 400, 1.465),
      ];
      expect(deleteLitersDelta(before, 'new'), -600);
    });

    test('delete μη νεότερης → 0', () {
      final before = [
        _p('new', '2026-12-05T00:00:00.000Z', 600, 1.2345),
        _p('old', '2026-10-26T00:00:00.000Z', 400, 1.465),
      ];
      expect(deleteLitersDelta(before, 'old'), 0);
    });

    test('ισοπαλία ημερομηνίας: νεότερη = id φθίνουσα', () {
      final before = [
        _p('a', '2026-12-05T00:00:00.000Z', 500, 1.2),
        _p('b', '2026-12-05T00:00:00.000Z', 300, 1.3),
        _p('c', '2026-11-01T00:00:00.000Z', 100, 1.4),
      ];
      expect(deleteLitersDelta(before, 'b'), -300);
      expect(deleteLitersDelta(before, 'a'), 0);
      expect(deleteLitersDelta(before, 'c'), 0);
    });

    test('μία αγορά → -liters', () {
      final before = [
        _p('only', '2026-12-05T00:00:00.000Z', 600, 1.2345),
      ];
      expect(deleteLitersDelta(before, 'only'), -600);
    });

    test('docId εκτός λίστας → null (κανένα write)', () {
      final before = [
        _p('only', '2026-12-05T00:00:00.000Z', 600, 1.2345),
      ];
      expect(deleteLitersDelta(before, 'missing'), isNull);
      expect(deleteLitersDelta(const [], 'x'), isNull);
    });

    test('ημερομηνία null στο τέλος → νεότερη είναι η μη-null', () {
      final before = [
        _p('nodate', null, 500, 1.2),
        _p('dated', '2026-12-05T00:00:00.000Z', 300, 1.3),
      ];
      expect(deleteLitersDelta(before, 'dated'), -300);
      expect(deleteLitersDelta(before, 'nodate'), 0);
    });

    test('dec/oct σταθερές δεν επηρεάζονται', () {
      final before = [
        _p('x', dec.toIso8601String(), 100, 1.0),
        _p('y', oct.toIso8601String(), 200, 1.0),
      ];
      expect(deleteLitersDelta(before, 'x'), -100);
      expect(deleteLitersDelta(before, 'y'), 0);
    });
  });

  group('isOlderPurchaseDay (E174)', () {
    test('χωρίς τελευταία αγορά → νέα αγορά', () {
      expect(isOlderPurchaseDay(DateTime(2026, 10, 26), null), isFalse);
    });

    test('ίδια ημέρα με διαφορετική ώρα → νέα αγορά', () {
      final purchaseDate = DateTime(2026, 12, 26);
      final lastPurchaseDate = DateTime(2026, 12, 26, 18, 45);
      expect(isOlderPurchaseDay(purchaseDate, lastPurchaseDate), isFalse);
    });

    test('προηγούμενη ημέρα → παλαιότερη', () {
      expect(
        isOlderPurchaseDay(
          DateTime(2026, 10, 26),
          DateTime(2026, 12, 5, 23, 59),
        ),
        isTrue,
      );
    });

    test('επόμενη ημέρα → όχι παλαιότερη', () {
      expect(
        isOlderPurchaseDay(DateTime(2026, 12, 6), DateTime(2026, 12, 5)),
        isFalse,
      );
    });
  });

  group('computePurchaseAdd (E174)', () {
    // 100 x 100 x 100 cm → 1000 L, 1 cm = 10 L.
    final calculator = TankCalculator(
      type: TankType.rectangular,
      dim1: 100,
      dim2: 100,
      dim3: 100,
    );
    final dec5 = DateTime(2026, 12, 5);
    final oct26 = DateTime(2026, 10, 26);

    test('νέα αγορά → στάθμη, λίτρα, μέσο κόστος και ημερομηνία', () {
      final result = computePurchaseAdd(
        currentHeight: 20,
        currentLiters: 200,
        litersAtLastPurchase: 400,
        lastPurchaseDate: dec5,
        calculator: calculator,
        purchaseDate: DateTime(2026, 12, 26),
        liters: 300,
        pricePerLiter: 1.5,
        existingPrice: 1.0,
      );
      expect(result.isOlderPurchase, isFalse);
      expect(result.newLitersAtLastPurchase, 500);
      expect(result.newHeight, 50);
      expect(result.newAvgCostPerLiter, closeTo(1.3, 1e-9));
      expect(result.newLastPurchaseDate, DateTime(2026, 12, 26));
    });

    test('ίδια ημέρα → νέα αγορά (σύγκριση ανά ημέρα)', () {
      final result = computePurchaseAdd(
        currentHeight: 10,
        currentLiters: 100,
        litersAtLastPurchase: 100,
        lastPurchaseDate: DateTime(2026, 12, 26, 19, 30),
        calculator: calculator,
        purchaseDate: DateTime(2026, 12, 26),
        liters: 100,
        pricePerLiter: 2.0,
        existingPrice: 1.0,
      );
      expect(result.isOlderPurchase, isFalse);
      expect(result.newLitersAtLastPurchase, 200);
      expect(result.newHeight, 20);
      expect(result.newAvgCostPerLiter, closeTo(1.5, 1e-9));
    });

    test('χωρίς lastPurchaseDate → νέα αγορά', () {
      final result = computePurchaseAdd(
        currentHeight: 0,
        currentLiters: 0,
        litersAtLastPurchase: 0,
        lastPurchaseDate: null,
        calculator: calculator,
        purchaseDate: oct26,
        liters: 250,
        pricePerLiter: 1.4,
        existingPrice: 0,
      );
      expect(result.isOlderPurchase, isFalse);
      expect(result.newLitersAtLastPurchase, 250);
      expect(result.newHeight, 25);
      expect(result.newAvgCostPerLiter, 1.4);
      expect(result.newLastPurchaseDate, oct26);
    });

    test('παλαιότερη ημέρα → μόνο μέσο κόστος, στάθμη αμετάβλητη', () {
      final purchases = [
        _p('new', '2026-12-05T00:00:00.000Z', 300, 1.2),
        _p('old', '2026-10-26T00:00:00.000Z', 200, 1.5),
      ];
      final result = computePurchaseAdd(
        currentHeight: 40,
        currentLiters: 400,
        litersAtLastPurchase: 500,
        lastPurchaseDate: dec5,
        calculator: calculator,
        purchaseDate: oct26,
        liters: 200,
        pricePerLiter: 1.5,
        existingPrice: 0,
        purchases: purchases,
      );
      expect(result.isOlderPurchase, isTrue);
      expect(result.newHeight, 40);
      expect(result.newLitersAtLastPurchase, 500);
      expect(result.newLastPurchaseDate, dec5);
      expect(result.newAvgCostPerLiter, closeTo(1.32, 1e-9));
    });

    test('παλαιότερη ημέρα με κενό ιστορικό → μέσο κόστος 0', () {
      final result = computePurchaseAdd(
        currentHeight: 40,
        currentLiters: 400,
        litersAtLastPurchase: 500,
        lastPurchaseDate: dec5,
        calculator: calculator,
        purchaseDate: oct26,
        liters: 200,
        pricePerLiter: 1.5,
        existingPrice: 0,
        purchases: const [],
      );
      expect(result.isOlderPurchase, isTrue);
      expect(result.newHeight, 40);
      expect(result.newAvgCostPerLiter, 0);
    });

    test('όριο χωρητικότητας → περικοπή λίτρων και στάθμης', () {
      final result = computePurchaseAdd(
        currentHeight: 90,
        currentLiters: 900,
        litersAtLastPurchase: 900,
        lastPurchaseDate: dec5,
        calculator: calculator,
        purchaseDate: DateTime(2026, 12, 26),
        liters: 300,
        pricePerLiter: 1.6,
        existingPrice: 1.2,
      );
      expect(result.isOlderPurchase, isFalse);
      expect(result.newLitersAtLastPurchase, 1000);
      expect(result.newHeight, 100);
      expect(result.newAvgCostPerLiter, closeTo((900 * 1.2 + 300 * 1.6) / 1200, 1e-9));
    });

    test('legacy απόθεμα με avg 0 → χρησιμοποιεί existingPrice', () {
      final result = computePurchaseAdd(
        currentHeight: 12,
        currentLiters: 120,
        litersAtLastPurchase: 120,
        lastPurchaseDate: dec5,
        calculator: calculator,
        purchaseDate: DateTime(2026, 12, 26),
        liters: 80,
        pricePerLiter: 2.0,
        existingPrice: 1.5,
      );
      expect(result.newAvgCostPerLiter, closeTo(1.7, 1e-9));
      expect(result.newLitersAtLastPurchase, 200);
      expect(result.newHeight, 20);
    });
  });
}
