import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/budget_edit_policy.dart';
import 'package:family_economy/models/budget_model.dart';

BudgetModel _budget({
  required String uuid,
  required String budgetType,
  String? categoryId,
  String? subcategoryId,
  double amount = 0,
  bool isActive = true,
  bool deleted = false,
}) {
  return BudgetModel(
    uuid: uuid,
    userId: 'u1',
    budgetType: budgetType,
    categoryId: categoryId,
    subcategoryId: subcategoryId,
    periodType: 'monthly',
    startDate: DateTime(2026, 11, 1),
    endDate: DateTime(2026, 11, 30),
    amount: amount,
    isActive: isActive,
    createdAt: DateTime(2026, 10, 1),
    updatedAt: DateTime(2026, 10, 1),
    deleted: deleted,
  );
}

BudgetEditPlan _plan({
  List<BudgetEditCategoryInput>? categories,
  Map<String, double> categoryAmounts = const {},
  Map<String, double> subcategoryAmounts = const {},
  Map<String, bool> manualCategories = const {},
  List<BudgetModel> existingBudgets = const [],
}) {
  return BudgetEditPolicy.buildPlan(
    categories: categories ??
        const [
          BudgetEditCategoryInput(
            categoryId: 'c1',
            subcategoryIds: ['s1', 's2'],
          ),
        ],
    categoryAmounts: categoryAmounts,
    subcategoryAmounts: subcategoryAmounts,
    manualCategories: manualCategories,
    existingBudgets: existingBudgets,
  );
}

void main() {
  group('buildPrefill', () {
    test('διατηρεί ποσό κατηγορίας όταν δεν υπάρχουν ποσά υποκατηγοριών', () {
      final prefill = BudgetEditPolicy.buildPrefill(
        existingBudgets: [
          _budget(uuid: 'b-cat', budgetType: 'category', categoryId: 'c1', amount: 200),
        ],
      );

      expect(prefill.categoryAmounts['c1'], 200);
      expect(prefill.subcategoryAmounts, isEmpty);
      expect(prefill.manualCategories, contains('c1'));
    });

    test('το άθροισμα υποκατηγοριών υπερισχύει του ποσού κατηγορίας', () {
      final prefill = BudgetEditPolicy.buildPrefill(
        existingBudgets: [
          _budget(uuid: 'b-cat', budgetType: 'category', categoryId: 'c1', amount: 200),
          _budget(
            uuid: 'b-s1',
            budgetType: 'subcategory',
            categoryId: 'c1',
            subcategoryId: 's1',
            amount: 50,
          ),
          _budget(
            uuid: 'b-s2',
            budgetType: 'subcategory',
            categoryId: 'c1',
            subcategoryId: 's2',
            amount: 50,
          ),
        ],
      );

      expect(prefill.categoryAmounts['c1'], 100);
      expect(prefill.subcategoryAmounts['s1'], 50);
      expect(prefill.subcategoryAmounts['s2'], 50);
      expect(prefill.manualCategories, isNot(contains('c1')));
    });

    test('μηδενικό ποσό δεν σβήνει θετικό αποθηκευμένο ποσό', () {
      final prefill = BudgetEditPolicy.buildPrefill(
        existingBudgets: [
          _budget(uuid: 'b-cat', budgetType: 'category', categoryId: 'c1', amount: 200),
          _budget(
            uuid: 'b-s1',
            budgetType: 'subcategory',
            categoryId: 'c1',
            subcategoryId: 's1',
            amount: 0,
          ),
        ],
      );

      expect(prefill.categoryAmounts['c1'], 200);
      expect(prefill.manualCategories, contains('c1'));
    });

    test('αγνοεί διαγραμμένες και ανενεργές εγγραφές', () {
      final prefill = BudgetEditPolicy.buildPrefill(
        existingBudgets: [
          _budget(
            uuid: 'b-cat',
            budgetType: 'category',
            categoryId: 'c1',
            amount: 200,
            deleted: true,
          ),
          _budget(
            uuid: 'b-cat2',
            budgetType: 'category',
            categoryId: 'c2',
            amount: 90,
            isActive: false,
          ),
        ],
      );

      expect(prefill.categoryAmounts, isEmpty);
      expect(prefill.manualCategories, isEmpty);
    });
  });

  group('buildPlan', () {
    test('επιτρέπει την αποθήκευση και επαναχρησιμοποιεί το υπάρχον uuid', () {
      final plan = _plan(
        categoryAmounts: const {'c1': 200},
        manualCategories: const {'c1': true},
        existingBudgets: [
          _budget(uuid: 'b-cat', budgetType: 'category', categoryId: 'c1', amount: 200),
        ],
      );

      expect(plan.isBlocked, isFalse);
      expect(plan.rows, hasLength(1));
      expect(plan.rows.single.subcategoryId, isNull);
      expect(plan.rows.single.amount, 200);
      expect(plan.rows.single.existingUuid, 'b-cat');
      expect(plan.deleteUuids, isEmpty);
    });

    test('κενή φόρμα με παλιές εγγραφές → blocked και καμία σιωπηλή διαγραφή', () {
      final plan = _plan(
        existingBudgets: [
          _budget(uuid: 'b-cat', budgetType: 'category', categoryId: 'c1', amount: 200),
        ],
      );

      expect(plan.isBlocked, isTrue);
      expect(plan.rows, isEmpty);
      expect(plan.deleteUuids, ['b-cat']);
      expect(plan.removedCount, 1);
    });

    test('κενή φόρμα χωρίς παλιές εγγραφές → blocked χωρίς διαγραφές', () {
      final plan = _plan();

      expect(plan.isBlocked, isTrue);
      expect(plan.rows, isEmpty);
      expect(plan.deleteUuids, isEmpty);
      expect(plan.removedCount, 0);
    });

    test('delete set = παλιά μείον επαναχρησιμοποιημένα', () {
      final plan = _plan(
        categories: const [
          BudgetEditCategoryInput(categoryId: 'c1', subcategoryIds: ['s1']),
          BudgetEditCategoryInput(categoryId: 'c2', subcategoryIds: []),
        ],
        subcategoryAmounts: const {'s1': 20},
        existingBudgets: [
          _budget(uuid: 'b-cat', budgetType: 'category', categoryId: 'c1', amount: 20),
          _budget(
            uuid: 'b-s1',
            budgetType: 'subcategory',
            categoryId: 'c1',
            subcategoryId: 's1',
            amount: 20,
          ),
          _budget(uuid: 'b-c2', budgetType: 'category', categoryId: 'c2', amount: 50),
        ],
      );

      expect(plan.isBlocked, isFalse);
      expect(plan.rows.map((r) => r.existingUuid), ['b-s1', 'b-cat']);
      expect(plan.deleteUuids, ['b-c2']);
      expect(plan.removedCount, 1);
    });

    test('στρογγυλοποίηση: 0.1 + 0.2 → 0.30 στο ποσό κατηγορίας', () {
      final plan = _plan(
        subcategoryAmounts: const {'s1': 0.1, 's2': 0.2},
      );

      expect(plan.isBlocked, isFalse);
      expect(plan.rows, hasLength(3));
      expect(plan.rows[0].amount, closeTo(0.1, 0.0001));
      expect(plan.rows[1].amount, closeTo(0.2, 0.0001));
      expect(plan.rows[2].subcategoryId, isNull);
      expect(plan.rows[2].amount, closeTo(0.3, 0.0001));
    });

    test('χειροκίνητο ποσό κατηγορίας υπερισχύει και δεν αφήνει γραμμές υποκατηγοριών', () {
      final plan = _plan(
        categoryAmounts: const {'c1': 200},
        subcategoryAmounts: const {'s1': 20},
        manualCategories: const {'c1': true},
        existingBudgets: [
          _budget(
            uuid: 'b-s1',
            budgetType: 'subcategory',
            categoryId: 'c1',
            subcategoryId: 's1',
            amount: 20,
          ),
        ],
      );

      expect(plan.rows, hasLength(1));
      expect(plan.rows.single.subcategoryId, isNull);
      expect(plan.rows.single.amount, 200);
      expect(plan.deleteUuids, ['b-s1']);
    });

    test('διατηρεί total budgets που η φόρμα δεν εμφανίζει', () {
      final plan = _plan(
        categories: const [
          BudgetEditCategoryInput(categoryId: 'c1', subcategoryIds: []),
          BudgetEditCategoryInput(categoryId: 'c2', subcategoryIds: []),
        ],
        categoryAmounts: const {'c2': 50},
        manualCategories: const {'c2': true},
        existingBudgets: [
          _budget(uuid: 'b-c1', budgetType: 'category', categoryId: 'c1', amount: 100),
          _budget(uuid: 'b-total', budgetType: 'total', categoryId: null, amount: 500),
        ],
      );

      expect(plan.rows, hasLength(1));
      expect(plan.deleteUuids, ['b-c1']);
      expect(plan.deleteUuids, isNot(contains('b-total')));
    });

    test('διατηρεί υποκατηγορία εκτός της τρέχουσας λίστας', () {
      final plan = _plan(
        subcategoryAmounts: const {'s1': 20},
        existingBudgets: [
          _budget(
            uuid: 'b-s1',
            budgetType: 'subcategory',
            categoryId: 'c1',
            subcategoryId: 's1',
            amount: 20,
          ),
          _budget(
            uuid: 'b-s9',
            budgetType: 'subcategory',
            categoryId: 'c1',
            subcategoryId: 's9',
            amount: 30,
          ),
        ],
      );

      expect(plan.rows, hasLength(2));
      expect(plan.deleteUuids, isEmpty);
    });

    test('πλήρες σενάριο: δύο κατηγορίες, η μία αφαιρείται με επιβεβαίωση', () {
      final plan = _plan(
        categories: const [
          BudgetEditCategoryInput(categoryId: 'c1', subcategoryIds: ['s1']),
          BudgetEditCategoryInput(categoryId: 'c2', subcategoryIds: []),
        ],
        categoryAmounts: const {'c1': 80},
        subcategoryAmounts: const {'s1': 80},
        existingBudgets: [
          _budget(uuid: 'b-cat1', budgetType: 'category', categoryId: 'c1', amount: 80),
          _budget(
            uuid: 'b-s1',
            budgetType: 'subcategory',
            categoryId: 'c1',
            subcategoryId: 's1',
            amount: 80,
          ),
          _budget(uuid: 'b-cat2', budgetType: 'category', categoryId: 'c2', amount: 40),
        ],
      );

      expect(plan.rows, hasLength(2));
      expect(plan.rows.map((r) => r.existingUuid), ['b-s1', 'b-cat1']);
      expect(plan.deleteUuids, ['b-cat2']);
      expect(plan.removedCount, 1);
    });
  });
}
