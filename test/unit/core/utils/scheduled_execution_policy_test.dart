// ============================================================
// FILE: scheduled_execution_policy_test.dart
// Path: test/unit/core/utils/scheduled_execution_policy_test.dart
// Ρόλος: Έλεγχοι της καθαρής πολιτικής AUD-022 (χωρίς Firebase).
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/scheduled_execution_policy.dart';

ScheduledTransferLeg _leg({
  String uuid = 'leg-a',
  String? groupId = 'group-1',
  String? accountId = 'acc-a',
  double? amount = -10,
  bool isScheduled = true,
  bool isExecuted = false,
  bool isDeleted = false,
  bool executionFailed = false,
  String? annulledByAccountDeleted,
  String? peerUuid,
}) {
  return ScheduledTransferLeg(
    uuid: uuid,
    groupId: groupId,
    accountId: accountId,
    amount: amount,
    isScheduled: isScheduled,
    isExecuted: isExecuted,
    isDeleted: isDeleted,
    executionFailed: executionFailed,
    annulledByAccountDeleted: annulledByAccountDeleted,
    peerUuid: peerUuid,
  );
}

ScheduledTransferLeg _peer({
  String uuid = 'leg-b',
  String? groupId = 'group-1',
  String? accountId = 'acc-b',
  double? amount = 10,
  bool isScheduled = true,
  bool isExecuted = false,
  bool isDeleted = false,
  bool executionFailed = false,
  String? annulledByAccountDeleted,
  String? peerUuid,
}) {
  return _leg(
    uuid: uuid,
    groupId: groupId,
    accountId: accountId,
    amount: amount,
    isScheduled: isScheduled,
    isExecuted: isExecuted,
    isDeleted: isDeleted,
    executionFailed: executionFailed,
    annulledByAccountDeleted: annulledByAccountDeleted,
    peerUuid: peerUuid,
  );
}

ScheduledSkipReason? _blockReason({
  bool isScheduled = true,
  bool isExecuted = false,
  bool isDeleted = false,
  bool executionFailed = false,
  DateTime? scheduledForDate,
  DateTime? now,
}) {
  return ScheduledExecutionPolicy.executionBlockReason(
    isScheduled: isScheduled,
    isExecuted: isExecuted,
    isDeleted: isDeleted,
    executionFailed: executionFailed,
    scheduledForDate: scheduledForDate,
    now: now ?? DateTime(2026, 12, 4, 12),
  );
}

void main() {
  group('ScheduledExecutionPolicy.isDue', () {
    test('σήμερα είναι due', () {
      expect(
        ScheduledExecutionPolicy.isDue(
          scheduledForDate: DateTime(2026, 12, 4, 0, 1),
          now: DateTime(2026, 12, 4, 23, 59),
        ),
        isTrue,
      );
    });

    test('χθες είναι due', () {
      expect(
        ScheduledExecutionPolicy.isDue(
          scheduledForDate: DateTime(2026, 12, 3, 23, 59),
          now: DateTime(2026, 12, 4, 0, 1),
        ),
        isTrue,
      );
    });

    test('αύριο δεν είναι due', () {
      expect(
        ScheduledExecutionPolicy.isDue(
          scheduledForDate: DateTime(2026, 12, 5, 0, 1),
          now: DateTime(2026, 12, 4, 23, 59),
        ),
        isFalse,
      );
    });

    test('DST: η 23ωρη ημέρα σύγκρισης δεν επηρεάζει το due', () {
      // Europe/Athens: 29/03/2026 η ημέρα έχει 23 ώρες.
      expect(
        ScheduledExecutionPolicy.isDue(
          scheduledForDate: DateTime(2026, 3, 29, 0, 30),
          now: DateTime(2026, 3, 29, 23, 30),
        ),
        isTrue,
      );
      expect(
        ScheduledExecutionPolicy.isDue(
          scheduledForDate: DateTime(2026, 3, 30, 0, 30),
          now: DateTime(2026, 3, 29, 23, 30),
        ),
        isFalse,
      );
    });

    test('DST: η 25ωρη ημέρα σύγκρισης δεν επηρεάζει το due', () {
      // Europe/Athens: 25/10/2026 η ημέρα έχει 25 ώρες.
      expect(
        ScheduledExecutionPolicy.isDue(
          scheduledForDate: DateTime(2026, 10, 25, 0, 30),
          now: DateTime(2026, 10, 26, 0, 30),
        ),
        isTrue,
      );
      expect(
        ScheduledExecutionPolicy.isDue(
          scheduledForDate: DateTime(2026, 10, 26, 0, 30),
          now: DateTime(2026, 10, 25, 23, 30),
        ),
        isFalse,
      );
    });

    test('ζώνη ώρας: συγκρίνεται η τοπική ημερομηνία της στιγμής', () {
      final scheduled = DateTime.utc(2026, 1, 1, 23, 30);
      final local = scheduled.toLocal();
      final sameLocalDay = DateTime(local.year, local.month, local.day, 23, 59);
      final nextLocalDay = DateTime(
        local.year,
        local.month,
        local.day + 1,
        0,
        1,
      );

      expect(
        ScheduledExecutionPolicy.isDue(
          scheduledForDate: scheduled,
          now: sameLocalDay,
        ),
        isTrue,
      );
      expect(
        ScheduledExecutionPolicy.isDue(
          scheduledForDate: scheduled,
          now: nextLocalDay,
        ),
        isTrue,
      );
      expect(
        ScheduledExecutionPolicy.isDue(
          scheduledForDate: nextLocalDay,
          now: scheduled,
        ),
        isFalse,
      );
    });

    test('localDay μηδενίζει την ώρα', () {
      expect(
        ScheduledExecutionPolicy.localDay(DateTime(2026, 12, 4, 23, 59, 59)),
        DateTime(2026, 12, 4),
      );
    });
  });

  group('ScheduledExecutionPolicy.executionBlockReason', () {
    final today = DateTime(2026, 12, 4);

    test('έτοιμη κίνηση -> null', () {
      expect(_blockReason(scheduledForDate: today), isNull);
    });

    test('deleted', () {
      expect(
        _blockReason(scheduledForDate: today, isDeleted: true),
        ScheduledSkipReason.deleted,
      );
    });

    test('already executed (πριν το not scheduled)', () {
      expect(
        _blockReason(
          scheduledForDate: today,
          isScheduled: false,
          isExecuted: true,
        ),
        ScheduledSkipReason.alreadyExecuted,
      );
    });

    test('not scheduled', () {
      expect(
        _blockReason(scheduledForDate: today, isScheduled: false),
        ScheduledSkipReason.notScheduled,
      );
    });

    test('execution failed', () {
      expect(
        _blockReason(scheduledForDate: today, executionFailed: true),
        ScheduledSkipReason.executionFailed,
      );
    });

    test('missing date', () {
      expect(_blockReason(), ScheduledSkipReason.missingData);
    });

    test('not due', () {
      expect(
        _blockReason(scheduledForDate: DateTime(2026, 12, 5)),
        ScheduledSkipReason.notDue,
      );
    });
  });

  group('ScheduledExecutionPolicy.isTransferPairIntact — έγκυρα', () {
    test('χωρίς peer pointers (legacy)', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(_leg(), _peer()),
        isTrue,
      );
    });

    test('με σωστούς αμοιβαίους peer pointers', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(peerUuid: 'leg-b'),
          _peer(peerUuid: 'leg-a'),
        ),
        isTrue,
      );
    });

    test('ένας δείκτης μόνο είναι αρκετός', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(peerUuid: 'leg-b'),
          _peer(),
        ),
        isTrue,
      );
    });
  });

  group('ScheduledExecutionPolicy.isTransferPairIntact — άκυρα', () {
    test('λείπει peer', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(_leg(), null),
        isFalse,
      );
    });

    test('ίδιο uuid', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(),
          _peer(uuid: 'leg-a'),
        ),
        isFalse,
      );
    });

    test('deleted leg', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _peer(),
          _leg(isDeleted: true),
        ),
        isFalse,
      );
    });

    test('executed leg', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(),
          _peer(isExecuted: true),
        ),
        isFalse,
      );
    });

    test('μη προγραμματισμένο leg', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(),
          _peer(isScheduled: false),
        ),
        isFalse,
      );
    });

    test('διαφορετικό ή κενό group', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(groupId: 'group-1'),
          _peer(groupId: 'group-2'),
        ),
        isFalse,
      );
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(groupId: ''),
          _peer(groupId: ''),
        ),
        isFalse,
      );
    });

    test('λείπει ποσό ή είναι μηδέν', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(amount: null),
          _peer(),
        ),
        isFalse,
      );
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(amount: 0),
          _peer(amount: 0),
        ),
        isFalse,
      );
    });

    test('ίδιο πρόσημο', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(amount: -10),
          _peer(amount: -10),
        ),
        isFalse,
      );
    });

    test('άλλο απόλυτο ποσό', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(amount: -10),
          _peer(amount: 9.98),
        ),
        isFalse,
      );
    });

    test('ίδιος ή κενός λογαριασμός', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(accountId: 'acc-a'),
          _peer(accountId: 'acc-a'),
        ),
        isFalse,
      );
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(accountId: ''),
          _peer(accountId: 'acc-b'),
        ),
        isFalse,
      );
    });

    test('annulled marker', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(annulledByAccountDeleted: 'deleted-account'),
          _peer(),
        ),
        isFalse,
      );
    });

    test('peer pointer δείχνει αλλού ή στον εαυτό του', () {
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(peerUuid: 'leg-x'),
          _peer(),
        ),
        isFalse,
      );
      expect(
        ScheduledExecutionPolicy.isTransferPairIntact(
          _leg(peerUuid: 'leg-a'),
          _peer(),
        ),
        isFalse,
      );
    });
  });

  group('ScheduledExecutionPolicy.cancelDecision', () {
    test('δεν βρέθηκε', () {
      expect(
        ScheduledExecutionPolicy.cancelDecision(
          exists: false,
          isScheduled: true,
          isExecuted: false,
          isDeleted: false,
          isTransfer: false,
          currentLeg: null,
          peerLeg: null,
        ),
        ScheduledCancelDecision.notFound,
      );
    });

    test('ήδη εκτελεσμένη (πριν το deleted)', () {
      expect(
        ScheduledExecutionPolicy.cancelDecision(
          exists: true,
          isScheduled: false,
          isExecuted: true,
          isDeleted: true,
          isTransfer: false,
          currentLeg: null,
          peerLeg: null,
        ),
        ScheduledCancelDecision.alreadyExecuted,
      );
    });

    test('ήδη ακυρωμένη', () {
      expect(
        ScheduledExecutionPolicy.cancelDecision(
          exists: true,
          isScheduled: true,
          isExecuted: false,
          isDeleted: true,
          isTransfer: false,
          currentLeg: null,
          peerLeg: null,
        ),
        ScheduledCancelDecision.alreadyCancelled,
      );
    });

    test('μη προγραμματισμένη χωρίς execution -> alreadyCancelled', () {
      expect(
        ScheduledExecutionPolicy.cancelDecision(
          exists: true,
          isScheduled: false,
          isExecuted: false,
          isDeleted: false,
          isTransfer: false,
          currentLeg: null,
          peerLeg: null,
        ),
        ScheduledCancelDecision.alreadyCancelled,
      );
    });

    test('απλή κίνηση -> cancelled', () {
      expect(
        ScheduledExecutionPolicy.cancelDecision(
          exists: true,
          isScheduled: true,
          isExecuted: false,
          isDeleted: false,
          isTransfer: false,
          currentLeg: null,
          peerLeg: null,
        ),
        ScheduledCancelDecision.cancelled,
      );
    });

    test('ακέραιη μεταφορά -> cancelled', () {
      expect(
        ScheduledExecutionPolicy.cancelDecision(
          exists: true,
          isScheduled: true,
          isExecuted: false,
          isDeleted: false,
          isTransfer: true,
          currentLeg: _leg(),
          peerLeg: _peer(),
        ),
        ScheduledCancelDecision.cancelled,
      );
    });

    test('σπασμένη μεταφορά -> inconsistentPair', () {
      expect(
        ScheduledExecutionPolicy.cancelDecision(
          exists: true,
          isScheduled: true,
          isExecuted: false,
          isDeleted: false,
          isTransfer: true,
          currentLeg: _leg(),
          peerLeg: null,
        ),
        ScheduledCancelDecision.inconsistentPair,
      );
    });
  });

  group('ScheduledExecutionPolicy.rescheduleDecision', () {
    final now = DateTime(2026, 12, 18, 12);
    final future = DateTime(2026, 12, 19);

    ScheduledRescheduleDecision decide({
      bool exists = true,
      bool isScheduled = true,
      bool isExecuted = false,
      bool isDeleted = false,
      bool executionFailed = true,
      String? failureReason = 'insufficient_balance',
      bool isTransfer = false,
      ScheduledTransferLeg? currentLeg,
      ScheduledTransferLeg? peerLeg,
      DateTime? newDate,
    }) {
      return ScheduledExecutionPolicy.rescheduleDecision(
        exists: exists,
        isScheduled: isScheduled,
        isExecuted: isExecuted,
        isDeleted: isDeleted,
        executionFailed: executionFailed,
        failureReason: failureReason,
        isTransfer: isTransfer,
        currentLeg: currentLeg,
        peerLeg: peerLeg,
        newDate: newDate ?? future,
        now: now,
      );
    }

    test('δεν βρέθηκε', () {
      expect(decide(exists: false), ScheduledRescheduleDecision.notFound);
    });

    test('αποτυχία αναφοράς -> referenceFailure', () {
      expect(
        decide(failureReason: 'category_missing'),
        ScheduledRescheduleDecision.referenceFailure,
      );
      expect(
        decide(failureReason: 'subcategory_deleted'),
        ScheduledRescheduleDecision.referenceFailure,
      );
    });

    test('ήδη εκτελεσμένη (πριν το deleted)', () {
      expect(
        decide(isExecuted: true, isDeleted: true, isScheduled: false),
        ScheduledRescheduleDecision.alreadyExecuted,
      );
    });

    test('διαγραμμένη ή μη προγραμματισμένη -> alreadyCancelled', () {
      expect(
        decide(isDeleted: true),
        ScheduledRescheduleDecision.alreadyCancelled,
      );
      expect(
        decide(isScheduled: false),
        ScheduledRescheduleDecision.alreadyCancelled,
      );
    });

    test('μη αποτυχημένη -> notFailed', () {
      expect(
        decide(executionFailed: false),
        ScheduledRescheduleDecision.notFailed,
      );
    });

    test('απλή κίνηση με μελλοντική ημερομηνία -> rescheduled', () {
      expect(decide(), ScheduledRescheduleDecision.rescheduled);
    });

    test('σήμερα ή παρελθόν -> notFuture', () {
      expect(
        decide(newDate: DateTime(2026, 12, 18, 23, 59)),
        ScheduledRescheduleDecision.notFuture,
      );
      expect(
        decide(newDate: DateTime(2026, 12, 17)),
        ScheduledRescheduleDecision.notFuture,
      );
    });

    test('ακέραιη και ομοιόμορφα αποτυχημένη μεταφορά -> rescheduled', () {
      expect(
        decide(
          isTransfer: true,
          currentLeg: _leg(executionFailed: true, peerUuid: 'leg-b'),
          peerLeg: _peer(executionFailed: true, peerUuid: 'leg-a'),
        ),
        ScheduledRescheduleDecision.rescheduled,
      );
    });

    test('σπασμένο ζεύγος μεταφοράς -> inconsistentPair', () {
      expect(
        decide(
          isTransfer: true,
          currentLeg: _leg(executionFailed: true),
          peerLeg: null,
        ),
        ScheduledRescheduleDecision.inconsistentPair,
      );
    });

    test('peer χωρίς execution_failed -> inconsistentPair', () {
      expect(
        decide(
          isTransfer: true,
          currentLeg: _leg(executionFailed: true, peerUuid: 'leg-b'),
          peerLeg: _peer(executionFailed: false, peerUuid: 'leg-a'),
        ),
        ScheduledRescheduleDecision.inconsistentPair,
      );
    });
  });
}
