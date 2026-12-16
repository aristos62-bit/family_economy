import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/budget_batch_policy.dart';

void main() {
  group('BudgetBatchPolicy', () {
    test('όριο Firestore = 499 ops/batch', () {
      expect(BudgetBatchPolicy.maxOpsPerBatch, 499);
    });

    test('κενή λίστα → κανένα chunk', () {
      expect(BudgetBatchPolicy.chunks<int>(const []), isEmpty);
    });

    test('1 στοιχείο → ένα chunk', () {
      expect(BudgetBatchPolicy.chunks<int>([1]), [
        [1],
      ]);
    });

    test('499 στοιχεία → ένα chunk', () {
      final items = List<int>.generate(499, (i) => i);
      final chunks = BudgetBatchPolicy.chunks(items);

      expect(chunks, hasLength(1));
      expect(chunks.single, hasLength(499));
      expect(chunks.single.first, 0);
      expect(chunks.single.last, 498);
    });

    test('500 στοιχεία → 499 + 1', () {
      final items = List<int>.generate(500, (i) => i);
      final chunks = BudgetBatchPolicy.chunks(items);

      expect(chunks.map((c) => c.length), [499, 1]);
      expect(chunks[1].single, 499);
    });

    test('1000 στοιχεία → 499 + 499 + 2 με διατήρηση σειράς', () {
      final items = List<int>.generate(1000, (i) => i);
      final chunks = BudgetBatchPolicy.chunks(items);

      expect(chunks.map((c) => c.length), [499, 499, 2]);
      expect(chunks.expand((c) => c).toList(), items);
    });

    test('προσαρμοσμένο size διατηρεί σειρά', () {
      final chunks = BudgetBatchPolicy.chunks<int>(
        [1, 2, 3, 4, 5],
        size: 2,
      );

      expect(chunks, [
        [1, 2],
        [3, 4],
        [5],
      ]);
    });

    test('μη θετικό size → ArgumentError', () {
      expect(
        () => BudgetBatchPolicy.chunks<int>([1], size: 0),
        throwsArgumentError,
      );
      expect(
        () => BudgetBatchPolicy.chunks<int>([1], size: -1),
        throwsArgumentError,
      );
    });
  });
}
