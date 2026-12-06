// ============================================================
// FILE: transactions_actions_service_aud039_test.dart
// Path: test/unit/core/services/transactions_actions_service_aud039_test.dart
// Ρόλος: Service-level tests για τις online διαγραφές/επεξεργασίες
//        κινήσεων (AUD-039) με in-memory FakeFirebaseFirestore.
// - Ελέγχει φρέσκια ανάγνωση self/peer, typed outcomes, επιλογή
//   σκέλους και deltas υπολοίπων — χωρίς Firestore server.
// - Δεν αναπαράγει retries/rollback του πραγματικού transaction·
//   γι' αυτά υπάρχει το integration test στον Firestore emulator.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/services/transactions_actions_service.dart';

void main() {
  const userId = 'user-1';

  late FakeFirebaseFirestore db;
  late TransactionsActionsService service;

  setUp(() {
    db = FakeFirebaseFirestore();
    service = TransactionsActionsService(db: db);
  });

  DocumentReference<Map<String, dynamic>> txRef(String id) => db
      .collection('users')
      .doc(userId)
      .collection('transactions')
      .doc(id);

  DocumentReference<Map<String, dynamic>> accountRef(String id) => db
      .collection('users')
      .doc(userId)
      .collection('accounts')
      .doc(id);

  Future<void> seedAccount(String id, num balance) {
    return accountRef(id).set(<String, dynamic>{
      'uuid': id,
      'current_balance': balance,
      'updated_at': DateTime(2026, 12, 6),
    });
  }

  Future<void> seedTransaction(String id, Map<String, dynamic> data) {
    return txRef(id).set(<String, dynamic>{
      'uuid': id,
      'deleted': false,
      'is_scheduled': false,
      'is_executed': true,
      'date': DateTime(2026, 12, 6),
      'updated_at': DateTime(2026, 12, 6),
      ...data,
    });
  }

  Future<Map<String, dynamic>> readTransaction(String id) async {
    final snapshot = await txRef(id).get();
    return snapshot.data()!;
  }

  Future<Map<String, dynamic>> readAccount(String id) async {
    final snapshot = await accountRef(id).get();
    return snapshot.data()!;
  }

  /// Το fake εκτελεί τα `transaction.update` χωρίς await· δίνουμε χρόνο
  /// στα microtasks πριν ελέγξουμε τα αποθηκευμένα δεδομένα.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Map<String, dynamic> transferLeg({
    required double amount,
    required String accountId,
    required String peerId,
    String groupId = 'g1',
  }) {
    return <String, dynamic>{
      'transaction_type': 'transfer',
      'amount': amount,
      'account_id': accountId,
      'transfer_peer_uuid': peerId,
      'transfer_group_id': groupId,
    };
  }

  Future<void> seedTransferPair() async {
    await seedAccount('acc-a', 100);
    await seedAccount('acc-b', 200);
    await seedTransaction(
      't1',
      transferLeg(amount: -30, accountId: 'acc-a', peerId: 't2'),
    );
    await seedTransaction(
      't2',
      transferLeg(amount: 30, accountId: 'acc-b', peerId: 't1'),
    );
  }

  group('deleteTransaction — μη μεταφορά', () {
    test('διαγράφει το doc και αντιστρέφει το φρέσκο ποσό', () async {
      await seedAccount('acc-a', 100);
      await seedTransaction('t1', <String, dynamic>{
        'transaction_type': 'expense',
        'amount': -40.0,
        'account_id': 'acc-a',
      });

      // Stale αντίγραφο με λάθος ποσό/λογαριασμό: πρέπει να αγνοηθεί.
      final stale = <String, dynamic>{
        'uuid': 't1',
        'transaction_type': 'expense',
        'amount': -999.0,
        'account_id': 'acc-other',
        'deleted': false,
      };

      final outcome = await service.deleteTransaction(
        userId: userId,
        tx: stale,
      );
      await settle();

      expect(outcome, TransactionDeleteOutcome.deleted);
      final tx = await readTransaction('t1');
      expect(tx['deleted'], isTrue);
      // Το έξοδο είναι αποθηκευμένο αρνητικό (-40) -> η διαγραφή
      // επιστρέφει +40 στο υπόλοιπο.
      expect((await readAccount('acc-a'))['current_balance'], 140);
      expect((await accountRef('acc-other').get()).exists, isFalse);
    });

    test('δεύτερη διαγραφή με ίδιο stale αντίγραφο -> alreadyDeleted',
        () async {
      await seedAccount('acc-a', 100);
      await seedTransaction('t1', <String, dynamic>{
        'transaction_type': 'expense',
        'amount': -40.0,
        'account_id': 'acc-a',
      });
      final stale = <String, dynamic>{
        'uuid': 't1',
        'transaction_type': 'expense',
        'amount': -40.0,
        'account_id': 'acc-a',
        'deleted': false,
      };

      expect(
        await service.deleteTransaction(userId: userId, tx: stale),
        TransactionDeleteOutcome.deleted,
      );
      await settle();

      final before = await readTransaction('t1');
      final balanceBefore = await readAccount('acc-a');

      final outcome = await service.deleteTransaction(
        userId: userId,
        tx: stale,
      );
      await settle();

      expect(outcome, TransactionDeleteOutcome.alreadyDeleted);
      final after = await readTransaction('t1');
      expect(after, before);
      expect(await readAccount('acc-a'), balanceBefore);
    });

    test('ανύπαρκτο doc -> notFound χωρίς εγγραφές', () async {
      final outcome = await service.deleteTransaction(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 'missing',
          'transaction_type': 'expense',
        },
      );

      expect(outcome, TransactionDeleteOutcome.notFound);
      expect((await txRef('missing').get()).exists, isFalse);
    });

    test('εκκρεμής προγραμματισμένη -> scheduledPending χωρίς εγγραφή',
        () async {
      await seedAccount('acc-a', 100);
      await seedTransaction('t1', <String, dynamic>{
        'transaction_type': 'expense',
        'amount': -40.0,
        'account_id': 'acc-a',
        'is_scheduled': true,
        'is_executed': false,
      });
      final before = await readTransaction('t1');

      final outcome = await service.deleteTransaction(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'expense',
        },
      );
      await settle();

      expect(outcome, TransactionDeleteOutcome.scheduledPending);
      expect(await readTransaction('t1'), before);
      expect((await readAccount('acc-a'))['current_balance'], 100);
    });
  });

  group('deleteTransaction — μεταφορά', () {
    test('ενεργό ζεύγος -> διαγράφει και τα δύο legs και τα δύο υπόλοιπα',
        () async {
      await seedTransferPair();

      final outcome = await service.deleteTransaction(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'transfer',
        },
      );
      await settle();

      expect(outcome, TransactionDeleteOutcome.deleted);
      expect((await readTransaction('t1'))['deleted'], isTrue);
      expect((await readTransaction('t2'))['deleted'], isTrue);
      expect((await readAccount('acc-a'))['current_balance'], 130);
      expect((await readAccount('acc-b'))['current_balance'], 170);
    });

    test('peer ήδη διαγραμμένο -> μόνο το δικό μας leg και υπόλοιπο',
        () async {
      await seedAccount('acc-a', 100);
      await seedAccount('acc-b', 200);
      await seedTransaction(
        't1',
        transferLeg(amount: -30, accountId: 'acc-a', peerId: 't2'),
      );
      await seedTransaction(
        't2',
        <String, dynamic>{
          ...transferLeg(amount: 30, accountId: 'acc-b', peerId: 't1'),
          'deleted': true,
        },
      );
      final peerBefore = await readTransaction('t2');

      final outcome = await service.deleteTransaction(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'transfer',
        },
      );
      await settle();

      expect(outcome, TransactionDeleteOutcome.deleted);
      expect((await readTransaction('t1'))['deleted'], isTrue);
      expect(await readTransaction('t2'), peerBefore);
      expect((await readAccount('acc-a'))['current_balance'], 130);
      expect((await readAccount('acc-b'))['current_balance'], 200);
    });

    test('peer λείπει με pointer -> tombstone, μόνο το δικό μας υπόλοιπο',
        () async {
      await seedAccount('acc-a', 100);
      await seedTransaction(
        't1',
        transferLeg(amount: -30, accountId: 'acc-a', peerId: 't-missing'),
      );

      final outcome = await service.deleteTransaction(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'transfer',
        },
      );
      await settle();

      expect(outcome, TransactionDeleteOutcome.deleted);
      expect((await readTransaction('t1'))['deleted'], isTrue);
      final tombstone = await readTransaction('t-missing');
      expect(tombstone['deleted'], isTrue);
      expect((await readAccount('acc-a'))['current_balance'], 130);
    });

    test('legacy group με ασυνεπές ζεύγος -> inconsistentPair χωρίς εγγραφές',
        () async {
      await seedAccount('acc-a', 100);
      await seedAccount('acc-b', 200);
      await seedTransaction('t1', <String, dynamic>{
        'transaction_type': 'transfer',
        'amount': -30.0,
        'account_id': 'acc-a',
        'transfer_group_id': 'g1',
      });
      await seedTransaction('t2', <String, dynamic>{
        'transaction_type': 'transfer',
        'amount': 25.0,
        'account_id': 'acc-b',
        'transfer_group_id': 'g1',
      });
      final selfBefore = await readTransaction('t1');
      final peerBefore = await readTransaction('t2');

      final outcome = await service.deleteTransaction(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'transfer',
          'transfer_group_id': 'g1',
        },
      );
      await settle();

      expect(outcome, TransactionDeleteOutcome.inconsistentPair);
      expect(await readTransaction('t1'), selfBefore);
      expect(await readTransaction('t2'), peerBefore);
      expect((await readAccount('acc-a'))['current_balance'], 100);
      expect((await readAccount('acc-b'))['current_balance'], 200);
    });

    test('stale group ≠ φρέσκο group -> inconsistentPair χωρίς εγγραφές',
        () async {
      await seedAccount('acc-a', 100);
      await seedAccount('acc-b', 200);
      await seedTransaction('t1', <String, dynamic>{
        'transaction_type': 'transfer',
        'amount': -30.0,
        'account_id': 'acc-a',
        'transfer_group_id': 'g2',
      });
      await seedTransaction('t2', <String, dynamic>{
        'transaction_type': 'transfer',
        'amount': 30.0,
        'account_id': 'acc-b',
        'transfer_group_id': 'g1',
      });
      final selfBefore = await readTransaction('t1');

      final outcome = await service.deleteTransaction(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'transfer',
          'transfer_group_id': 'g1',
        },
      );
      await settle();

      expect(outcome, TransactionDeleteOutcome.inconsistentPair);
      expect(await readTransaction('t1'), selfBefore);
      expect((await readAccount('acc-a'))['current_balance'], 100);
    });

    test('ορφανή μεταφορά χωρίς pointer/group -> μόνο το δικό μας leg',
        () async {
      await seedAccount('acc-a', 100);
      await seedTransaction('t1', <String, dynamic>{
        'transaction_type': 'transfer',
        'amount': -30.0,
        'account_id': 'acc-a',
      });

      final outcome = await service.deleteTransaction(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'transfer',
        },
      );
      await settle();

      expect(outcome, TransactionDeleteOutcome.deleted);
      expect((await readTransaction('t1'))['deleted'], isTrue);
      expect((await readAccount('acc-a'))['current_balance'], 130);
    });
  });

  group('saveTransactionEdit — μη μεταφορά', () {
    test('αλλαγή ποσού -> σωστό delta στο υπόλοιπο', () async {
      await seedAccount('acc-a', 100);
      await seedTransaction('t1', <String, dynamic>{
        'transaction_type': 'expense',
        'amount': -40.0,
        'account_id': 'acc-a',
      });

      final outcome = await service.saveTransactionEdit(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'expense',
          'amount': -999.0,
          'account_id': 'acc-other',
        },
        newAmountAbs: 55,
        newDate: DateTime(2026, 12, 7),
        newCategoryId: 'cat',
        newSubcategoryId: 'sub',
        newAccountId: 'acc-a',
        newNotes: 'note',
      );
      await settle();

      expect(outcome, TransactionEditOutcome.saved);
      final tx = await readTransaction('t1');
      expect(tx['amount'], -55);
      expect(tx['account_id'], 'acc-a');
      expect(tx['category_id'], 'cat');
      expect(tx['subcategory_id'], 'sub');
      expect(tx['notes'], 'note');
      expect((await readAccount('acc-a'))['current_balance'], 85);
    });

    test('μετακίνηση λογαριασμού -> επιστροφή παλιού + χρέωση νέου',
        () async {
      await seedAccount('acc-a', 100);
      await seedAccount('acc-b', 50);
      await seedTransaction('t1', <String, dynamic>{
        'transaction_type': 'expense',
        'amount': -40.0,
        'account_id': 'acc-a',
      });

      final outcome = await service.saveTransactionEdit(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'expense',
        },
        newAmountAbs: 40,
        newDate: DateTime(2026, 12, 7),
        newCategoryId: 'cat',
        newSubcategoryId: 'sub',
        newAccountId: 'acc-b',
      );
      await settle();

      expect(outcome, TransactionEditOutcome.saved);
      final tx = await readTransaction('t1');
      expect(tx['account_id'], 'acc-b');
      expect(tx['amount'], -40);
      expect((await readAccount('acc-a'))['current_balance'], 140);
      expect((await readAccount('acc-b'))['current_balance'], 10);
    });

    test('ήδη διαγραμμένη -> alreadyDeleted χωρίς εγγραφή', () async {
      await seedAccount('acc-a', 100);
      await seedTransaction('t1', <String, dynamic>{
        'transaction_type': 'expense',
        'amount': -40.0,
        'account_id': 'acc-a',
        'deleted': true,
      });
      final before = await readTransaction('t1');

      final outcome = await service.saveTransactionEdit(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'expense',
        },
        newAmountAbs: 55,
        newDate: DateTime(2026, 12, 7),
        newCategoryId: 'cat',
        newSubcategoryId: 'sub',
        newAccountId: 'acc-a',
      );
      await settle();

      expect(outcome, TransactionEditOutcome.alreadyDeleted);
      expect(await readTransaction('t1'), before);
      expect((await readAccount('acc-a'))['current_balance'], 100);
    });

    test('εκκρεμής προγραμματισμένη -> scheduledPending χωρίς εγγραφή',
        () async {
      await seedAccount('acc-a', 100);
      await seedTransaction('t1', <String, dynamic>{
        'transaction_type': 'expense',
        'amount': -40.0,
        'account_id': 'acc-a',
        'is_scheduled': true,
        'is_executed': false,
      });
      final before = await readTransaction('t1');

      final outcome = await service.saveTransactionEdit(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'expense',
        },
        newAmountAbs: 55,
        newDate: DateTime(2026, 12, 7),
        newCategoryId: 'cat',
        newSubcategoryId: 'sub',
        newAccountId: 'acc-a',
      );
      await settle();

      expect(outcome, TransactionEditOutcome.scheduledPending);
      expect(await readTransaction('t1'), before);
      expect((await readAccount('acc-a'))['current_balance'], 100);
    });

    test('ανύπαρκτη κίνηση -> notFound χωρίς εγγραφές', () async {
      final outcome = await service.saveTransactionEdit(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 'missing',
          'transaction_type': 'expense',
        },
        newAmountAbs: 55,
        newDate: DateTime(2026, 12, 7),
        newCategoryId: 'cat',
        newSubcategoryId: 'sub',
        newAccountId: 'acc-a',
      );

      expect(outcome, TransactionEditOutcome.notFound);
      expect((await txRef('missing').get()).exists, isFalse);
    });
  });

  group('saveTransactionEdit — μεταφορά', () {
    test('ενεργό ζεύγος -> και τα δύο legs + deltas και στα δύο υπόλοιπα',
        () async {
      await seedTransferPair();

      final outcome = await service.saveTransactionEdit(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'transfer',
        },
        newAmountAbs: 50,
        newDate: DateTime(2026, 12, 7),
        newCategoryId: 'cat',
        newSubcategoryId: 'sub',
        newAccountId: 'acc-a',
        newNotes: 'note',
      );
      await settle();

      expect(outcome, TransactionEditOutcome.saved);
      final self = await readTransaction('t1');
      final peer = await readTransaction('t2');
      expect(self['amount'], -50);
      expect(peer['amount'], 50);
      expect(self['notes'], 'note');
      expect(peer['notes'], 'note');
      expect(self['account_id'], 'acc-a');
      expect(peer['account_id'], 'acc-b');
      expect((await readAccount('acc-a'))['current_balance'], 80);
      expect((await readAccount('acc-b'))['current_balance'], 220);
    });

    test('peer διαγραμμένο -> inconsistentPair χωρίς εγγραφή', () async {
      await seedAccount('acc-a', 100);
      await seedAccount('acc-b', 200);
      await seedTransaction(
        't1',
        transferLeg(amount: -30, accountId: 'acc-a', peerId: 't2'),
      );
      await seedTransaction(
        't2',
        <String, dynamic>{
          ...transferLeg(amount: 30, accountId: 'acc-b', peerId: 't1'),
          'deleted': true,
        },
      );
      final selfBefore = await readTransaction('t1');
      final peerBefore = await readTransaction('t2');

      final outcome = await service.saveTransactionEdit(
        userId: userId,
        tx: <String, dynamic>{
          'uuid': 't1',
          'transaction_type': 'transfer',
        },
        newAmountAbs: 50,
        newDate: DateTime(2026, 12, 7),
        newCategoryId: 'cat',
        newSubcategoryId: 'sub',
        newAccountId: 'acc-a',
      );
      await settle();

      expect(outcome, TransactionEditOutcome.inconsistentPair);
      expect(await readTransaction('t1'), selfBefore);
      expect(await readTransaction('t2'), peerBefore);
      expect((await readAccount('acc-a'))['current_balance'], 100);
      expect((await readAccount('acc-b'))['current_balance'], 200);
    });
  });
}
