// ============================================================
// FILE: scheduled_transactions_service_reschedule_test.dart
// Path: test/unit/core/services/scheduled_transactions_service_reschedule_test.dart
// Ρόλος: Service-level tests για τον επαναπρογραμματισμό αποτυχημένης
//        προγραμματισμένης κίνησης (AUD-045) με in-memory FakeFirebaseFirestore.
// - Ελέγχει typed outcomes, transaction απόφαση, ζεύγη μεταφοράς, legacy
//   εντοπισμό peer και καθαρισμό execution_failed_at.
// - Δεν αναπαράγει retries/rollback πραγματικού server.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/services/scheduled_transactions_service.dart';

void main() {
  const userId = 'user-1';
  final pastDate = DateTime(2026, 12, 10, 9);
  final futureDate = DateTime.now().add(const Duration(days: 2));

  late FakeFirebaseFirestore db;
  late ScheduledTransactionsService service;

  CollectionReference<Map<String, dynamic>> txCol() => db
      .collection('users')
      .doc(userId)
      .collection('transactions');

  Map<String, dynamic> expiredTx({
    String uuid = 'tx-1',
    String type = 'expense',
    double amount = -10,
    String accountId = 'acc-a',
    bool isScheduled = true,
    bool isExecuted = false,
    bool isDeleted = false,
    bool executionFailed = true,
    String? failureReason = 'insufficient_balance',
    bool withFailureAt = true,
    Map<String, dynamic> extra = const <String, dynamic>{},
  }) {
    return <String, dynamic>{
      'user_id': userId,
      'uuid': uuid,
      'transaction_type': type,
      'amount': amount,
      'account_id': accountId,
      'deleted': isDeleted,
      'is_scheduled': isScheduled,
      'is_executed': isExecuted,
      'date': Timestamp.fromDate(pastDate),
      'scheduled_for_date': Timestamp.fromDate(pastDate),
      'execution_failed': executionFailed,
      'execution_failed_reason': failureReason,
      if (withFailureAt)
        'execution_failed_at': Timestamp.fromDate(DateTime(2026, 12, 10, 10)),
      'updated_at': Timestamp.fromDate(pastDate),
      ...extra,
    };
  }

  Future<void> seed(String uuid, Map<String, dynamic> data) async {
    await txCol().doc(uuid).set(data);
  }

  Future<Map<String, dynamic>> read(String uuid) async {
    final snap = await txCol().doc(uuid).get();
    return snap.data()!;
  }

  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('users').doc(userId).set(<String, dynamic>{
      'deleted': false,
    });
    service = ScheduledTransactionsService(firestore: db);
  });

  group('AUD-045 rescheduleFailedTransaction — απλή κίνηση', () {
    test('επιτυχία: ενημερώνει ημερομηνία και καθαρίζει failure', () async {
      await seed('tx-1', expiredTx());

      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'tx-1',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.rescheduled);
      final data = await read('tx-1');
      expect(
        (data['scheduled_for_date'] as Timestamp).toDate(),
        futureDate,
      );
      expect((data['date'] as Timestamp).toDate(), futureDate);
      expect(data['execution_failed'], isFalse);
      expect(data['execution_failed_reason'], isNull);
      expect(data['execution_failed_at'], isNull);
      expect(data['updated_at'], isNotNull);
    });

    test('δεν βρέθηκε -> notFound', () async {
      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'missing',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.notFound);
    });

    test('αποτυχία αναφοράς -> ScheduledReferenceFailureException', () async {
      await seed(
        'tx-ref',
        expiredTx(failureReason: 'category_missing'),
      );

      await expectLater(
        service.rescheduleFailedTransaction(userId, 'tx-ref', futureDate),
        throwsA(isA<ScheduledReferenceFailureException>()),
      );
      final data = await read('tx-ref');
      expect(data['execution_failed'], isTrue);
      expect(
        (data['scheduled_for_date'] as Timestamp).toDate(),
        pastDate,
      );
    });

    test('διαγραμμένη -> alreadyCancelled χωρίς εγγραφή', () async {
      await seed('tx-1', expiredTx(isDeleted: true));
      final before = await read('tx-1');

      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'tx-1',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.alreadyCancelled);
      expect(await read('tx-1'), before);
    });

    test('ήδη εκτελεσμένη -> alreadyExecuted χωρίς εγγραφή', () async {
      await seed('tx-1', expiredTx(isExecuted: true, isScheduled: false));
      final before = await read('tx-1');

      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'tx-1',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.alreadyExecuted);
      expect(await read('tx-1'), before);
    });

    test('μη προγραμματισμένη -> alreadyCancelled χωρίς εγγραφή', () async {
      await seed('tx-1', expiredTx(isScheduled: false));
      final before = await read('tx-1');

      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'tx-1',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.alreadyCancelled);
      expect(await read('tx-1'), before);
    });

    test('μη αποτυχημένη -> notFailed χωρίς εγγραφή', () async {
      await seed(
        'tx-1',
        expiredTx(executionFailed: false, failureReason: null),
      );
      final before = await read('tx-1');

      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'tx-1',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.notFailed);
      expect(await read('tx-1'), before);
    });

    test('ημερομηνία σήμερα/παρελθόν -> notFuture χωρίς εγγραφή', () async {
      await seed('tx-1', expiredTx());
      final before = await read('tx-1');

      final today = await service.rescheduleFailedTransaction(
        userId,
        'tx-1',
        DateTime.now(),
      );
      expect(today, ScheduledRescheduleOutcome.notFuture);

      final past = await service.rescheduleFailedTransaction(
        userId,
        'tx-1',
        pastDate,
      );
      expect(past, ScheduledRescheduleOutcome.notFuture);
      expect(await read('tx-1'), before);
    });
  });

  group('AUD-045 rescheduleFailedTransaction — μεταφορές', () {
    test('ακέραιο ζεύγος με pointers: και τα 2 legs, κανένα τρίτο', () async {
      await seed(
        'leg-a',
        expiredTx(
          uuid: 'leg-a',
          type: 'transfer',
          amount: -10,
          accountId: 'acc-a',
          extra: <String, dynamic>{
            'transfer_group_id': 'group-1',
            'transfer_peer_uuid': 'leg-b',
          },
        ),
      );
      await seed(
        'leg-b',
        expiredTx(
          uuid: 'leg-b',
          type: 'transfer',
          amount: 10,
          accountId: 'acc-b',
          extra: <String, dynamic>{
            'transfer_group_id': 'group-1',
            'transfer_peer_uuid': 'leg-a',
          },
        ),
      );
      // Τρίτο doc στο ίδιο group (π.χ. παλιό/διαγραμμένο) — δεν αγγίζεται.
      await seed(
        'leg-c',
        expiredTx(
          uuid: 'leg-c',
          type: 'transfer',
          amount: -10,
          accountId: 'acc-c',
          isDeleted: true,
          extra: <String, dynamic>{
            'transfer_group_id': 'group-1',
          },
        ),
      );
      final thirdBefore = await read('leg-c');

      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'leg-a',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.rescheduled);
      for (final id in const ['leg-a', 'leg-b']) {
        final data = await read(id);
        expect(
          (data['scheduled_for_date'] as Timestamp).toDate(),
          futureDate,
          reason: id,
        );
        expect(data['execution_failed'], isFalse, reason: id);
        expect(data['execution_failed_reason'], isNull, reason: id);
        expect(data['execution_failed_at'], isNull, reason: id);
      }
      expect(await read('leg-c'), thirdBefore);
    });

    test('legacy ζεύγος χωρίς peer pointers -> εντοπίζεται μέσω query', () async {
      await seed(
        'leg-a',
        expiredTx(
          uuid: 'leg-a',
          type: 'transfer',
          amount: -10,
          accountId: 'acc-a',
          extra: <String, dynamic>{'transfer_group_id': 'legacy-group'},
        ),
      );
      await seed(
        'leg-b',
        expiredTx(
          uuid: 'leg-b',
          type: 'transfer',
          amount: 10,
          accountId: 'acc-b',
          extra: <String, dynamic>{'transfer_group_id': 'legacy-group'},
        ),
      );

      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'leg-a',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.rescheduled);
      for (final id in const ['leg-a', 'leg-b']) {
        final data = await read(id);
        expect(
          (data['scheduled_for_date'] as Timestamp).toDate(),
          futureDate,
          reason: id,
        );
        expect(data['execution_failed'], isFalse, reason: id);
      }
    });

    test('missing peer -> inconsistentPair χωρίς εγγραφή', () async {
      await seed(
        'leg-a',
        expiredTx(
          uuid: 'leg-a',
          type: 'transfer',
          amount: -10,
          accountId: 'acc-a',
          extra: <String, dynamic>{
            'transfer_group_id': 'group-1',
            'transfer_peer_uuid': 'ghost',
          },
        ),
      );
      final before = await read('leg-a');

      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'leg-a',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.inconsistentPair);
      expect(await read('leg-a'), before);
    });

    test('executed peer -> inconsistentPair χωρίς μερική εγγραφή', () async {
      await seed(
        'leg-a',
        expiredTx(
          uuid: 'leg-a',
          type: 'transfer',
          amount: -10,
          accountId: 'acc-a',
          extra: <String, dynamic>{
            'transfer_group_id': 'group-1',
            'transfer_peer_uuid': 'leg-b',
          },
        ),
      );
      await seed(
        'leg-b',
        expiredTx(
          uuid: 'leg-b',
          type: 'transfer',
          amount: 10,
          accountId: 'acc-b',
          isExecuted: true,
          isScheduled: false,
          extra: <String, dynamic>{
            'transfer_group_id': 'group-1',
            'transfer_peer_uuid': 'leg-a',
          },
        ),
      );
      final beforeA = await read('leg-a');
      final beforeB = await read('leg-b');

      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'leg-a',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.inconsistentPair);
      expect(await read('leg-a'), beforeA);
      expect(await read('leg-b'), beforeB);
    });

    test('peer χωρίς execution_failed -> inconsistentPair χωρίς εγγραφή',
        () async {
      await seed(
        'leg-a',
        expiredTx(
          uuid: 'leg-a',
          type: 'transfer',
          amount: -10,
          accountId: 'acc-a',
          extra: <String, dynamic>{
            'transfer_group_id': 'group-1',
            'transfer_peer_uuid': 'leg-b',
          },
        ),
      );
      await seed(
        'leg-b',
        expiredTx(
          uuid: 'leg-b',
          type: 'transfer',
          amount: 10,
          accountId: 'acc-b',
          executionFailed: false,
          failureReason: null,
          extra: <String, dynamic>{
            'transfer_group_id': 'group-1',
            'transfer_peer_uuid': 'leg-a',
          },
        ),
      );
      final beforeA = await read('leg-a');
      final beforeB = await read('leg-b');

      final outcome = await service.rescheduleFailedTransaction(
        userId,
        'leg-a',
        futureDate,
      );

      expect(outcome, ScheduledRescheduleOutcome.inconsistentPair);
      expect(await read('leg-a'), beforeA);
      expect(await read('leg-b'), beforeB);
    });
  });
}
