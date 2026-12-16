// ============================================================
// FILE: offline_transaction_journal_test.dart
// Path: test/unit/core/utils/offline_transaction_journal_test.dart
// Ρόλος: Tests για την κωδικοποίηση του τοπικού journal (E120).
// ============================================================

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/offline_transaction_journal.dart';

OfflineTransactionJournalEntry _entry({
  String txId = 'tx1',
  OfflineTransactionJournalKind kind = OfflineTransactionJournalKind.create,
  String? categoryId = 'c1',
  String? subcategoryId = 's1',
  String createdAt = '2026-12-09T10:00:00.000',
  OfflineTransactionJournalStatus status =
      OfflineTransactionJournalStatus.pending,
  OfflineTransactionRejectReason? rejectReason,
}) {
  return OfflineTransactionJournalEntry(
    txId: txId,
    kind: kind,
    categoryId: categoryId,
    subcategoryId: subcategoryId,
    createdAt: createdAt,
    status: status,
    rejectReason: rejectReason,
  );
}

void main() {
  group('encode/decode', () {
    test('round-trip διατηρεί όλα τα πεδία', () {
      final entries = [_entry(), _entry(txId: 'tx2', kind: OfflineTransactionJournalKind.edit)];
      final decoded = OfflineTransactionJournal.decode(
        OfflineTransactionJournal.encode(entries),
      );

      expect(decoded, hasLength(2));
      expect(decoded[0].txId, 'tx1');
      expect(decoded[0].kind, OfflineTransactionJournalKind.create);
      expect(decoded[0].categoryId, 'c1');
      expect(decoded[0].subcategoryId, 's1');
      expect(decoded[0].status, OfflineTransactionJournalStatus.pending);
      expect(decoded[1].kind, OfflineTransactionJournalKind.edit);
    });

    test('AUD-047: delete round-trip', () {
      final decoded = OfflineTransactionJournal.decode(
        OfflineTransactionJournal.encode([
          _entry(kind: OfflineTransactionJournalKind.delete),
        ]),
      );
      expect(decoded.single.kind, OfflineTransactionJournalKind.delete);
      expect((jsonDecode(OfflineTransactionJournal.encode([
        _entry(kind: OfflineTransactionJournalKind.delete),
      ])) as Map<String, dynamic>)['items'][0]['kind'], 'delete');
    });

    test('scheduledCreate round-trip', () {
      final decoded = OfflineTransactionJournal.decode(
        OfflineTransactionJournal.encode([
          _entry(kind: OfflineTransactionJournalKind.scheduledCreate),
        ]),
      );
      expect(decoded.single.kind, OfflineTransactionJournalKind.scheduledCreate);
    });

    test('rejected με αιτία round-trip', () {
      final decoded = OfflineTransactionJournal.decode(
        OfflineTransactionJournal.encode([
          _entry(
            status: OfflineTransactionJournalStatus.rejected,
            rejectReason: OfflineTransactionRejectReason.categoryDeleted,
          ),
        ]),
      );
      expect(decoded.single.isRejected, isTrue);
      expect(
        decoded.single.rejectReason,
        OfflineTransactionRejectReason.categoryDeleted,
      );
    });

    test('AUD-026: round-trip για κάθε kind/status/reason', () {
      for (final kind in OfflineTransactionJournalKind.values) {
        final decoded = OfflineTransactionJournal.decode(
          OfflineTransactionJournal.encode([_entry(kind: kind)]),
        );
        expect(decoded.single.kind, kind, reason: 'kind=$kind');
      }

      for (final status in OfflineTransactionJournalStatus.values) {
        final decoded = OfflineTransactionJournal.decode(
          OfflineTransactionJournal.encode([_entry(status: status)]),
        );
        expect(decoded.single.status, status, reason: 'status=$status');
      }

      for (final reason in OfflineTransactionRejectReason.values) {
        final decoded = OfflineTransactionJournal.decode(
          OfflineTransactionJournal.encode([
            _entry(
              status: OfflineTransactionJournalStatus.rejected,
              rejectReason: reason,
            ),
          ]),
        );
        expect(decoded.single.rejectReason, reason, reason: 'reason=$reason');
      }
    });

    test('AUD-026: encode γράφει ρητά literals, όχι enum names', () {
      final raw = OfflineTransactionJournal.encode([
        _entry(),
        _entry(
          txId: 'tx2',
          kind: OfflineTransactionJournalKind.scheduledCreate,
          status: OfflineTransactionJournalStatus.rejected,
          rejectReason: OfflineTransactionRejectReason.subcategoryMissing,
        ),
      ]);
      final items = (jsonDecode(raw) as Map<String, dynamic>)['items'] as List;

      expect((items[0] as Map)['kind'], 'create');
      expect((items[0] as Map)['status'], 'pending');
      expect((items[0] as Map)['reason'], isNull);
      expect((items[1] as Map)['kind'], 'scheduledCreate');
      expect((items[1] as Map)['status'], 'rejected');
      expect((items[1] as Map)['reason'], 'subcategoryMissing');
    });

    test('AUD-026: διαβάζει εγγραφή γραμμένη με τις τιμές της 2.4.11', () {
      final raw = jsonEncode({
        'v': 1,
        'items': [
          {
            'tx': 'tx-legacy',
            'kind': 'scheduledCreate',
            'cat': 'c1',
            'sub': null,
            'at': '2026-12-09T10:00:00.000',
            'status': 'rejected',
            'reason': 'subcategoryDeleted',
          },
        ],
      });

      final decoded = OfflineTransactionJournal.decode(raw);
      expect(decoded, hasLength(1));
      expect(decoded.single.txId, 'tx-legacy');
      expect(
        decoded.single.kind,
        OfflineTransactionJournalKind.scheduledCreate,
      );
      expect(decoded.single.isRejected, isTrue);
      expect(
        decoded.single.rejectReason,
        OfflineTransactionRejectReason.subcategoryDeleted,
      );
    });

    test('κενό/κατεστραμμένο JSON -> κενή λίστα', () {
      expect(OfflineTransactionJournal.decode(null), isEmpty);
      expect(OfflineTransactionJournal.decode(''), isEmpty);
      expect(OfflineTransactionJournal.decode('not-json'), isEmpty);
      expect(OfflineTransactionJournal.decode('{"v":99,"items":[]}'), isEmpty);
      expect(OfflineTransactionJournal.decode('{"v":1,"items":"x"}'), isEmpty);
    });

    test('άγνωστο kind ή κενό txId -> αγνοείται, άγνωστο status -> pending', () {
      final raw = jsonEncode({
        'v': 1,
        'items': [
          {'tx': 'tx1', 'kind': 'unknown', 'at': 'x', 'status': 'pending'},
          {'tx': 'tx2', 'kind': 'create', 'at': 'x', 'status': 'unknown'},
          {'tx': '', 'kind': 'create', 'at': 'x', 'status': 'pending'},
          {'tx': 'tx3', 'kind': 'create', 'at': 'x', 'status': 'pending'},
        ],
      });
      final decoded = OfflineTransactionJournal.decode(raw);
      expect(decoded, hasLength(2));
      expect(decoded.first.txId, 'tx2');
      expect(decoded.first.isPending, isTrue);
      expect(decoded.last.txId, 'tx3');
    });

    test('encode κρατά μόνο τα τελευταία maxEntries', () {
      final entries = List.generate(
        OfflineTransactionJournal.maxEntries + 5,
        (i) => _entry(txId: 'tx$i'),
      );
      final decoded = OfflineTransactionJournal.decode(
        OfflineTransactionJournal.encode(entries),
      );
      expect(decoded, hasLength(OfflineTransactionJournal.maxEntries));
      expect(decoded.first.txId, 'tx5');
      expect(decoded.last.txId, 'tx${entries.length - 1}');
    });

    test('AUD-047: πάνω από maxEntries θυσιάζονται πρώτα τα rejected', () {
      final entries = <OfflineTransactionJournalEntry>[
        for (var i = 0; i < 3; i++)
          _entry(
            txId: 'old-rej-$i',
            status: OfflineTransactionJournalStatus.rejected,
          ),
        for (var i = 0; i < OfflineTransactionJournal.maxEntries; i++)
          _entry(txId: 'keep-$i'),
      ];
      final decoded = OfflineTransactionJournal.decode(
        OfflineTransactionJournal.encode(entries),
      );
      expect(decoded, hasLength(OfflineTransactionJournal.maxEntries));
      expect(decoded.any((e) => e.txId.startsWith('old-rej-')), isFalse);
      expect(decoded.first.txId, 'keep-0');
      expect(decoded.last.txId, 'keep-${OfflineTransactionJournal.maxEntries - 1}');
    });

    test('AUD-047: upsert πάνω από maxEntries θυσιάζει παλαιότερο rejected', () {
      final entries = <OfflineTransactionJournalEntry>[
        _entry(
          txId: 'rej',
          status: OfflineTransactionJournalStatus.rejected,
        ),
        for (var i = 0; i < OfflineTransactionJournal.maxEntries - 1; i++)
          _entry(txId: 'p-$i'),
      ];
      final updated = OfflineTransactionJournal.upsert(
        entries,
        _entry(txId: 'new'),
      );
      expect(updated, hasLength(OfflineTransactionJournal.maxEntries));
      expect(updated.any((e) => e.txId == 'rej'), isFalse);
      expect(updated.last.txId, 'new');
    });

    test('storageKey είναι ανά χρήστη', () {
      expect(
        OfflineTransactionJournal.storageKey('u1'),
        isNot(OfflineTransactionJournal.storageKey('u2')),
      );
      expect(OfflineTransactionJournal.storageKey('u1'), contains('u1'));
    });
  });

  group('upsert/remove', () {
    test('upsert αντικαθιστά ίδιο txId + kind', () {
      final updated = OfflineTransactionJournal.upsert(
        [_entry()],
        _entry(status: OfflineTransactionJournalStatus.rejected),
      );
      expect(updated, hasLength(1));
      expect(updated.single.isRejected, isTrue);
    });

    test('upsert με άλλο kind προσθέτει νέα γραμμή', () {
      final updated = OfflineTransactionJournal.upsert(
        [_entry()],
        _entry(kind: OfflineTransactionJournalKind.edit),
      );
      expect(updated, hasLength(2));
    });

    test('remove αφαιρεί μόνο τον ζητούμενο συνδυασμό', () {
      final updated = OfflineTransactionJournal.remove(
        [
          _entry(),
          _entry(kind: OfflineTransactionJournalKind.edit),
          _entry(txId: 'tx2'),
        ],
        txId: 'tx1',
        kind: OfflineTransactionJournalKind.create,
      );
      expect(updated, hasLength(2));
      expect(
        updated.any(
          (e) => e.txId == 'tx1' && e.kind == OfflineTransactionJournalKind.edit,
        ),
        isTrue,
      );
    });
  });
}
