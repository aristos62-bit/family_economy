// ============================================================
// FILE: offline_transaction_journal_service_test.dart
// Path: test/unit/core/services/offline_transaction_journal_service_test.dart
// Ρόλος: Tests αποθήκευσης του journal (E120) με mock SharedPreferences.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_economy/core/services/offline_transaction_journal_service.dart';
import 'package:family_economy/core/utils/offline_transaction_journal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('add → pending και ανά χρήστη απομόνωση', () async {
    final service = OfflineTransactionJournalService();

    await service.add(
      uid: 'u1',
      txId: 'tx1',
      kind: OfflineTransactionJournalKind.create,
      categoryId: 'c1',
      subcategoryId: 's1',
    );
    await service.add(
      uid: 'u2',
      txId: 'tx2',
      kind: OfflineTransactionJournalKind.create,
      categoryId: 'c1',
    );

    final u1 = await service.pending('u1');
    final u2 = await service.pending('u2');
    expect(u1, hasLength(1));
    expect(u1.single.txId, 'tx1');
    expect(u2, hasLength(1));
    expect(u2.single.txId, 'tx2');
  });

  test('add με κενό uid/txId -> false', () async {
    final service = OfflineTransactionJournalService();
    expect(
      await service.add(
        uid: ' ',
        txId: 'tx1',
        kind: OfflineTransactionJournalKind.create,
      ),
      isFalse,
    );
    expect(
      await service.add(
        uid: 'u1',
        txId: '',
        kind: OfflineTransactionJournalKind.create,
      ),
      isFalse,
    );
  });

  test('remove αφαιρεί μόνο το ζητούμενο είδος', () async {
    final service = OfflineTransactionJournalService();
    await service.add(
      uid: 'u1',
      txId: 'tx1',
      kind: OfflineTransactionJournalKind.create,
    );
    await service.add(
      uid: 'u1',
      txId: 'tx1',
      kind: OfflineTransactionJournalKind.edit,
    );

    await service.remove(
      uid: 'u1',
      txId: 'tx1',
      kind: OfflineTransactionJournalKind.create,
    );

    final pending = await service.pending('u1');
    expect(pending, hasLength(1));
    expect(pending.single.kind, OfflineTransactionJournalKind.edit);
  });

  test('markRejected + rejectedEntries + clearRejected', () async {
    final service = OfflineTransactionJournalService();
    await service.add(
      uid: 'u1',
      txId: 'tx1',
      kind: OfflineTransactionJournalKind.create,
      categoryId: 'c1',
    );

    await service.markRejected(
      uid: 'u1',
      txId: 'tx1',
      kind: OfflineTransactionJournalKind.create,
      reason: OfflineTransactionRejectReason.categoryDeleted,
    );

    expect(await service.pending('u1'), isEmpty);
    final rejected = await service.rejectedEntries('u1');
    expect(rejected, hasLength(1));
    expect(
      rejected.single.rejectReason,
      OfflineTransactionRejectReason.categoryDeleted,
    );

    await service.clearRejected('u1');
    expect(await service.rejectedEntries('u1'), isEmpty);
  });

  test('AUD-047: delete add/remove/markRejected/clearRejected', () async {
    final service = OfflineTransactionJournalService();
    expect(
      await service.add(
        uid: 'u1',
        txId: 'tx1',
        kind: OfflineTransactionJournalKind.delete,
      ),
      isTrue,
    );
    final pending = await service.pending('u1');
    expect(pending.single.kind, OfflineTransactionJournalKind.delete);
    expect(pending.single.categoryId, isNull);
    expect(pending.single.subcategoryId, isNull);

    await service.markRejected(
      uid: 'u1',
      txId: 'tx1',
      kind: OfflineTransactionJournalKind.delete,
      reason: OfflineTransactionRejectReason.unknown,
    );
    final rejected = await service.rejectedEntries('u1');
    expect(rejected.single.kind, OfflineTransactionJournalKind.delete);
    expect(rejected.single.isRejected, isTrue);

    await service.clearRejected('u1');
    expect(await service.rejectedEntries('u1'), isEmpty);

    await service.add(
      uid: 'u1',
      txId: 'tx1',
      kind: OfflineTransactionJournalKind.delete,
    );
    await service.remove(
      uid: 'u1',
      txId: 'tx1',
      kind: OfflineTransactionJournalKind.delete,
    );
    expect(await service.pending('u1'), isEmpty);
  });

  test('κενό uid δεν διαβάζει δεδομένα', () async {
    final service = OfflineTransactionJournalService();
    expect(await service.read(''), isEmpty);
    expect(await service.pending('  '), isEmpty);
  });
}
