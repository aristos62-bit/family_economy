// ============================================================
// FILE: aud042_transfer_offline_emulator_test.dart
// Path: integration_test/aud042_transfer_offline_emulator_test.dart
// Ρόλος: End-to-end πρώτη μεταφορά offline σε πραγματικό Firestore emulator.
// - Νέος χρήστης χωρίς κατηγορία «Μεταφορά»· η κατηγορία, τα 2 σκέλη και
//   οι 2 ενημερώσεις υπολοίπων μπαίνουν σε ΕΝΑ batch.
// - Με κλειστό δίκτυο το batch μένει στην τοπική ουρά (cache) και
//   ολοκληρώνεται μόνο όταν ανοίξει ξανά το δίκτυο — χωρίς απώλεια.
// - Τρέχει ΜΟΝΟ σε demo project + τοπικό emulator (βλ. tools/emulator_test).
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:family_economy/core/data/onboarding_defaults.dart';
import 'package:family_economy/core/services/transactions_actions_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test(
    'offline πρώτη μεταφορά -> ένα batch στην ουρά, sync όταν επιστρέψει',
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

      final uid = 'aud042-${DateTime.now().microsecondsSinceEpoch}';
      final userDoc = db.collection('users').doc(uid);
      final accountCol = userDoc.collection('accounts');
      final txCol = userDoc.collection('transactions');
      final categoryCol = userDoc.collection('categories');

      Future<void> seedAccount(String id, double balance) {
        return accountCol.doc(id).set(<String, dynamic>{
          'uuid': id,
          'current_balance': balance,
          'updated_at': Timestamp.now(),
        });
      }

      await seedAccount('acc-a', 100);
      await seedAccount('acc-b', 0);

      // Καμία κατηγορία «Μεταφορά» πριν την πρώτη μεταφορά.
      expect((await categoryCol.doc('cat-transfer').get()).exists, isFalse);

      await db.disableNetwork();

      final service = TransactionsActionsService(db: db);
      final pending = service.create(
        userId: uid,
        transactionType: 'transfer',
        date: DateTime(2026, 12, 6),
        amountAbs: 30,
        currency: 'EUR',
        accountUuid: 'acc-a',
        targetAccountUuid: 'acc-b',
      );

      // Το batch γράφεται στην τοπική ουρά· περιμένουμε να εμφανιστούν
      // τοπικά και τα 2 σκέλη και η κατηγορία.
      var cachedLegs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      var cachedCategoryExists = false;
      for (var i = 0; i < 50; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        cachedLegs = (await txCol.get(
          const GetOptions(source: Source.cache),
        )).docs;
        cachedCategoryExists =
            (await categoryCol
                    .doc('cat-transfer')
                    .get(const GetOptions(source: Source.cache)))
                .exists;
        if (cachedLegs.length == 2 && cachedCategoryExists) break;
      }
      expect(
        cachedLegs.length,
        2,
        reason: 'Τα 2 σκέλη πρέπει να είναι στην τοπική ουρά',
      );
      expect(
        cachedCategoryExists,
        isTrue,
        reason: 'Η κατηγορία πρέπει να είναι στο ίδιο batch',
      );
      for (final leg in cachedLegs) {
        expect(
          leg.data()['category_id'],
          OnboardingDefaults.transferCategoryId,
        );
      }

      // Με το δίκτυο ακόμη κλειστό, το write δεν έχει επιβεβαιωθεί.
      var completed = false;
      unawaited(pending.then((_) => completed = true));
      await Future<void>.delayed(const Duration(seconds: 1));
      expect(completed, isFalse);

      // Επιστροφή δικτύου: ολόκληρο το batch συγχρονίζεται.
      await db.enableNetwork();
      await pending.timeout(const Duration(seconds: 20));

      final serverLegs = await txCol.get();
      expect(serverLegs.docs.length, 2);
      final amounts =
          serverLegs.docs
              .map((leg) => (leg.data()['amount'] as num).toDouble())
              .toList()
            ..sort();
      expect(amounts, <double>[-30, 30]);
      for (final leg in serverLegs.docs) {
        expect(
          leg.data()['category_id'],
          OnboardingDefaults.transferCategoryId,
        );
      }

      final category = await categoryCol.doc('cat-transfer').get();
      expect(category.exists, isTrue);
      expect(category.data()!['type'], 'transfer');
      expect(category.data()!['is_system'], isTrue);
      expect(category.data()!['hidden'], isTrue);

      final accA = await accountCol.doc('acc-a').get();
      final accB = await accountCol.doc('acc-b').get();
      expect((accA.data()!['current_balance'] as num).toDouble(), 70);
      expect((accB.data()!['current_balance'] as num).toDouble(), 30);
    },
  );
}
