// ============================================================
// FILE: stale_delete_emulator_test.dart
// Path: integration_test/stale_delete_emulator_test.dart
// Ρόλος: End-to-end stale-delete σε πραγματικό Firestore emulator.
// - Δύο legs μεταφοράς, διαγραφή από τη «συσκευή 1», μετά δεύτερη
//   διαγραφή με το stale αντίγραφο της «συσκευής 2».
// - Ελέγχει πραγματικό runTransaction: alreadyDeleted, χωρίς δεύτερη
//   αντιστροφή υπολοίπων και χωρίς αλλαγή updated_at.
// - Τρέχει ΜΟΝΟ σε demo project + τοπικό emulator (βλ. tools/emulator_test).
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:family_economy/core/services/transactions_actions_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('stale δεύτερη διαγραφή -> alreadyDeleted χωρίς διπλή αντιστροφή',
      () async {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'demo-api-key',
        appId: '1:000000000000:windows:demo',
        messagingSenderId: '000000000000',
        projectId: 'demo-family-economy',
      ),
    );

    final db = FirebaseFirestore.instance;
    expect(db.app.options.projectId, 'demo-family-economy');
    db.useFirestoreEmulator('127.0.0.1', 8080);

    final uid = 'stale-${DateTime.now().microsecondsSinceEpoch}';
    final txCol = db.collection('users').doc(uid).collection('transactions');
    final accCol = db.collection('users').doc(uid).collection('accounts');

    Future<void> seedAccount(String id, double balance) {
      return accCol.doc(id).set(<String, dynamic>{
        'uuid': id,
        'current_balance': balance,
        'updated_at': Timestamp.now(),
      });
    }

    Future<void> seedLeg(
      String id, {
      required double amount,
      required String accountId,
      required String peerId,
    }) {
      return txCol.doc(id).set(<String, dynamic>{
        'uuid': id,
        'transaction_type': 'transfer',
        'amount': amount,
        'account_id': accountId,
        'transfer_peer_uuid': peerId,
        'transfer_group_id': 'g1',
        'deleted': false,
        'is_scheduled': false,
        'is_executed': true,
        'date': Timestamp.now(),
        'updated_at': Timestamp.now(),
      });
    }

    Future<Map<String, dynamic>> readDoc(
      DocumentReference<Map<String, dynamic>> ref,
    ) async {
      final snapshot = await ref.get();
      return snapshot.data()!;
    }

    // Canary: αν ο emulator δεν τρέχει, αποτυγχάνει εδώ — καμία
    // σύνδεση σε production project.
    await db.collection('_health').doc('canary').set(<String, dynamic>{
      'ok': true,
      'at': Timestamp.now(),
    });

    await seedAccount('acc-a', 100);
    await seedAccount('acc-b', 100);
    await seedLeg('t1', amount: -30, accountId: 'acc-a', peerId: 't2');
    await seedLeg('t2', amount: 30, accountId: 'acc-b', peerId: 't1');

    // Το αντίγραφο που κρατά η δεύτερη συσκευή πριν τη διαγραφή.
    final stale = await readDoc(txCol.doc('t1'));
    final service = TransactionsActionsService(db: db);

    final first = await service.deleteTransaction(userId: uid, tx: stale);
    expect(first, TransactionDeleteOutcome.deleted);

    final firstSelf = await readDoc(txCol.doc('t1'));
    final firstPeer = await readDoc(txCol.doc('t2'));
    final firstSelfUpdatedAt = firstSelf['updated_at'] as Timestamp;
    final firstPeerUpdatedAt = firstPeer['updated_at'] as Timestamp;

    expect(firstSelf['deleted'], isTrue);
    expect(firstPeer['deleted'], isTrue);
    expect((await readDoc(accCol.doc('acc-a')))['current_balance'], 130);
    expect((await readDoc(accCol.doc('acc-b')))['current_balance'], 70);

    // Δεύτερη «συσκευή» με stale αντίγραφο: το φρέσκο read βλέπει deleted.
    final second = await service.deleteTransaction(userId: uid, tx: stale);
    expect(second, TransactionDeleteOutcome.alreadyDeleted);

    final secondSelf = await readDoc(txCol.doc('t1'));
    final secondPeer = await readDoc(txCol.doc('t2'));
    expect(secondSelf['updated_at'], firstSelfUpdatedAt);
    expect(secondPeer['updated_at'], firstPeerUpdatedAt);
    expect((await readDoc(accCol.doc('acc-a')))['current_balance'], 130);
    expect((await readDoc(accCol.doc('acc-b')))['current_balance'], 70);

    // Καθαρισμός του test document tree (ο emulator είναι in-memory).
    await db.collection('users').doc(uid).delete();
  });
}
