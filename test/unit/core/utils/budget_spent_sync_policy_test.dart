import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/budget_spent_sync_policy.dart';
import 'package:family_economy/models/budget_model.dart';
import 'package:family_economy/providers/transactions_provider.dart';

BudgetModel _budget({
  String uuid = 'b1',
  String budgetType = 'category',
  String? categoryId = 'c1',
  String? subcategoryId,
  String? accountId,
  List<String>? includedAccountIds,
  List<String>? includedSubcategoryIds,
  DateTime? startDate,
  DateTime? endDate,
  bool isActive = true,
  bool deleted = false,
}) {
  return BudgetModel(
    uuid: uuid,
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
    isActive: isActive,
    createdAt: DateTime(2026, 5, 1),
    updatedAt: DateTime(2026, 5, 1),
    deleted: deleted,
  );
}

TransactionModel _tx({
  String id = 'tx1',
  String accountId = 'a1',
  String? categoryId = 'c1',
  String? subcategoryId,
  String? transferGroupId,
  double amount = 25.0,
  DateTime? date,
  String transactionType = 'expense',
  bool isScheduled = false,
  bool isExecuted = false,
}) {
  return TransactionModel(
    id: id,
    userId: 'u1',
    accountId: accountId,
    categoryId: categoryId,
    subcategoryId: subcategoryId,
    transferGroupId: transferGroupId,
    amount: amount,
    date: date ?? DateTime(2026, 5, 10),
    transactionType: transactionType,
    isScheduled: isScheduled,
    isExecuted: isExecuted,
  );
}

String _fingerprint(
  List<TransactionModel> txs, {
  List<BudgetModel>? budgets,
  String rangeKey = '2026-05-01|2026-05-31',
}) {
  return BudgetSpentSyncPolicy.buildSpentFingerprint(
    transactions: txs,
    budgets: budgets ?? [_budget()],
    rangeKey: rangeKey,
  );
}

void main() {
  group('buildSpentFingerprint', () {
    test('είναι ντετερμινιστικό για ίδια δεδομένα', () {
      final txs = [_tx(), _tx(id: 'tx2', amount: 10.0)];
      final budgets = [_budget()];

      expect(_fingerprint(txs, budgets: budgets), _fingerprint(txs, budgets: budgets));
    });

    test('δεν εξαρτάται από τη σειρά κινήσεων/budgets', () {
      final t1 = _tx();
      final t2 = _tx(id: 'tx2', amount: 10.0);
      final b1 = _budget();
      final b2 = _budget(uuid: 'b2', categoryId: 'c2');

      final a = _fingerprint([t1, t2], budgets: [b1, b2]);
      final b = _fingerprint([t2, t1], budgets: [b2, b1]);

      expect(a, b);
    });

    test('αλλάζει όταν αλλάζει μόνο η κατηγορία/υποκατηγορία/λογαριασμός/ημερομηνία/τύπος', () {
      final base = _fingerprint([_tx()]);

      expect(_fingerprint([_tx(categoryId: 'c2')]), isNot(base));
      expect(_fingerprint([_tx(subcategoryId: 's1')]), isNot(base));
      expect(_fingerprint([_tx(accountId: 'a2')]), isNot(base));
      expect(_fingerprint([_tx(date: DateTime(2026, 5, 11))]), isNot(base));
      expect(_fingerprint([_tx(transactionType: 'income')]), isNot(base));
      expect(_fingerprint([_tx(amount: 26.0)]), isNot(base));
    });

    test('αλλάζει όταν αλλάζει πεδίο του budget ή το rangeKey', () {
      final base = _fingerprint([_tx()]);

      expect(_fingerprint([_tx()], budgets: [_budget(endDate: DateTime(2026, 6, 30))]), isNot(base));
      expect(_fingerprint([_tx()], budgets: [_budget(accountId: 'a9')]), isNot(base));
      expect(_fingerprint([_tx()], budgets: [_budget(budgetType: 'total', categoryId: null)]), isNot(base));
      expect(_fingerprint([_tx()], rangeKey: 'other'), isNot(base));
    });

    test('E110: αλλάζει όταν εκτελεστεί μια προγραμματισμένη', () {
      final pending = _tx(isScheduled: true);
      final executed = _tx(isScheduled: true, isExecuted: true);

      expect(_fingerprint([pending]), isNot(_fingerprint([executed])));
    });

    test('E149: αλλάζει όταν αλλάζει μόνο το scope του budget', () {
      final base = _fingerprint([_tx()]);
      final accountScoped = _fingerprint(
        [_tx()],
        budgets: [_budget(includedAccountIds: const ['a1'])],
      );

      expect(accountScoped, isNot(base));
      expect(
        _fingerprint(
          [_tx()],
          budgets: [_budget(includedSubcategoryIds: const ['s1'])],
        ),
        isNot(base),
      );
      expect(
        _fingerprint(
          [_tx()],
          budgets: [_budget(includedAccountIds: const ['a1', 'a2'])],
        ),
        isNot(accountScoped),
      );
      // Κανονικοποιημένη σειρά → ίδιο fingerprint.
      expect(
        _fingerprint(
          [_tx()],
          budgets: [_budget(includedAccountIds: const ['a2', 'a1'])],
        ),
        _fingerprint(
          [_tx()],
          budgets: [_budget(includedAccountIds: const ['a1', 'a2'])],
        ),
      );
    });
  });

  group('shouldSyncSpent', () {
    test('datasetReady=false → κανένα sync', () {
      expect(
        BudgetSpentSyncPolicy.shouldSyncSpent(
          datasetReady: false,
          fingerprint: 'fp',
          rangeKey: 'r',
        ),
        isFalse,
      );
    });

    test('πρώτο sync (χωρίς προηγούμενο) → sync', () {
      expect(
        BudgetSpentSyncPolicy.shouldSyncSpent(
          datasetReady: true,
          fingerprint: 'fp',
          rangeKey: 'r',
        ),
        isTrue,
      );
    });

    test('ίδιο fingerprint και rangeKey → όχι sync', () {
      final fp = _fingerprint([_tx()]);

      expect(
        BudgetSpentSyncPolicy.shouldSyncSpent(
          datasetReady: true,
          fingerprint: fp,
          rangeKey: '2026-05-01|2026-05-31',
          previousFingerprint: fp,
          previousRangeKey: '2026-05-01|2026-05-31',
        ),
        isFalse,
      );
    });

    test('διαφορετικό fingerprint ή rangeKey → sync', () {
      expect(
        BudgetSpentSyncPolicy.shouldSyncSpent(
          datasetReady: true,
          fingerprint: 'fp2',
          rangeKey: 'r',
          previousFingerprint: 'fp1',
          previousRangeKey: 'r',
        ),
        isTrue,
      );

      expect(
        BudgetSpentSyncPolicy.shouldSyncSpent(
          datasetReady: true,
          fingerprint: 'fp1',
          rangeKey: 'r2',
          previousFingerprint: 'fp1',
          previousRangeKey: 'r1',
        ),
        isTrue,
      );
    });
  });
}
