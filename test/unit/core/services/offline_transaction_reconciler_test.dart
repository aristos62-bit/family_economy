// ============================================================
// FILE: offline_transaction_reconciler_test.dart
// Path: test/unit/core/services/offline_transaction_reconciler_test.dart
// Ρόλος: Tests συμφιλίωσης journal ↔ server (E120) με in-memory Firestore.
// - Επιβεβαιώνει ότι εφαρμοσμένες εγγραφές καθαρίζονται και ότι οι
//   χαμένες αναφορές σημαίνονται «δεν καταχωρήθηκε» με αιτία.
// - Δεν καλύπτει πραγματικό δίκτυο/timeouts πέρα από το queue waiter.
// ============================================================

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_economy/core/services/offline_transaction_journal_service.dart';
import 'package:family_economy/core/services/offline_transaction_reconciler.dart';
import 'package:family_economy/core/utils/offline_transaction_journal.dart';

class _FakeDb extends FakeFirebaseFirestore {
  bool failQueue = false;

  @override
  Future<void> waitForPendingWrites() async {
    if (failQueue) throw StateError('offline');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const userId = 'user-1';

  late _FakeDb db;
  late OfflineTransactionJournalService journal;
  late OfflineTransactionReconciler reconciler;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    db = _FakeDb();
    journal = OfflineTransactionJournalService();
    reconciler = OfflineTransactionReconciler(db: db, journal: journal);
  });

  Future<void> seedCategory({
    String id = 'cat1',
    bool deleted = false,
  }) {
    return db
        .collection('users')
        .doc(userId)
        .collection('categories')
        .doc(id)
        .set(<String, dynamic>{
          'user_id': userId,
          'name': 'Κατηγορία',
          'type': 'expense',
          'deleted': deleted,
          'hidden': false,
        });
  }

  Future<void> seedSubcategory({
    String id = 'sub1',
    bool deleted = false,
  }) {
    return db
        .collection('users')
        .doc(userId)
        .collection('categories')
        .doc('cat1')
        .collection('subcategories')
        .doc(id)
        .set(<String, dynamic>{
          'user_id': userId,
          'category_id': 'cat1',
          'name': 'Υποκατηγορία',
          'deleted': deleted,
          'hidden': false,
        });
  }

  Future<void> seedTransaction({
    String id = 'tx1',
    String? categoryId = 'cat1',
    String? subcategoryId = 'sub1',
  }) {
    return db
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .doc(id)
        .set(<String, dynamic>{
          'user_id': userId,
          'category_id': categoryId,
          'subcategory_id': subcategoryId,
          'deleted': false,
        });
  }

  Future<void> addJournal({
    String txId = 'tx1',
    OfflineTransactionJournalKind kind =
        OfflineTransactionJournalKind.create,
    String? categoryId = 'cat1',
    String? subcategoryId = 'sub1',
  }) {
    return journal.add(
      uid: userId,
      txId: txId,
      kind: kind,
      categoryId: categoryId,
      subcategoryId: subcategoryId,
    );
  }

  test('create που εφαρμόστηκε -> καθαρίζει το journal', () async {
    await seedTransaction();
    await addJournal();

    final report = await reconciler.reconcile(userId);

    expect(report.postponed, isFalse);
    expect(report.reconciled, 1);
    expect(report.rejected, isEmpty);
    expect(await journal.pending(userId), isEmpty);
  });

  test('create που δεν εφαρμόστηκε + deleted κατηγορία -> rejected', () async {
    await seedCategory(deleted: true);
    await addJournal();

    final report = await reconciler.reconcile(userId);

    expect(report.postponed, isFalse);
    expect(report.reconciled, 0);
    expect(report.rejected, hasLength(1));
    expect(
      report.rejected.single.rejectReason,
      OfflineTransactionRejectReason.categoryDeleted,
    );
    expect(await journal.pending(userId), isEmpty);
    expect(await journal.rejectedEntries(userId), hasLength(1));
  });

  test('create που δεν εφαρμόστηκε + deleted υποκατηγορία -> rejected', () async {
    await seedCategory();
    await seedSubcategory(deleted: true);
    await addJournal();

    final report = await reconciler.reconcile(userId);

    expect(report.rejected, hasLength(1));
    expect(
      report.rejected.single.rejectReason,
      OfflineTransactionRejectReason.subcategoryDeleted,
    );
  });

  test('create που δεν εφαρμόστηκε + missing κατηγορία -> rejected', () async {
    await addJournal();

    final report = await reconciler.reconcile(userId);

    expect(report.rejected, hasLength(1));
    expect(
      report.rejected.single.rejectReason,
      OfflineTransactionRejectReason.categoryMissing,
    );
  });

  test('edit που εφαρμόστηκε (ίδιες αναφορές) -> καθαρίζει το journal', () async {
    await seedCategory();
    await seedSubcategory();
    await seedTransaction();
    await addJournal(kind: OfflineTransactionJournalKind.edit);

    final report = await reconciler.reconcile(userId);

    expect(report.reconciled, 1);
    expect(report.rejected, isEmpty);
    expect(await journal.pending(userId), isEmpty);
  });

  test('edit που δεν εφαρμόστηκε -> rejected', () async {
    await seedCategory();
    await seedSubcategory();
    await seedTransaction(subcategoryId: 'sub-old');
    await addJournal(kind: OfflineTransactionJournalKind.edit);

    final report = await reconciler.reconcile(userId);

    expect(report.reconciled, 0);
    expect(report.rejected, hasLength(1));
    expect(
      report.rejected.single.rejectReason,
      OfflineTransactionRejectReason.unknown,
    );
  });

  test('scheduledCreate που εφαρμόστηκε -> καθαρίζει το journal', () async {
    await seedTransaction();
    await addJournal(kind: OfflineTransactionJournalKind.scheduledCreate);

    final report = await reconciler.reconcile(userId);

    expect(report.reconciled, 1);
    expect(await journal.pending(userId), isEmpty);
  });

  test('ουρά που δεν αδειάζει -> postponed και κρατά το journal', () async {
    db.failQueue = true;
    await addJournal();

    final report = await reconciler.reconcile(userId);

    expect(report.postponed, isTrue);
    expect(report.reconciled, 0);
    expect(await journal.pending(userId), hasLength(1));
  });
}
