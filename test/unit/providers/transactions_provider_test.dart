import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/providers/transactions_provider.dart';

TransactionModel _tx({
  String id = 'tx1',
  String? categoryId,
  String? subcategoryId,
  String? transferGroupId,
  double amount = 10.0,
  bool isScheduled = false,
  bool isExecuted = false,
}) {
  return TransactionModel(
    id: id,
    userId: 'u1',
    accountId: 'a1',
    categoryId: categoryId,
    subcategoryId: subcategoryId,
    transferGroupId: transferGroupId,
    amount: amount,
    date: DateTime(2026, 5, 10),
    isScheduled: isScheduled,
    isExecuted: isExecuted,
  );
}

void main() {
  group('TransactionModel.isTransfer', () {
    test('true with transfer_group_id', () {
      expect(_tx(transferGroupId: 'g1').isTransfer, isTrue);
    });

    test('false without transfer_group_id', () {
      expect(_tx(categoryId: 'c1').isTransfer, isFalse);
    });
  });

  group('TransactionModel.isIncome/isExpense', () {
    test('income needs income type and no transfer', () {
      expect(_tx(categoryId: 'c1').isIncome('income'), isTrue);
      expect(_tx(categoryId: 'c1').isIncome('expense'), isFalse);
    });

    test('expense needs expense type and no transfer', () {
      expect(_tx(categoryId: 'c1').isExpense('expense'), isTrue);
      expect(_tx(categoryId: 'c1').isExpense('income'), isFalse);
    });

    test('transfers are neither income nor expense', () {
      final t = _tx(categoryId: 'c1', transferGroupId: 'g1');
      expect(t.isIncome('income'), isFalse);
      expect(t.isExpense('expense'), isFalse);
    });

    test('null resolved type is neither (missing category)', () {
      final t = _tx();
      expect(t.isIncome(null), isFalse);
      expect(t.isExpense(null), isFalse);
    });
  });

  group('TransactionModel.isPendingScheduled — E110', () {
    test('scheduled but not executed is pending', () {
      expect(_tx(isScheduled: true).isPendingScheduled, isTrue);
    });

    test('executed scheduled is not pending', () {
      expect(
        _tx(isScheduled: true, isExecuted: true).isPendingScheduled,
        isFalse,
      );
    });

    test('missing flags (legacy) are not pending', () {
      expect(_tx().isPendingScheduled, isFalse);
    });
  });

  group('TransactionsProvider.getFilteredTransactionsForPeriod — AUD-059', () {
    TransactionsProvider seededProvider() {
      final provider = TransactionsProvider(userId: 'u1');
      provider.seedPeriodCacheForTest('TEST', [
        _tx(id: 's1', categoryId: 'c1', subcategoryId: 's1'),
        _tx(id: 's2', categoryId: 'c2', subcategoryId: 's2'),
        _tx(id: 'n1', categoryId: 'c1'),
        _tx(id: 'e1', categoryId: 'c1', subcategoryId: ''),
        _tx(id: 'n2', categoryId: 'c2'),
      ]);
      return provider;
    }

    test('empty sets return all cached transactions', () {
      final result = seededProvider().getFilteredTransactionsForPeriod('TEST');
      expect(result.map((t) => t.id), ['s1', 's2', 'n1', 'e1', 'n2']);
    });

    test('without set only returns null/empty of the selected category', () {
      final result = seededProvider().getFilteredTransactionsForPeriod(
        'TEST',
        withoutSubcategoryCategoryIds: {'c1'},
      );
      expect(result.map((t) => t.id), ['n1', 'e1']);
    });

    test('real set only excludes transactions without subcategory', () {
      final result = seededProvider().getFilteredTransactionsForPeriod(
        'TEST',
        subcategoryIds: {'s1'},
      );
      expect(result.map((t) => t.id), ['s1']);
    });

    test('both sets return the union', () {
      final result = seededProvider().getFilteredTransactionsForPeriod(
        'TEST',
        subcategoryIds: {'s1'},
        withoutSubcategoryCategoryIds: {'c2'},
      );
      expect(result.map((t) => t.id), ['s1', 'n2']);
    });

    test('stale category outside categoryIds never leaks', () {
      final result = seededProvider().getFilteredTransactionsForPeriod(
        'TEST',
        categoryIds: {'c1'},
        withoutSubcategoryCategoryIds: {'c2'},
      );
      expect(result, isEmpty);
    });
  });

  group('TransactionsProvider — E118 period leases', () {
    final start = DateTime(2026, 12, 1);
    final end = DateTime(2027, 1, 1);

    test('retain δύο φορές για ίδιο κλειδί μετρά 2 κατόχους', () {
      final provider = TransactionsProvider(userId: '');

      final first = provider.retainPeriod('P', start, end);
      final second = provider.retainPeriod('P', start, end);

      expect(provider.leaseHoldersForTest('P'), 2);
      expect(first.release(), isFalse);
      expect(provider.leaseHoldersForTest('P'), 1);
      expect(second.release(), isTrue);
      expect(provider.leaseHoldersForTest('P'), 0);

      provider.dispose();
    });

    test('retain με κενό userId δεν ανοίγει listener', () {
      final provider = TransactionsProvider(userId: '');

      final lease = provider.retainPeriod('P', start, end);

      expect(provider.hasActiveListener('P'), isFalse);
      expect(provider.leaseHoldersForTest('P'), 1);
      expect(lease.release(), isTrue);

      provider.dispose();
    });

    test('release μετά το dispose του provider είναι no-op', () {
      final provider = TransactionsProvider(userId: '');
      final lease = provider.retainPeriod('P', start, end);

      provider.dispose();

      expect(() => lease.release(), returnsNormally);
      expect(provider.leaseHoldersForTest('P'), 0);
    });

    test('clearAllCache μηδενίζει τους μετρητές', () async {
      final provider = TransactionsProvider(userId: '');
      final lease = provider.retainPeriod('P', start, end);

      await provider.clearAllCache();

      expect(provider.leaseHoldersForTest('P'), 0);
      expect(lease.release(), isFalse);

      provider.dispose();
    });
  });

  group('TransactionsProvider — E119 readiness', () {
    final start = DateTime(2026, 12, 1);
    final end = DateTime(2027, 1, 1);

    TransactionsProvider readyProvider({
      bool loading = false,
      String? error,
      bool withListener = true,
    }) {
      final provider = TransactionsProvider(userId: '');
      provider.seedPeriodCacheForTest('P', [_tx()]);
      provider.seedPeriodReadinessForTest(
        'P',
        start: start,
        end: end,
        loading: loading,
        error: error,
        withListener: withListener,
      );
      return provider;
    }

    test('true με listener/cache/range και χωρίς loading ή error', () {
      final provider = readyProvider();

      expect(provider.isPeriodReady('P', start, end), isTrue);

      provider.dispose();
    });

    test('false όσο φορτώνει, ακόμη και με cache και listener', () {
      final provider = readyProvider(loading: true);

      expect(provider.isPeriodReady('P', start, end), isFalse);

      provider.dispose();
    });

    test('false όταν υπάρχει σφάλμα, ακόμη και με cache και listener', () {
      final provider = readyProvider(error: 'boom');

      expect(provider.isPeriodReady('P', start, end), isFalse);

      provider.dispose();
    });

    test('false όταν το range δεν ταιριάζει', () {
      final provider = readyProvider();

      expect(
        provider.isPeriodReady('P', start, end.add(const Duration(days: 1))),
        isFalse,
      );

      provider.dispose();
    });
  });
}
