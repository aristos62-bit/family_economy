// ============================================================
// FILE: transactions_actions_service_e120_test.dart
// Path: test/unit/core/services/transactions_actions_service_e120_test.dart
// Ρόλος: Το προαιρετικό doc id του create (E120) χρησιμοποιείται ως έχει,
// ώστε να μπορεί να γραφτεί journal πριν την εγγραφή.
// ============================================================

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/services/transactions_actions_service.dart';

void main() {
  const userId = 'user-1';

  late FakeFirebaseFirestore db;
  late TransactionsActionsService service;

  setUp(() async {
    db = FakeFirebaseFirestore();
    service = TransactionsActionsService(db: db);
    await db
        .collection('users')
        .doc(userId)
        .collection('accounts')
        .doc('acc1')
        .set(<String, dynamic>{
          'user_id': userId,
          'name': 'Κύριος',
          'current_balance': 0,
          'is_active': true,
          'deleted': false,
        });
  });

  Future<String> create({String? transactionUuid}) {
    return service.create(
      userId: userId,
      transactionType: 'income',
      date: DateTime(2026, 12, 9),
      amountAbs: 10,
      currency: 'EUR',
      accountUuid: 'acc1',
      categoryUuid: 'cat1',
      subcategoryUuid: 'sub1',
      transactionUuid: transactionUuid,
    );
  }

  test('create με transactionUuid γράφει στο συγκεκριμένο doc id', () async {
    final id = await create(transactionUuid: 'fixed-tx-id');
    expect(id, 'fixed-tx-id');

    final doc = await db
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .doc('fixed-tx-id')
        .get();
    expect(doc.exists, isTrue);
    expect(doc.data()?['category_id'], 'cat1');
    expect(doc.data()?['subcategory_id'], 'sub1');
    expect(doc.data()?['amount'], 10);
  });

  test('create χωρίς transactionUuid παράγει id', () async {
    final id = await create();
    expect(id, isNotEmpty);
    expect(id, isNot('fixed-tx-id'));

    final doc = await db
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .doc(id)
        .get();
    expect(doc.exists, isTrue);
  });

  test('create με κενό/whitespace transactionUuid παράγει id', () async {
    final id = await create(transactionUuid: '   ');
    expect(id, isNotEmpty);
    expect(id, isNot('   '));
  });
}
