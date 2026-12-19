import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/models/budget_model.dart';
import 'package:family_economy/providers/transactions_provider.dart';

BudgetModel _budget({
  required String budgetType,
  String? categoryId,
  String? subcategoryId,
  String? accountId,
  List<String>? includedAccountIds,
  List<String>? includedSubcategoryIds,
  DateTime? startDate,
  DateTime? endDate,
}) {
  return BudgetModel(
    uuid: 'b1',
    userId: 'u1',
    budgetType: budgetType,
    categoryId: categoryId,
    subcategoryId: subcategoryId,
    accountId: accountId,
    includedAccountIds: includedAccountIds,
    includedSubcategoryIds: includedSubcategoryIds,
    periodType: 'monthly',
    startDate: startDate ?? DateTime(2026, 5, 1),
    endDate: endDate ?? DateTime(2026, 5, 31),
    amount: 500.0,
    createdAt: DateTime(2026, 5, 1),
    updatedAt: DateTime(2026, 5, 1),
  );
}

TransactionModel _tx({
  String? categoryId,
  String? subcategoryId,
  String accountId = 'a1',
  DateTime? date,
}) {
  return TransactionModel(
    id: 'tx1',
    userId: 'u1',
    accountId: accountId,
    categoryId: categoryId,
    subcategoryId: subcategoryId,
    amount: 25.0,
    date: date ?? DateTime(2026, 5, 10),
  );
}

void main() {
  group('BudgetModel.matchesTransaction — category', () {
    test('matches same category', () {
      final b = _budget(budgetType: 'category', categoryId: 'c1');
      expect(b.matchesTransaction(_tx(categoryId: 'c1', subcategoryId: 's1')), isTrue);
    });

    test('rejects other category', () {
      final b = _budget(budgetType: 'category', categoryId: 'c1');
      expect(b.matchesTransaction(_tx(categoryId: 'c2')), isFalse);
    });
  });

  group('BudgetModel.matchesTransaction — subcategory', () {
    test('matches exact category+subcategory', () {
      final b = _budget(budgetType: 'subcategory', categoryId: 'c1', subcategoryId: 's1');
      expect(b.matchesTransaction(_tx(categoryId: 'c1', subcategoryId: 's1')), isTrue);
    });

    test('rejects same category without subcategory', () {
      final b = _budget(budgetType: 'subcategory', categoryId: 'c1', subcategoryId: 's1');
      expect(b.matchesTransaction(_tx(categoryId: 'c1')), isFalse);
    });
  });

  group('BudgetModel.matchesTransaction — total/account/date', () {
    test('total matches any category', () {
      final b = _budget(budgetType: 'total');
      expect(b.matchesTransaction(_tx(categoryId: 'whatever')), isTrue);
    });

    test('respects account filter', () {
      final b = _budget(budgetType: 'total', accountId: 'a1');
      expect(b.matchesTransaction(_tx(accountId: 'a1')), isTrue);
      expect(b.matchesTransaction(_tx(accountId: 'a2')), isFalse);
    });

    test('boundaries are inclusive', () {
      final b = _budget(budgetType: 'total');
      expect(b.matchesTransaction(_tx(date: DateTime(2026, 5, 1))), isTrue);
      expect(b.matchesTransaction(_tx(date: DateTime(2026, 5, 31))), isTrue);
    });

    test('includes the whole end date, even 23:59 (E101)', () {
      final b = _budget(budgetType: 'total');
      expect(
        b.matchesTransaction(_tx(date: DateTime(2026, 5, 31, 23, 59))),
        isTrue,
      );
      expect(
        b.matchesTransaction(_tx(date: DateTime(2026, 5, 31, 23, 59, 59))),
        isTrue,
      );
      expect(
        b.matchesTransaction(_tx(date: DateTime(2026, 6, 1, 0, 0))),
        isFalse,
      );
    });

    test('E140: συμπεριλαμβάνει όλη την ημέρα αλλαγής ώρας (25/10/2026)', () {
      final b = _budget(
        budgetType: 'total',
        startDate: DateTime(2026, 10, 25),
        endDate: DateTime(2026, 10, 25),
      );
      expect(
        b.matchesTransaction(_tx(date: DateTime(2026, 10, 25, 23, 30))),
        isTrue,
      );
      expect(
        b.matchesTransaction(_tx(date: DateTime(2026, 10, 26, 0, 0))),
        isFalse,
      );
    });

    test('rejects out-of-range dates', () {
      final b = _budget(budgetType: 'total');
      expect(b.matchesTransaction(_tx(date: DateTime(2026, 4, 30))), isFalse);
      expect(b.matchesTransaction(_tx(date: DateTime(2026, 6, 1))), isFalse);
    });
  });

  group('BudgetModel.toMap — audit timestamps', () {
    test('create includes created_at and updated_at as FieldValue', () {
      final map = _budget(budgetType: 'category', categoryId: 'c1')
          .toMap(forCreate: true);

      expect(map['created_at'], isA<FieldValue>());
      expect(map['updated_at'], isA<FieldValue>());
      expect(map['created_at'], isNot(isA<Timestamp>()));
      expect(map['updated_at'], isNot(isA<Timestamp>()));
    });

    test('update omits created_at and always stamps updated_at', () {
      final map = _budget(budgetType: 'category', categoryId: 'c1').toMap();

      expect(map.containsKey('created_at'), isFalse);
      expect(map['updated_at'], isA<FieldValue>());
    });

    test('start_date/end_date stay YYYY-MM-DD strings', () {
      final map = _budget(budgetType: 'total').toMap(forCreate: true);

      expect(map['start_date'], '2026-05-01');
      expect(map['end_date'], '2026-05-31');
    });
  });

  group('BudgetModel.withGroupIdentity — E136', () {
    test('μεταφέρει ταυτότητα, καθαρίζει nullable και κρατά uuid/ποσό', () {
      final original = BudgetModel(
        uuid: 'b-old',
        userId: 'u1',
        name: 'Παλιό',
        budgetType: 'subcategory',
        categoryId: 'c1',
        subcategoryId: 's1',
        accountId: 'a1',
        periodType: 'monthly',
        startDate: DateTime(2026, 11, 1, 15, 30),
        endDate: DateTime(2026, 11, 30, 9),
        amount: 120,
        currency: 'EUR',
        alertThreshold: 75,
        allowOverspend: false,
        isActive: true,
        createdAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 10, 1),
        lastModifiedDeviceId: 'dev-1',
      );
      final moved = original.withGroupIdentity(
        name: null,
        accountId: null,
        periodType: 'yearly',
        startDate: DateTime(2027, 1, 1, 18, 45),
        endDate: DateTime(2027, 12, 31, 6),
        updatedAt: DateTime(2026, 12, 16),
      );

      expect(moved.uuid, 'b-old');
      expect(moved.userId, 'u1');
      expect(moved.name, isNull);
      expect(moved.accountId, isNull);
      expect(moved.periodType, 'yearly');
      expect(moved.startDate, DateTime(2027, 1, 1));
      expect(moved.endDate, DateTime(2027, 12, 31));
      expect(moved.budgetType, 'subcategory');
      expect(moved.categoryId, 'c1');
      expect(moved.subcategoryId, 's1');
      expect(moved.amount, 120);
      expect(moved.currency, 'EUR');
      expect(moved.alertThreshold, 75);
      expect(moved.allowOverspend, isFalse);
      expect(moved.isActive, isTrue);
      expect(moved.createdAt, DateTime(2026, 10, 1));
      expect(moved.updatedAt, DateTime(2026, 12, 16));
      expect(moved.lastModifiedDeviceId, 'dev-1');
      expect(moved.deleted, isFalse);
    });
  });

  group('E149 — scope λογαριασμών/υποκατηγοριών', () {
    test('normalizeIdList: κενή/null/whitespace/__none__ → null', () {
      expect(BudgetModel.normalizeIdList(null), isNull);
      expect(BudgetModel.normalizeIdList(const <String>[]), isNull);
      expect(
        BudgetModel.normalizeIdList(const <String>['  ', '', '__none__']),
        isNull,
      );
      expect(
        BudgetModel.normalizeIdList(
          const <String>['b', 'a', 'a', ' ', '__none__'],
        ),
        <String>['a', 'b'],
      );
    });

    test('constructor κανονικοποιεί τα scope πεδία', () {
      final b = _budget(
        budgetType: 'category',
        categoryId: 'c1',
        includedAccountIds: const <String>['a2', 'a1', 'a1'],
        includedSubcategoryIds: const <String>['s2', '__none__'],
      );
      expect(b.includedAccountIds, <String>['a1', 'a2']);
      expect(b.includedSubcategoryIds, <String>['s2']);
    });

    test('toMap γράφει τα scope πεδία μόνο όταν υπάρχουν', () {
      final plain = _budget(
        budgetType: 'category',
        categoryId: 'c1',
        includedAccountIds: const <String>[],
      ).toMap();
      expect(plain.containsKey('included_account_ids'), isFalse);
      expect(plain.containsKey('included_subcategory_ids'), isFalse);

      final scoped = _budget(
        budgetType: 'category',
        categoryId: 'c1',
        includedAccountIds: const <String>['a1'],
        includedSubcategoryIds: const <String>['s1'],
      ).toMap();
      expect(scoped['included_account_ids'], <String>['a1']);
      expect(scoped['included_subcategory_ids'], <String>['s1']);
    });

    test('fromFirestore διαβάζει scope και αγνοεί μη-string στοιχεία', () async {
      final db = FakeFirebaseFirestore();
      final ref = db
          .collection('users')
          .doc('u1')
          .collection('budgets')
          .doc('b1');
      await ref.set(<String, dynamic>{
        'user_id': 'u1',
        'budget_type': 'category',
        'category_id': 'c1',
        'included_account_ids': <dynamic>['a1', 7, 'a2'],
        'included_subcategory_ids': <dynamic>['s1'],
        'period_type': 'monthly',
        'start_date': '2026-05-01',
        'end_date': '2026-05-31',
        'amount': 100,
      });
      final b = BudgetModel.fromFirestore(await ref.get());
      expect(b.includedAccountIds, <String>['a1', 'a2']);
      expect(b.includedSubcategoryIds, <String>['s1']);
    });

    test('copyWith και withGroupIdentity διατηρούν scope', () {
      final b = _budget(
        budgetType: 'category',
        categoryId: 'c1',
        includedAccountIds: const <String>['a1'],
        includedSubcategoryIds: const <String>['s1'],
      );
      final copied = b.copyWith(amount: 999);
      expect(copied.includedAccountIds, <String>['a1']);
      expect(copied.includedSubcategoryIds, <String>['s1']);

      final moved = b.withGroupIdentity(
        name: 'Νέο',
        accountId: 'a1',
        periodType: 'yearly',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 12, 31),
        updatedAt: DateTime(2026, 12, 19),
      );
      expect(moved.includedAccountIds, <String>['a1']);
      expect(moved.includedSubcategoryIds, <String>['s1']);

      final cleared = b.withGroupIdentity(
        name: 'Νέο',
        accountId: 'a2',
        periodType: 'yearly',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 12, 31),
        updatedAt: DateTime(2026, 12, 19),
        clearAccountScope: true,
      );
      expect(cleared.includedAccountIds, isNull);
      expect(cleared.includedSubcategoryIds, <String>['s1']);
    });

    test('account scope: ταιριάζει μόνο επιλεγμένους λογαριασμούς', () {
      final b = _budget(
        budgetType: 'total',
        includedAccountIds: const <String>['a1', 'a3'],
      );
      expect(b.matchesTransaction(_tx(accountId: 'a1')), isTrue);
      expect(b.matchesTransaction(_tx(accountId: 'a3')), isTrue);
      expect(b.matchesTransaction(_tx(accountId: 'a2')), isFalse);
    });

    test('accountId + includedAccountIds = τομή', () {
      final b = _budget(
        budgetType: 'total',
        accountId: 'a1',
        includedAccountIds: const <String>['a1', 'a2'],
      );
      expect(b.matchesTransaction(_tx(accountId: 'a1')), isTrue);
      expect(b.matchesTransaction(_tx(accountId: 'a2')), isFalse);
    });

    test('category subcategory scope: μόνο επιλεγμένες, χωρίς «χωρίς υποκ.»',
        () {
      final b = _budget(
        budgetType: 'category',
        categoryId: 'c1',
        includedSubcategoryIds: const <String>['s1', 's2'],
      );
      expect(
        b.matchesTransaction(_tx(categoryId: 'c1', subcategoryId: 's1')),
        isTrue,
      );
      expect(
        b.matchesTransaction(_tx(categoryId: 'c1', subcategoryId: 's3')),
        isFalse,
      );
      expect(b.matchesTransaction(_tx(categoryId: 'c1')), isFalse);
      expect(
        b.matchesTransaction(_tx(categoryId: 'c2', subcategoryId: 's1')),
        isFalse,
      );
    });

    test('category χωρίς subcategory scope μετρά και χωρίς υποκατηγορία', () {
      final b = _budget(budgetType: 'category', categoryId: 'c1');
      expect(b.matchesTransaction(_tx(categoryId: 'c1')), isTrue);
      expect(
        b.matchesTransaction(_tx(categoryId: 'c1', subcategoryId: 's1')),
        isTrue,
      );
    });

    test('subcategory budget αγνοεί includedSubcategoryIds αλλά σέβεται account scope',
        () {
      final b = _budget(
        budgetType: 'subcategory',
        categoryId: 'c1',
        subcategoryId: 's1',
        includedAccountIds: const <String>['a1'],
        includedSubcategoryIds: const <String>['s2'],
      );
      expect(
        b.matchesTransaction(
          _tx(accountId: 'a1', categoryId: 'c1', subcategoryId: 's1'),
        ),
        isTrue,
      );
      expect(
        b.matchesTransaction(
          _tx(accountId: 'a2', categoryId: 'c1', subcategoryId: 's1'),
        ),
        isFalse,
      );
    });
  });
}
