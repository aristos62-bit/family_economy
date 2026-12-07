// ============================================================
// FILE: transactions_actions_service_aud042_test.dart
// Path: test/unit/core/services/transactions_actions_service_aud042_test.dart
// Ρόλος: Service-level tests για την πρώτη μεταφορά offline (AUD-042)
//        με in-memory FakeFirebaseFirestore.
// - Νέος χρήστης: η κατηγορία «Μεταφορά» δημιουργείται μαζί με τα σκέλη
//   στο ίδιο batch (σταθερό id cat-transfer).
// - Legacy χρήστης: η υπάρχουσα κατηγορία βρίσκεται από την cache και
//   χρησιμοποιείται χωρίς δεύτερη κατηγορία.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/data/onboarding_defaults.dart';
import 'package:family_economy/core/services/transactions_actions_service.dart';

void main() {
  const userId = 'user-1';

  late FakeFirebaseFirestore db;
  late TransactionsActionsService service;

  setUp(() {
    db = FakeFirebaseFirestore();
    service = TransactionsActionsService(db: db);
  });

  DocumentReference<Map<String, dynamic>> accountRef(String id) => db
      .collection('users')
      .doc(userId)
      .collection('accounts')
      .doc(id);

  DocumentReference<Map<String, dynamic>> categoryRef(String id) => db
      .collection('users')
      .doc(userId)
      .collection('categories')
      .doc(id);

  CollectionReference<Map<String, dynamic>> txCol() =>
      db.collection('users').doc(userId).collection('transactions');

  Future<void> seedAccount(String id, num balance) {
    return accountRef(id).set(<String, dynamic>{
      'uuid': id,
      'current_balance': balance,
      'updated_at': DateTime(2026, 12, 6),
    });
  }

  Future<void> seedTransferCategory(String id) {
    return categoryRef(id).set(<String, dynamic>{
      'uuid': id,
      'user_id': userId,
      'name': 'Μεταφορά',
      'type': 'transfer',
      'icon_index': null,
      'color': '#0277BD',
      'is_system': true,
      'hidden': true,
      'display_order': 999,
      'created_at': DateTime(2026, 12, 6),
      'updated_at': DateTime(2026, 12, 6),
      'deleted': false,
    });
  }

  Future<double> balanceOf(String id) async {
    final snapshot = await accountRef(id).get();
    return (snapshot.data()!['current_balance'] as num).toDouble();
  }

  Future<String> createTransfer() {
    return service.create(
      userId: userId,
      transactionType: 'transfer',
      date: DateTime(2026, 12, 6),
      amountAbs: 30,
      currency: 'EUR',
      accountUuid: 'acc-a',
      targetAccountUuid: 'acc-b',
    );
  }

  group('AUD-042 — πρώτη μεταφορά', () {
    test('νέος χρήστης: κατηγορία + 2 σκέλη + υπόλοιπα σε ένα batch', () async {
      await seedAccount('acc-a', 100);
      await seedAccount('acc-b', 0);

      final groupId = await createTransfer();

      // Η κατηγορία δημιουργήθηκε με το σταθερό id και τα σωστά flags.
      final category = await categoryRef(
        OnboardingDefaults.transferCategoryId,
      ).get();
      expect(category.exists, isTrue);
      final categoryData = category.data()!;
      expect(categoryData['type'], 'transfer');
      expect(categoryData['is_system'], isTrue);
      expect(categoryData['hidden'], isTrue);
      expect(categoryData['deleted'], isFalse);
      expect(categoryData['user_id'], userId);

      // Και τα δύο σκέλη δείχνουν στην ίδια κατηγορία/ομάδα.
      final legs = await txCol().get();
      expect(legs.docs.length, 2);
      for (final leg in legs.docs) {
        final data = leg.data();
        expect(data['category_id'], OnboardingDefaults.transferCategoryId);
        expect(data['transfer_group_id'], groupId);
        expect(data['transaction_type'], 'transfer');
      }
      final amounts = legs.docs
          .map((leg) => (leg.data()['amount'] as num).toDouble())
          .toList()
        ..sort();
      expect(amounts, <double>[-30, 30]);

      expect(await balanceOf('acc-a'), 70);
      expect(await balanceOf('acc-b'), 30);
    });

    test('legacy κατηγορία: χρησιμοποιείται χωρίς νέα κατηγορία', () async {
      await seedAccount('acc-a', 100);
      await seedAccount('acc-b', 0);
      await seedTransferCategory('legacy-transfer');

      final groupId = await createTransfer();

      final legs = await txCol().get();
      expect(legs.docs.length, 2);
      for (final leg in legs.docs) {
        expect(leg.data()['category_id'], 'legacy-transfer');
        expect(leg.data()['transfer_group_id'], groupId);
      }

      // Δεν δημιουργήθηκε δεύτερη κατηγορία «Μεταφορά».
      final staticCategory = await categoryRef(
        OnboardingDefaults.transferCategoryId,
      ).get();
      expect(staticCategory.exists, isFalse);
      final allCategories = await db
          .collection('users')
          .doc(userId)
          .collection('categories')
          .get();
      expect(allCategories.docs.length, 1);

      expect(await balanceOf('acc-a'), 70);
      expect(await balanceOf('acc-b'), 30);
    });

    test('δεύτερη μεταφορά: επαναχρησιμοποιεί την κατηγορία της cache', () async {
      await seedAccount('acc-a', 100);
      await seedAccount('acc-b', 0);

      await createTransfer();
      await createTransfer();

      final categories = await db
          .collection('users')
          .doc(userId)
          .collection('categories')
          .get();
      expect(categories.docs.length, 1);
      final legs = await txCol().get();
      expect(legs.docs.length, 4);
      expect(await balanceOf('acc-a'), 40);
      expect(await balanceOf('acc-b'), 60);
    });
  });
}

