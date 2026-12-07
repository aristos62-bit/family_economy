// ============================================================
// FILE: aud058_delete_finalize_emulator_test.dart
// Path: integration_test/aud058_delete_finalize_emulator_test.dart
// Ρόλος: Regression test του AUD-058 σε πραγματικό Firestore + Auth emulator
//        με τα κανονικά firestore.rules.
// - Αναπαράγει την κατάσταση μετά το `deleteAccountData()`: root doc με
//   marker που έχει ήδη διαγραφεί.
// - Η `finalizeDeletion()` ΔΕΝ πρέπει να ξαναδιαγράψει το ανύπαρκτο root
//   (οι κανόνες το απορρίπτουν)· πρέπει να προχωρήσει στο Auth delete.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:family_economy/core/services/account_deletion_service.dart';
import 'package:family_economy/core/utils/account_deletion_policy.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test(
    'AUD-058: finalizeDeletion με ήδη διαγραμμένο root -> Auth delete',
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

      final auth = FirebaseAuth.instance;
      await auth.useAuthEmulator('127.0.0.1', 9099);

      final email =
          'aud058-${DateTime.now().microsecondsSinceEpoch}@example.com';
      const password = 'Aud058Test!';
      final credentials = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credentials.user!;
      final uid = user.uid;

      // Πρόσφατη σύνδεση, όπως κάνει η εφαρμογή πριν τη διαγραφή.
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );

      // Κατάσταση μετά το `deleteAccountData()`: marker γράφτηκε και το root
      // doc διαγράφηκε επιτυχώς (οι κανόνες το επιτρέπουν με marker).
      final userRef = db.collection('users').doc(uid);
      await userRef.set(<String, dynamic>{
        AccountDeletionPolicy.markerField: true,
        AccountDeletionPolicy.markerTimestampField:
            FieldValue.serverTimestamp(),
      });
      await userRef.delete();
      expect((await userRef.get()).exists, isFalse);

      final report = AccountDeletionReport(
        outcome: AccountDeletionOutcome.complete,
        totalDeleted: 0,
        failures: const <String>[],
        duration: Duration.zero,
        timestamp: DateTime.now(),
      );

      final service = AccountDeletionService(userId: uid, firestore: db);
      final finalized = await service.finalizeDeletion(
        report,
        () => user.delete(),
      );

      // Πριν τη διόρθωση η δεύτερη διαγραφή του root απορριπτόταν από τους
      // κανόνες, ο marker ξαναγραφόταν και η finalize επέστρεφε false.
      expect(finalized, isTrue, reason: 'Το Auth delete πρέπει να ολοκληρωθεί');
      expect(auth.currentUser, isNull);
    },
  );
}
