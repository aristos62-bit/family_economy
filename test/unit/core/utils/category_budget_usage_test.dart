// ============================================================
// FILE: category_budget_usage_test.dart
// Path: test/unit/core/utils/category_budget_usage_test.dart
// Ρόλος: Έλεγχος του μετρητή ενεργών budgets του gate διαγραφής
// κατηγορίας/υποκατηγορίας (E150).
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/category_budget_usage.dart';

void main() {
  group('CategoryBudgetUsage.count — E150', () {
    test('strict gate: μόνο deleted == false && is_active == true', () {
      final usage = CategoryBudgetUsage.count(
        [
          {'category_id': 'c1', 'deleted': false, 'is_active': true},
          {'category_id': 'c1', 'deleted': true, 'is_active': true},
          {'category_id': 'c1', 'deleted': false, 'is_active': false},
          {'category_id': 'c1', 'deleted': false},
          {'category_id': 'c1', 'is_active': true},
        ],
        'c1',
      );

      expect(usage.total, 1);
      expect(usage.hasAny, isTrue);
    });

    test('κατηγορία: μετρά και category και subcategory budgets', () {
      final usage = CategoryBudgetUsage.count(
        [
          {
            'category_id': 'c1',
            'subcategory_id': null,
            'deleted': false,
            'is_active': true,
          },
          {
            'category_id': 'c1',
            'subcategory_id': 'sub-1',
            'deleted': false,
            'is_active': true,
          },
        ],
        'c1',
      );

      expect(usage.total, 2);
    });

    test('υποκατηγορία: απαιτεί ΚΑΙ category_id ΚΑΙ subcategory_id', () {
      final docs = [
        // σωστό ζεύγος
        {
          'category_id': 'c1',
          'subcategory_id': 'sub-1',
          'deleted': false,
          'is_active': true,
        },
        // ίδιο sub-1 σε άλλη κατηγορία — δεν πρέπει να μετρηθεί
        {
          'category_id': 'c2',
          'subcategory_id': 'sub-1',
          'deleted': false,
          'is_active': true,
        },
        // άλλη υποκατηγορία στην ίδια κατηγορία
        {
          'category_id': 'c1',
          'subcategory_id': 'sub-2',
          'deleted': false,
          'is_active': true,
        },
        // category budget χωρίς subcategory
        {
          'category_id': 'c1',
          'deleted': false,
          'is_active': true,
        },
      ];

      expect(
        CategoryBudgetUsage.count(docs, 'c1', subcategoryUuid: 'sub-1').total,
        1,
      );
      expect(
        CategoryBudgetUsage.count(docs, 'c2', subcategoryUuid: 'sub-1').total,
        1,
      );
      expect(
        CategoryBudgetUsage.count(docs, 'c2', subcategoryUuid: 'sub-9').total,
        0,
      );
    });

    test('υποκατηγορία: ανενεργό/legacy/διαγραμμένο budget δεν μπλοκάρει', () {
      final usage = CategoryBudgetUsage.count(
        [
          {
            'category_id': 'c1',
            'subcategory_id': 'sub-1',
            'deleted': false,
            'is_active': false,
          },
          {
            'category_id': 'c1',
            'subcategory_id': 'sub-1',
            'deleted': false,
          },
          {
            'category_id': 'c1',
            'subcategory_id': 'sub-1',
            'deleted': true,
            'is_active': true,
          },
        ],
        'c1',
        subcategoryUuid: 'sub-1',
      );

      expect(usage.total, 0);
      expect(usage.hasAny, isFalse);
    });

    test('κενό/μη-string category_id ή subcategory_id → εκτός', () {
      final usage = CategoryBudgetUsage.count(
        [
          {'category_id': '', 'deleted': false, 'is_active': true},
          {'category_id': 42, 'deleted': false, 'is_active': true},
          {'category_id': 'c1', 'subcategory_id': 7, 'deleted': false, 'is_active': true},
          {'category_id': 'c1', 'subcategory_id': '', 'deleted': false, 'is_active': true},
        ],
        'c1',
        subcategoryUuid: 'sub-1',
      );

      expect(usage.total, 0);
    });

    test('trim σε ids', () {
      final usage = CategoryBudgetUsage.count(
        [
          {
            'category_id': ' c1 ',
            'subcategory_id': ' sub-1 ',
            'deleted': false,
            'is_active': true,
          },
        ],
        'c1',
        subcategoryUuid: 'sub-1',
      );

      expect(usage.total, 1);
    });

    test('κενό categoryUuid → μηδέν (αμυντικά)', () {
      final usage = CategoryBudgetUsage.count(
        [
          {'category_id': 'c1', 'deleted': false, 'is_active': true},
        ],
        '   ',
      );
      expect(usage.total, 0);
    });

    test('κενή λίστα → μηδέν και το none είναι μηδενικό', () {
      final usage = CategoryBudgetUsage.count(
        const <Map<String, dynamic>>[],
        'c1',
      );
      expect(usage.total, 0);
      expect(usage.hasAny, isFalse);
      expect(CategoryBudgetUsage.none.total, 0);
      expect(CategoryBudgetUsage.none.hasAny, isFalse);
    });
  });
}
