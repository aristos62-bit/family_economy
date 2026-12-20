import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/budget_edit_policy.dart';
import 'package:family_economy/models/budget_model.dart';

BudgetModel _budget({
  required String uuid,
  required String budgetType,
  String? name = 'Δοκιμή',
  String? categoryId,
  String? subcategoryId,
  String? accountId,
  List<String>? includedAccountIds,
  List<String>? includedSubcategoryIds,
  DateTime? startDate,
  DateTime? endDate,
  double amount = 0,
  bool isActive = true,
  bool deleted = false,
}) {
  return BudgetModel(
    uuid: uuid,
    userId: 'u1',
    name: name,
    budgetType: budgetType,
    categoryId: categoryId,
    subcategoryId: subcategoryId,
    accountId: accountId,
    includedAccountIds: includedAccountIds,
    includedSubcategoryIds: includedSubcategoryIds,
    periodType: 'monthly',
    startDate: startDate ?? DateTime(2026, 11, 1),
    endDate: endDate ?? DateTime(2026, 11, 30),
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

  group('groupActionMembers', () {
    test('επιστρέφει μόνο μέλη ίδιας ομάδας και αποκλείει legacy total', () {
      final anchor = _budget(
        uuid: 'b-cat',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Ομάδα',
        accountId: 'a1',
      );
      final members = BudgetEditPolicy.groupActionMembers(
        budgets: [
          anchor,
          _budget(
            uuid: 'b-sub',
            budgetType: 'subcategory',
            categoryId: 'c1',
            subcategoryId: 's1',
            name: 'Ομάδα',
            accountId: 'a1',
          ),
          _budget(
            uuid: 'b-total',
            budgetType: 'total',
            name: 'Ομάδα',
            accountId: 'a1',
          ),
          _budget(
            uuid: 'b-other-name',
            budgetType: 'category',
            categoryId: 'c2',
            name: 'Άλλη ομάδα',
            accountId: 'a1',
          ),
          _budget(
            uuid: 'b-other-account',
            budgetType: 'category',
            categoryId: 'c3',
            name: 'Ομάδα',
            accountId: null,
          ),
          _budget(
            uuid: 'b-other-dates',
            budgetType: 'category',
            categoryId: 'c4',
            name: 'Ομάδα',
            accountId: 'a1',
            endDate: DateTime(2026, 12, 31),
          ),
          _budget(
            uuid: 'b-inactive',
            budgetType: 'category',
            categoryId: 'c5',
            name: 'Ομάδα',
            accountId: 'a1',
            isActive: false,
          ),
          _budget(
            uuid: 'b-deleted',
            budgetType: 'category',
            categoryId: 'c6',
            name: 'Ομάδα',
            accountId: 'a1',
            deleted: true,
          ),
        ],
        anchor: anchor,
      );

      expect(members.map((b) => b.uuid), ['b-cat', 'b-sub']);
    });
  });

  group('E151 groupKey / groupActionMembers', () {
    test('σταθερό κλειδί από όνομα/accountId/ημερολογιακές ημέρες', () {
      final base = _budget(
        uuid: 'b1',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Ομάδα',
        accountId: 'a1',
        startDate: DateTime(2026, 12, 1, 8, 30),
        endDate: DateTime(2026, 12, 31, 22),
      );
      final sameCalendarDay = _budget(
        uuid: 'b2',
        budgetType: 'subcategory',
        categoryId: 'c1',
        subcategoryId: 's1',
        name: 'Ομάδα',
        accountId: 'a1',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
      );
      expect(
        BudgetEditPolicy.groupKey(sameCalendarDay),
        BudgetEditPolicy.groupKey(base),
      );

      final otherAccount = _budget(
        uuid: 'b3',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Ομάδα',
        accountId: 'a2',
        startDate: DateTime(2026, 12, 1, 8, 30),
        endDate: DateTime(2026, 12, 31, 22),
      );
      expect(
        BudgetEditPolicy.groupKey(otherAccount),
        isNot(BudgetEditPolicy.groupKey(base)),
      );

      final allAccounts = _budget(
        uuid: 'b4',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Ομάδα',
        accountId: null,
        startDate: DateTime(2026, 12, 1, 8, 30),
        endDate: DateTime(2026, 12, 31, 22),
      );
      expect(
        BudgetEditPolicy.groupKey(allAccounts),
        isNot(BudgetEditPolicy.groupKey(base)),
      );

      final otherDay = _budget(
        uuid: 'b5',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Ομάδα',
        accountId: 'a1',
        startDate: DateTime(2026, 12, 2, 8, 30),
        endDate: DateTime(2026, 12, 31, 22),
      );
      expect(
        BudgetEditPolicy.groupKey(otherDay),
        isNot(BudgetEditPolicy.groupKey(base)),
      );
    });

    test('ανώνυμο και επώνυμο «Προϋπολογισμός» δεν ταυτίζονται', () {
      final unnamed = _budget(
        uuid: 'b1',
        budgetType: 'category',
        categoryId: 'c1',
        name: null,
      );
      final empty = _budget(
        uuid: 'b2',
        budgetType: 'category',
        categoryId: 'c1',
        name: '',
      );
      final literal = _budget(
        uuid: 'b3',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Προϋπολογισμός',
      );
      expect(
        BudgetEditPolicy.groupKey(empty),
        BudgetEditPolicy.groupKey(unnamed),
      );
      expect(
        BudgetEditPolicy.groupKey(literal),
        isNot(BudgetEditPolicy.groupKey(unnamed)),
      );
    });

    test(
      'groupActionMembers: ίδιο κλειδί — null/κενό όνομα μαζί, άλλο όνομα/λογαριασμός έξω',
      () {
        final anchor = _budget(
          uuid: 'b-anchor',
          budgetType: 'category',
          categoryId: 'c1',
          name: null,
          accountId: null,
        );
        final members = BudgetEditPolicy.groupActionMembers(
          budgets: [
            anchor,
            _budget(
              uuid: 'b-empty-name',
              budgetType: 'category',
              categoryId: 'c1',
              name: '',
              accountId: null,
            ),
            _budget(
              uuid: 'b-same-day-time',
              budgetType: 'subcategory',
              categoryId: 'c1',
              subcategoryId: 's1',
              name: null,
              accountId: null,
              startDate: DateTime(2026, 11, 1, 12),
              endDate: DateTime(2026, 11, 30, 23),
            ),
            _budget(
              uuid: 'b-literal',
              budgetType: 'category',
              categoryId: 'c1',
              name: 'Προϋπολογισμός',
              accountId: null,
            ),
            _budget(
              uuid: 'b-account',
              budgetType: 'category',
              categoryId: 'c1',
              name: null,
              accountId: 'a1',
            ),
          ],
          anchor: anchor,
        );
        expect(
          members.map((b) => b.uuid),
          ['b-anchor', 'b-empty-name', 'b-same-day-time'],
        );
      },
    );
  });

  group('E136 preserved → νέα ταυτότητα ομάδας', () {
    test('buildPlan εκθέτει τα preserved που δεν αναπαριστά η φόρμα', () {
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
          _budget(uuid: 'b-total', budgetType: 'total', amount: 500),
        ],
      );

      expect(plan.rows.map((r) => r.existingUuid), ['b-s1', null]);
      expect(plan.preserved.map((b) => b.uuid), ['b-s9']);
      expect(plan.deleteUuids, isEmpty);
    });

    test('legacy total: όχι στα preserved, όχι στα carried, όχι στα deletes',
        () {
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
            uuid: 'b-total',
            budgetType: 'total',
            amount: 500,
            name: 'Παλιό',
            accountId: 'a1',
          ),
        ],
      );
      final identity = BudgetEditGroupIdentity(
        name: 'Νέο Όνομα',
        accountId: 'a2',
        periodType: 'yearly',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 12, 31),
      );

      final carried = BudgetEditPolicy.carryPreservedToGroup(
        preserved: [
          ...plan.preserved,
          // Αμυντικός έλεγχος: ακόμη κι αν δοθεί total, δεν μεταφέρεται.
          _budget(
            uuid: 'b-total-extra',
            budgetType: 'total',
            amount: 100,
          ),
        ],
        identity: identity,
        updatedAt: DateTime(2026, 12, 17),
      );

      expect(plan.preserved.map((b) => b.uuid), isNot(contains('b-total')));
      expect(carried.map((b) => b.uuid), isNot(contains('b-total')));
      expect(carried.map((b) => b.uuid), isNot(contains('b-total-extra')));
      expect(plan.deleteUuids, isNot(contains('b-total')));
      expect(plan.deleteUuids, isNot(contains('b-total-extra')));
    });

    test('αλλαγή ονόματος/λογαριασμού/ημερομηνιών μεταφέρει preserved με ίδιο uuid', () {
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
            name: 'Παλιό',
            accountId: 'a1',
          ),
          _budget(
            uuid: 'b-total',
            budgetType: 'total',
            amount: 500,
            name: 'Παλιό',
            accountId: 'a1',
          ),
        ],
      );
      final newIdentity = BudgetEditGroupIdentity(
        name: 'Νέο Όνομα',
        accountId: 'a2',
        periodType: 'yearly',
        startDate: DateTime(2027, 1, 1, 15, 30),
        endDate: DateTime(2027, 12, 31, 9),
      );
      final updatedAt = DateTime(2026, 12, 16, 10);

      final carried = BudgetEditPolicy.carryPreservedToGroup(
        preserved: plan.preserved,
        identity: newIdentity,
        updatedAt: updatedAt,
      );

      expect(carried.map((b) => b.uuid), ['b-s9']);
      expect(plan.deleteUuids, isNot(contains('b-s9')));
      expect(plan.deleteUuids, isNot(contains('b-total')));
      for (final b in carried) {
        expect(b.name, 'Νέο Όνομα');
        expect(b.accountId, 'a2');
        expect(b.periodType, 'yearly');
        expect(b.startDate, DateTime(2027, 1, 1));
        expect(b.endDate, DateTime(2027, 12, 31));
        expect(b.startDate.hour, 0);
        expect(b.endDate.hour, 0);
        expect(b.updatedAt, updatedAt);
        expect(b.createdAt, DateTime(2026, 10, 1));
      }
      expect(carried[0].budgetType, 'subcategory');
      expect(carried[0].categoryId, 'c1');
      expect(carried[0].subcategoryId, 's9');
      expect(carried[0].amount, 30);
    });

    test('χωρίς αλλαγή identity → καμία μεταφορά (αμετάβλητα)', () {
      final preserved = [
        _budget(
          uuid: 'b-s9',
          budgetType: 'subcategory',
          categoryId: 'c1',
          subcategoryId: 's9',
          amount: 30,
          name: 'Ομάδα',
          accountId: 'a1',
        ),
      ];
      final sameIdentity = BudgetEditGroupIdentity(
        name: 'Ομάδα',
        accountId: 'a1',
        periodType: 'monthly',
        startDate: DateTime(2026, 11, 1, 18, 45),
        endDate: DateTime(2026, 11, 30, 7),
      );

      expect(sameIdentity.matches(preserved.single), isTrue);
      expect(
        BudgetEditPolicy.carryPreservedToGroup(
          preserved: preserved,
          identity: sameIdentity,
          updatedAt: DateTime(2026, 12, 16),
        ),
        isEmpty,
      );
    });

    test('καθαρίζει name/accountId σε null όταν η νέα ομάδα δεν έχει', () {
      final old = _budget(
        uuid: 'b-old',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Παλιό',
        accountId: 'a1',
      );
      final identity = BudgetEditGroupIdentity(
        name: null,
        accountId: null,
        periodType: 'monthly',
        startDate: DateTime(2026, 11, 1),
        endDate: DateTime(2026, 11, 30),
      );

      final carried = BudgetEditPolicy.carryPreservedToGroup(
        preserved: [old],
        identity: identity,
        updatedAt: DateTime(2026, 12, 16),
      );

      expect(carried, hasLength(1));
      expect(carried.single.uuid, 'b-old');
      expect(carried.single.name, isNull);
      expect(carried.single.accountId, isNull);
    });

    test('E149: carryPreservedToGroup διατηρεί scope όταν ο λογαριασμός μένει ίδιος',
        () {
      final old = _budget(
        uuid: 'b-old',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Παλιό',
        accountId: 'a1',
        includedAccountIds: const ['a1', 'a2'],
        includedSubcategoryIds: const ['s1'],
      );
      final identity = BudgetEditGroupIdentity(
        name: 'Νέο Όνομα',
        accountId: 'a1',
        periodType: 'yearly',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 12, 31),
      );

      final carried = BudgetEditPolicy.carryPreservedToGroup(
        preserved: [old],
        identity: identity,
        updatedAt: DateTime(2026, 12, 19),
      );

      expect(carried, hasLength(1));
      expect(carried.single.includedAccountIds, ['a1', 'a2']);
      expect(carried.single.includedSubcategoryIds, ['s1']);
    });

    test('E149: carryPreservedToGroup καθαρίζει account scope όταν αλλάζει λογαριασμός',
        () {
      final old = _budget(
        uuid: 'b-old',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Παλιό',
        accountId: 'a1',
        includedAccountIds: const ['a1', 'a2'],
        includedSubcategoryIds: const ['s1'],
      );
      final identity = BudgetEditGroupIdentity(
        name: 'Νέο Όνομα',
        accountId: 'a2',
        periodType: 'yearly',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 12, 31),
      );

      final carried = BudgetEditPolicy.carryPreservedToGroup(
        preserved: [old],
        identity: identity,
        updatedAt: DateTime(2026, 12, 19),
      );

      expect(carried, hasLength(1));
      expect(carried.single.includedAccountIds, isNull);
      expect(carried.single.includedSubcategoryIds, ['s1']);
    });
  });

  group('E138 totalUsed / totalUsedCents', () {
    test('300+300 υποκατηγορίες → 600 (όχι 1200)', () {
      final categories = {'c1': 600.0};
      expect(
        BudgetEditPolicy.totalUsed(categoryAmounts: categories),
        600,
      );
      expect(
        BudgetEditPolicy.totalUsedCents(categoryAmounts: categories),
        60000,
      );
    });

    test('manual κατηγορία χωρίς υποκατηγορίες → μόνο το ποσό της', () {
      expect(
        BudgetEditPolicy.totalUsed(categoryAmounts: const {'c1': 500.0}),
        500,
      );
    });

    test('πολλές κατηγορίες αθροίζονται και σε cents χωρίς σφάλμα', () {
      const categories = {'c1': 199.99, 'c2': 0.01, 'c3': 300.0};
      expect(
        BudgetEditPolicy.totalUsedCents(categoryAmounts: categories),
        50000,
      );
      expect(BudgetEditPolicy.totalUsed(categoryAmounts: categories), 500);
    });

    test('φίλτρο κατηγορίας περιορίζει το σύνολο σε αυτήν', () {
      const categories = {'c1': 600.0, 'c2': 250.0};
      expect(
        BudgetEditPolicy.totalUsed(
          categoryAmounts: categories,
          categoryFilter: 'c2',
        ),
        250,
      );
    });

    test('αγνοεί μη θετικά/μη πεπερασμένα ποσά', () {
      const categories = {
        'c1': 100.0,
        'c2': -50.0,
        'c3': double.nan,
        'c4': 0.0,
      };
      expect(
        BudgetEditPolicy.totalUsedCents(categoryAmounts: categories),
        10000,
      );
    });
  });
}
