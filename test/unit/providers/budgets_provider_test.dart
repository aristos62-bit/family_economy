// ============================================================
// FILE: budgets_provider_test.dart
// Path: test/unit/providers/budgets_provider_test.dart
// Ρόλος: Provider-level tests του BudgetsProvider με FakeFirebaseFirestore.
// - E137: κανένας αυτόματος καθαρισμός ορφανών subcategory budgets.
// - E139: typed έκβαση, chunks ≤499, timeouts, rollback guard, banner.
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/models/budget_model.dart';
import 'package:family_economy/providers/budgets_provider.dart';
import 'package:family_economy/providers/transactions_provider.dart';

void main() {
  const userId = 'u1';

  late FakeFirebaseFirestore db;
  BudgetsProvider? provider;

  DocumentReference<Map<String, dynamic>> budgetRef(String uuid) => db
      .collection('users')
      .doc(userId)
      .collection('budgets')
      .doc(uuid);

  BudgetModel model({
    required String uuid,
    String budgetType = 'category',
    String? categoryId = 'c1',
    String? subcategoryId,
    String? accountId,
    double amount = 100,
    DateTime? startDate,
    DateTime? endDate,
    String? name = 'Δοκιμή',
  }) {
    return BudgetModel(
      uuid: uuid,
      userId: userId,
      name: name,
      budgetType: budgetType,
      categoryId: categoryId,
      subcategoryId: subcategoryId,
      accountId: accountId,
      periodType: 'monthly',
      startDate: startDate ?? DateTime(2026, 12, 1),
      endDate: endDate ?? DateTime(2026, 12, 31),
      amount: amount,
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    );
  }

  TransactionModel tx({double amount = 25, String categoryId = 'c1'}) {
    return TransactionModel(
      id: 'tx1',
      userId: userId,
      accountId: 'a1',
      categoryId: categoryId,
      amount: amount,
      date: DateTime(2026, 12, 10),
      rawType: 'expense',
    );
  }

  Future<void> seedBudget(
    String uuid, {
    String budgetType = 'subcategory',
    String? categoryId = 'c1',
    String? subcategoryId = 's1',
    double amount = 100,
    bool isActive = true,
    bool deleted = false,
    String startDate = '2026-12-01',
    String endDate = '2026-12-31',
  }) {
    return budgetRef(uuid).set(<String, dynamic>{
      'user_id': userId,
      'name': 'Δοκιμή',
      'budget_type': budgetType,
      'category_id': categoryId,
      'subcategory_id': subcategoryId,
      'account_id': null,
      'period_type': 'monthly',
      'start_date': startDate,
      'end_date': endDate,
      'amount': amount,
      'currency': 'EUR',
      'alert_threshold': 80,
      'allow_overspend': true,
      'is_active': isActive,
      'created_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'updated_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'last_modified_device_id': 'test',
      'deleted': deleted,
    });
  }

  BudgetsProvider createProvider({
    Duration commitTimeout = const Duration(seconds: 3),
    Future<void> Function(WriteBatch)? commitBatch,
  }) {
    final created = BudgetsProvider(
      userId: userId,
      db: db,
      commitTimeout: commitTimeout,
      commitBatch: commitBatch,
    );
    provider = created;
    return created;
  }

  Future<void> waitForLoaded(BudgetsProvider p) async {
    for (var i = 0; i < 20 && p.isLoading; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(p.isLoading, isFalse);
  }

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> waitForCondition(bool Function() condition) async {
    for (var i = 0; i < 50 && !condition(); i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(condition(), isTrue);
  }

  List<BudgetModel> manyBudgets(int count) =>
      List<BudgetModel>.generate(count, (i) => model(uuid: 'b-$i'));

  FirebaseException deniedError() =>
      FirebaseException(plugin: 'test', code: 'permission-denied');

  setUp(() {
    db = FakeFirebaseFirestore();
    provider = null;
  });

  tearDown(() {
    provider?.dispose();
    provider = null;
  });

  group('E137 — αυτόματος καθαρισμός ορφανών', () {
    test('δεν διαγράφει ορφανό subcategory budget και δεν κάνει εγγραφές',
        () async {
      await seedBudget('sub-1');
      final p = createProvider();

      await waitForLoaded(p);
      await settle();

      expect(p.budgets.map((b) => b.uuid), ['sub-1']);
      final snapshot = await budgetRef('sub-1').get();
      expect(snapshot.exists, isTrue);
      expect(snapshot.data()!['deleted'], isFalse);
    });
  });

  group('E139 — saveBudgetBatch', () {
    test('κενή είσοδος → confirmed empty χωρίς commit', () async {
      var commits = 0;
      final p = createProvider(commitBatch: (batch) async {
        commits++;
      });
      await waitForLoaded(p);

      final result = await p.saveBudgetBatch(const [], createUuids: const {});

      expect(result.outcome, WriteOutcome.confirmed);
      expect(result.confirmedChunks, 0);
      expect(result.totalChunks, 0);
      expect(result.partial, isFalse);
      expect(commits, 0);
    });

    test('επιτυχής αποθήκευση → confirmed και αποθηκευμένο doc', () async {
      final p = createProvider();
      await waitForLoaded(p);

      final result = await p.saveBudgetBatch(
        [model(uuid: 'b-save', amount: 123)],
        createUuids: {'b-save'},
      );
      await settle();

      expect(result.outcome, WriteOutcome.confirmed);
      expect(result.confirmedChunks, 1);
      expect(result.totalChunks, 1);
      expect(result.partial, isFalse);
      expect(p.writeError, isNull);
      final data = (await budgetRef('b-save').get()).data();
      expect(data, isNotNull);
      expect(data!['amount'], 123);
      expect(data['user_id'], userId);
    });

    test('μικτό save+delete ≤499 → ένα atomic commit (1 chunk)', () async {
      await seedBudget(
        'b-del',
        budgetType: 'category',
        categoryId: 'c2',
        subcategoryId: null,
      );
      var commits = 0;
      final p = createProvider(commitBatch: (batch) async {
        commits++;
        await batch.commit();
      });
      await waitForLoaded(p);

      final result = await p.saveBudgetBatch(
        [
          model(uuid: 'b-save-1', amount: 10),
          model(uuid: 'b-save-2', categoryId: 'c2', amount: 20),
        ],
        createUuids: const {'b-save-1', 'b-save-2'},
        deleteUuids: const ['b-del'],
      );
      await settle();

      expect(commits, 1);
      expect(result.outcome, WriteOutcome.confirmed);
      expect(result.confirmedChunks, 1);
      expect(result.totalChunks, 1);
      expect(result.partial, isFalse);
      final saved = (await budgetRef('b-save-2').get()).data();
      expect(saved, isNotNull);
      expect(saved!['amount'], 20);
      final deleted = (await budgetRef('b-del').get()).data();
      expect(deleted, isNotNull);
      expect(deleted!['deleted'], isTrue);
    });

    test('άμεση άρνηση → denied, banner writeDenied και rollback snapshot',
        () async {
      await seedBudget(
        'b1',
        budgetType: 'category',
        subcategoryId: null,
        amount: 100,
      );
      var commits = 0;
      final p = createProvider(commitBatch: (batch) {
        commits++;
        return Future<void>.error(deniedError());
      });
      await waitForLoaded(p);

      final result = await p.saveBudgetBatch(
        [model(uuid: 'b1', amount: 200)],
        createUuids: const {},
      );

      expect(commits, 1);
      expect(result.outcome, WriteOutcome.denied);
      expect(result.confirmedChunks, 0);
      expect(result.totalChunks, 1);
      expect(result.partial, isFalse);
      expect(p.writeError, MessagePolicy.writeDenied);
      expect(p.budgets.single.amount, 100);
    });

    test('αποτυχία → failed, χωρίς banner, rollback και invalidate fingerprint',
        () async {
      final p = createProvider(commitBatch: (batch) {
        return Future<void>.error(StateError('boom'));
      });
      await waitForLoaded(p);

      expect(
        p.syncSpentFromCache(
          transactions: const [],
          datasetReady: true,
          rangeKey: 'r1',
        ),
        isTrue,
      );
      expect(
        p.syncSpentFromCache(
          transactions: const [],
          datasetReady: true,
          rangeKey: 'r1',
        ),
        isFalse,
      );

      final result = await p.saveBudgetBatch(
        [model(uuid: 'b-fail')],
        createUuids: {'b-fail'},
      );

      expect(result.outcome, WriteOutcome.failed);
      expect(result.confirmedChunks, 0);
      expect(result.totalChunks, 1);
      expect(p.writeError, isNull);
      expect(p.budgets, isEmpty);
      expect(
        p.syncSpentFromCache(
          transactions: const [],
          datasetReady: true,
          rangeKey: 'r1',
        ),
        isTrue,
      );
    });

    test('timeout χωρίς ολοκλήρωση → queued, τοπική αλλαγή μένει', () async {
      final pending = Completer<void>();
      final p = createProvider(
        commitTimeout: const Duration(milliseconds: 20),
        commitBatch: (batch) => pending.future,
      );
      await waitForLoaded(p);

      final result = await p.saveBudgetBatch(
        [model(uuid: 'b-opt')],
        createUuids: {'b-opt'},
      );

      expect(result.outcome, WriteOutcome.queued);
      expect(result.confirmedChunks, 0);
      expect(result.totalChunks, 1);
      expect(result.partial, isFalse);
      expect(p.writeError, isNull);
      expect(p.budgets.single.uuid, 'b-opt');

      pending.complete();
      await settle();
    });

    test('καθυστερημένη άρνηση μετά το timeout → banner denied, όχι rollback',
        () async {
      final pending = Completer<void>();
      final p = createProvider(
        commitTimeout: const Duration(milliseconds: 20),
        commitBatch: (batch) => pending.future,
      );
      await waitForLoaded(p);

      final result = await p.saveBudgetBatch(
        [model(uuid: 'b-late')],
        createUuids: {'b-late'},
      );

      expect(result.outcome, WriteOutcome.queued);
      expect(p.writeError, isNull);

      pending.completeError(deniedError());
      await settle();

      expect(p.writeError, MessagePolicy.writeDenied);
      expect(p.budgets.single.uuid, 'b-late');
    });

    test('νεότερο snapshot listener → κανένα rollback πάνω σε νέα δεδομένα',
        () async {
      final pending = Completer<void>();
      final p = createProvider(commitBatch: (batch) => pending.future);
      await waitForLoaded(p);

      final future = p.saveBudgetBatch(
        [model(uuid: 'b-opt')],
        createUuids: {'b-opt'},
      );
      await settle();
      expect(p.budgets.map((b) => b.uuid), ['b-opt']);

      // Νέο snapshot από server (π.χ. άλλη συσκευή) — αλλάζει generation.
      // Σε πραγματικό Firestore αυτό συμβαίνει συχνά όσο περιμένουμε commit.
      await seedBudget(
        'b-server',
        budgetType: 'category',
        categoryId: 'c2',
        subcategoryId: null,
      );
      await waitForCondition(
        () => p.budgets.any((b) => b.uuid == 'b-server'),
      );

      pending.completeError(deniedError());
      final result = await future;

      expect(result.outcome, WriteOutcome.denied);
      expect(result.confirmedChunks, 0);
      expect(p.budgets.map((b) => b.uuid), ['b-server']);
      expect(p.writeError, MessagePolicy.writeDenied);
    });

    test('νεότερη spent recalc → κανένα rollback (delete)', () async {
      await seedBudget('b-seed', budgetType: 'category', subcategoryId: null);
      final pending = Completer<void>();
      final p = createProvider(commitBatch: (batch) => pending.future);
      await waitForLoaded(p);

      final future = p.deleteBudgetBatch(['b-seed']);
      await settle();
      expect(p.budgets, isEmpty);

      p.calculateSpentAmountsFromCache(const []);

      pending.completeError(deniedError());
      final result = await future;

      expect(result.outcome, WriteOutcome.denied);
      expect(p.budgets, isEmpty);
      expect(p.writeError, MessagePolicy.writeDenied);
    });

    test('νεότερο mutation → κανένα rollback του πρώτου', () async {
      final completers = <Completer<void>>[];
      final p = createProvider(commitBatch: (batch) {
        final c = Completer<void>();
        completers.add(c);
        return c.future;
      });
      await waitForLoaded(p);

      final first = p.saveBudgetBatch(
        [model(uuid: 'b1')],
        createUuids: {'b1'},
      );
      final second = p.saveBudgetBatch(
        [model(uuid: 'b2')],
        createUuids: {'b2'},
      );
      await settle();
      expect(completers, hasLength(2));

      completers[0].completeError(deniedError());
      final firstResult = await first;
      expect(firstResult.outcome, WriteOutcome.denied);
      expect(p.budgets.map((b) => b.uuid), containsAll(['b1', 'b2']));

      completers[1].complete();
      final secondResult = await second;
      expect(secondResult.outcome, WriteOutcome.confirmed);
    });

    test('>499 writes → 2 chunks ξεκινούν πριν ολοκληρωθεί οποιοδήποτε',
        () async {
      final completers = <Completer<void>>[];
      final p = createProvider(commitBatch: (batch) {
        final c = Completer<void>();
        completers.add(c);
        return c.future;
      });
      await waitForLoaded(p);

      final budgets = manyBudgets(500);
      final future = p.saveBudgetBatch(
        budgets,
        createUuids: budgets.map((b) => b.uuid).toSet(),
      );
      await settle();

      // Και τα δύο chunks ξεκίνησαν πριν ολοκληρωθεί οποιοδήποτε.
      expect(completers, hasLength(2));
      expect(p.budgets, hasLength(500));

      completers[0].complete();
      completers[1].completeError(deniedError());
      final result = await future;

      expect(result.outcome, WriteOutcome.denied);
      expect(result.confirmedChunks, 1);
      expect(result.totalChunks, 2);
      expect(result.partial, isTrue);
      expect(p.writeError, MessagePolicy.writeUnconfirmed);
      // Partial → κανένα wholesale rollback.
      expect(p.budgets, hasLength(500));
    });

    test('partial failed → failed/partial χωρίς banner και χωρίς rollback',
        () async {
      final completers = <Completer<void>>[];
      final p = createProvider(commitBatch: (batch) {
        final c = Completer<void>();
        completers.add(c);
        return c.future;
      });
      await waitForLoaded(p);

      final budgets = manyBudgets(500);
      final future = p.saveBudgetBatch(
        budgets,
        createUuids: budgets.map((b) => b.uuid).toSet(),
      );
      await settle();
      expect(completers, hasLength(2));

      completers[0].complete();
      completers[1].completeError(
        FirebaseException(plugin: 'test', code: 'not-found'),
      );
      final result = await future;

      expect(result.outcome, WriteOutcome.failed);
      expect(result.confirmedChunks, 1);
      expect(result.totalChunks, 2);
      expect(result.partial, isTrue);
      expect(p.writeError, isNull);
      expect(p.budgets, hasLength(500));
    });

    test('partial queued → queued/partial χωρίς banner και χωρίς rollback',
        () async {
      final completers = <Completer<void>>[];
      final p = createProvider(
        commitTimeout: const Duration(milliseconds: 20),
        commitBatch: (batch) {
          final c = Completer<void>();
          completers.add(c);
          return c.future;
        },
      );
      await waitForLoaded(p);

      final budgets = manyBudgets(500);
      final future = p.saveBudgetBatch(
        budgets,
        createUuids: budgets.map((b) => b.uuid).toSet(),
      );
      await settle();
      expect(completers, hasLength(2));

      completers[0].complete();
      final result = await future;

      expect(result.outcome, WriteOutcome.queued);
      expect(result.confirmedChunks, 1);
      expect(result.totalChunks, 2);
      expect(result.partial, isTrue);
      expect(p.writeError, isNull);
      expect(p.budgets, hasLength(500));

      completers[1].complete();
      await settle();
    });
  });

  group('E139 — deleteBudgetBatch', () {
    test('κενή είσοδος → confirmed empty χωρίς commit', () async {
      var commits = 0;
      final p = createProvider(commitBatch: (batch) async {
        commits++;
      });
      await waitForLoaded(p);

      final result = await p.deleteBudgetBatch(const []);

      expect(result.outcome, WriteOutcome.confirmed);
      expect(result.confirmedChunks, 0);
      expect(result.totalChunks, 0);
      expect(commits, 0);
    });

    test('άμεση άρνηση → rollback budgets και spent cache + banner',
        () async {
      await seedBudget('b-seed', budgetType: 'category', subcategoryId: null);
      var commits = 0;
      final p = createProvider(commitBatch: (batch) {
        commits++;
        return Future<void>.error(deniedError());
      });
      await waitForLoaded(p);
      p.calculateSpentAmountsFromCache([tx()]);
      expect(p.getSpentAmount('b-seed'), 25);

      final result = await p.deleteBudgetBatch(['b-seed']);

      expect(commits, 1);
      expect(result.outcome, WriteOutcome.denied);
      expect(result.confirmedChunks, 0);
      expect(result.totalChunks, 1);
      expect(result.partial, isFalse);
      expect(p.writeError, MessagePolicy.writeDenied);
      expect(p.budgets.map((b) => b.uuid), ['b-seed']);
      expect(p.getSpentAmount('b-seed'), 25);
    });

    test('επιτυχής διαγραφή → confirmed και soft-delete doc', () async {
      await seedBudget('b-del', budgetType: 'category', subcategoryId: null);
      final p = createProvider();
      await waitForLoaded(p);

      final result = await p.deleteBudgetBatch(['b-del']);
      await settle();

      expect(result.outcome, WriteOutcome.confirmed);
      expect(result.confirmedChunks, 1);
      expect(result.totalChunks, 1);
      expect(p.budgets, isEmpty);
      final data = (await budgetRef('b-del').get()).data();
      expect(data!['deleted'], isTrue);
    });

    test('>499 deletes → chunks και confirmed', () async {
      final completers = <Completer<void>>[];
      final p = createProvider(commitBatch: (batch) {
        final c = Completer<void>();
        completers.add(c);
        return c.future;
      });
      await waitForLoaded(p);

      final uuids = List<String>.generate(500, (i) => 'd-$i');
      final future = p.deleteBudgetBatch(uuids);
      await settle();
      expect(completers, hasLength(2));

      completers[0].complete();
      completers[1].complete();
      final result = await future;

      expect(result.outcome, WriteOutcome.confirmed);
      expect(result.confirmedChunks, 2);
      expect(result.totalChunks, 2);
      expect(result.partial, isFalse);
    });
  });

  group('E139 — updateBudgetDates', () {
    test('κενή ομάδα → confirmed empty χωρίς commit', () async {
      var commits = 0;
      final p = createProvider(commitBatch: (batch) async {
        commits++;
      });
      await waitForLoaded(p);

      final result = await p.updateBudgetDates(
        groupBudgets: const [],
        newStartDate: DateTime(2027, 1, 1),
        newEndDate: DateTime(2027, 1, 31),
      );

      expect(result.outcome, WriteOutcome.confirmed);
      expect(result.totalChunks, 0);
      expect(commits, 0);
    });

    test('χωρίς optimistic update, >499 σε chunks, notify μετά την έκβαση',
        () async {
      await seedBudget('b1', budgetType: 'category', subcategoryId: null);
      final completers = <Completer<void>>[];
      final p = createProvider(commitBatch: (batch) {
        final c = Completer<void>();
        completers.add(c);
        return c.future;
      });
      await waitForLoaded(p);
      final oldStart = p.budgets.single.startDate;

      final group = <BudgetModel>[
        model(uuid: 'b1', startDate: DateTime(2027, 1, 5)),
        ...List<BudgetModel>.generate(499, (i) => model(uuid: 'g-$i')),
      ];
      final future = p.updateBudgetDates(
        groupBudgets: group,
        newStartDate: DateTime(2027, 1, 5, 15, 30),
        newEndDate: DateTime(2027, 1, 31, 23, 59),
      );
      await settle();

      expect(completers, hasLength(2));
      // Καμία optimistic αλλαγή ημερομηνιών όσο εκκρεμεί το commit.
      expect(p.budgets.single.startDate, oldStart);

      completers[0].complete();
      completers[1].complete();
      final result = await future;

      expect(result.outcome, WriteOutcome.confirmed);
      expect(result.confirmedChunks, 2);
      expect(result.totalChunks, 2);
      expect(result.partial, isFalse);
      expect(p.budgets.single.startDate, oldStart);
    });

    test('default commit γράφει YYYY-MM-DD strings και ενημερώνει doc',
        () async {
      await seedBudget('b1', budgetType: 'category', subcategoryId: null);
      final p = createProvider();
      await waitForLoaded(p);

      final result = await p.updateBudgetDates(
        groupBudgets: p.budgets,
        newStartDate: DateTime(2027, 1, 5, 15, 30),
        newEndDate: DateTime(2027, 1, 31, 23, 59),
      );
      await settle();

      expect(result.outcome, WriteOutcome.confirmed);
      final data = (await budgetRef('b1').get()).data()!;
      expect(data['start_date'], '2027-01-05');
      expect(data['end_date'], '2027-01-31');
      expect(data['updated_at'], isNotNull);
    });

    test('άρνηση → denied, banner writeDenied, notify', () async {
      await seedBudget('b1', budgetType: 'category', subcategoryId: null);
      final p = createProvider(commitBatch: (batch) {
        return Future<void>.error(deniedError());
      });
      await waitForLoaded(p);
      final oldStart = p.budgets.single.startDate;

      final result = await p.updateBudgetDates(
        groupBudgets: p.budgets,
        newStartDate: DateTime(2027, 1, 5),
        newEndDate: DateTime(2027, 1, 31),
      );

      expect(result.outcome, WriteOutcome.denied);
      expect(result.confirmedChunks, 0);
      expect(result.totalChunks, 1);
      expect(result.partial, isFalse);
      expect(p.writeError, MessagePolicy.writeDenied);
      expect(p.budgets.single.startDate, oldStart);
    });
  });
}
