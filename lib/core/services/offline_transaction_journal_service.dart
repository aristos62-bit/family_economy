// ============================================================
// FILE: offline_transaction_journal_service.dart
// Path: lib/core/services/offline_transaction_journal_service.dart
// Ρόλος: Αποθήκευση του τοπικού journal κινήσεων (E120) σε
// SharedPreferences, ανά χρήστη.
// - Best-effort: καμία αποτυχία δεν μπλοκάρει την εγγραφή.
// - Περιέχει μόνο IDs/τύπο/κατάσταση — ποτέ ποσά.
// ============================================================

import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/offline_transaction_journal.dart';

typedef JournalPrefsLoader = Future<SharedPreferences> Function();

/// Υπηρεσία τοπικού journal για offline κινήσεις.
class OfflineTransactionJournalService {
  OfflineTransactionJournalService({JournalPrefsLoader? prefsLoader})
    : _prefsLoader = prefsLoader ?? SharedPreferences.getInstance;

  static final OfflineTransactionJournalService instance =
      OfflineTransactionJournalService();

  static const Duration _prefsTimeout = Duration(seconds: 2);

  final JournalPrefsLoader _prefsLoader;

  /// Σειριακή εκτέλεση read-modify-write ώστε δύο γρήγορες εγγραφές να μη
  /// χάσουν η μία την άλλη.
  Future<void> _queue = Future<void>.value();

  Future<T> _serial<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    return completer.future;
  }

  Future<SharedPreferences> _prefs() =>
      _prefsLoader().timeout(_prefsTimeout);

  Future<List<OfflineTransactionJournalEntry>> read(String uid) async {
    if (uid.trim().isEmpty) return const <OfflineTransactionJournalEntry>[];

    try {
      final prefs = await _prefs();
      return OfflineTransactionJournal.decode(
        prefs.getString(OfflineTransactionJournal.storageKey(uid.trim())),
      );
    } catch (e) {
      DebugConfig.print('journal: read failed: $e');
      return const <OfflineTransactionJournalEntry>[];
    }
  }

  Future<List<OfflineTransactionJournalEntry>> pending(String uid) async {
    final entries = await read(uid);
    return entries.where((e) => e.isPending).toList();
  }

  Future<List<OfflineTransactionJournalEntry>> rejectedEntries(
    String uid,
  ) async {
    final entries = await read(uid);
    return entries.where((e) => e.isRejected).toList();
  }

  /// Καταγραφή πριν από την εγγραφή. Επιστρέφει `false` σε αποτυχία.
  Future<bool> add({
    required String uid,
    required String txId,
    required OfflineTransactionJournalKind kind,
    String? categoryId,
    String? subcategoryId,
  }) {
    if (uid.trim().isEmpty || txId.trim().isEmpty) {
      return Future<bool>.value(false);
    }

    return _serial(() async {
      try {
        final prefs = await _prefs();
        final key = OfflineTransactionJournal.storageKey(uid.trim());
        final entries = OfflineTransactionJournal.decode(
          prefs.getString(key),
        );
        final updated = OfflineTransactionJournal.upsert(
          entries,
          OfflineTransactionJournalEntry(
            txId: txId.trim(),
            kind: kind,
            categoryId: TransactionReferenceIds.normalize(categoryId),
            subcategoryId: TransactionReferenceIds.normalize(subcategoryId),
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
        await prefs
            .setString(key, OfflineTransactionJournal.encode(updated))
            .timeout(_prefsTimeout);
        DebugConfig.print(
          'journal: add kind=${kind.name} entries=${updated.length}',
        );
        return true;
      } catch (e) {
        DebugConfig.print('journal: add failed: $e');
        return false;
      }
    });
  }

  /// Αφαίρεση όταν η εγγραφή επιβεβαιώθηκε/απορρίφθηκε άμεσα.
  Future<void> remove({
    required String uid,
    required String txId,
    required OfflineTransactionJournalKind kind,
  }) {
    if (uid.trim().isEmpty || txId.trim().isEmpty) {
      return Future<void>.value();
    }

    return _serial(() async {
      try {
        final prefs = await _prefs();
        final key = OfflineTransactionJournal.storageKey(uid.trim());
        final entries = OfflineTransactionJournal.decode(
          prefs.getString(key),
        );
        final updated = OfflineTransactionJournal.remove(
          entries,
          txId: txId.trim(),
          kind: kind,
        );
        await prefs
            .setString(key, OfflineTransactionJournal.encode(updated))
            .timeout(_prefsTimeout);
        DebugConfig.print(
          'journal: remove kind=${kind.name} entries=${updated.length}',
        );
      } catch (e) {
        DebugConfig.print('journal: remove failed: $e');
      }
    });
  }

  /// Σήμανση ως «δεν καταχωρήθηκε» με αιτία.
  Future<void> markRejected({
    required String uid,
    required String txId,
    required OfflineTransactionJournalKind kind,
    required OfflineTransactionRejectReason reason,
  }) {
    if (uid.trim().isEmpty || txId.trim().isEmpty) {
      return Future<void>.value();
    }

    return _serial(() async {
      try {
        final prefs = await _prefs();
        final key = OfflineTransactionJournal.storageKey(uid.trim());
        final entries = OfflineTransactionJournal.decode(
          prefs.getString(key),
        );

        final updated = <OfflineTransactionJournalEntry>[];
        for (final entry in entries) {
          if (entry.txId == txId.trim() && entry.kind == kind) {
            updated.add(
              entry.copyWith(
                status: OfflineTransactionJournalStatus.rejected,
                rejectReason: reason,
              ),
            );
          } else {
            updated.add(entry);
          }
        }

        await prefs
            .setString(key, OfflineTransactionJournal.encode(updated))
            .timeout(_prefsTimeout);
        DebugConfig.print(
          'journal: rejected kind=${kind.name} reason=${reason.name}',
        );
      } catch (e) {
        DebugConfig.print('journal: mark rejected failed: $e');
      }
    });
  }

  /// Καθαρισμός όλων των απορριφθέντων (μετά την ενημέρωση του χρήστη).
  Future<void> clearRejected(String uid) {
    if (uid.trim().isEmpty) return Future<void>.value();

    return _serial(() async {
      try {
        final prefs = await _prefs();
        final key = OfflineTransactionJournal.storageKey(uid.trim());
        final entries = OfflineTransactionJournal.decode(
          prefs.getString(key),
        );
        final updated = entries.where((e) => !e.isRejected).toList();
        await prefs
            .setString(key, OfflineTransactionJournal.encode(updated))
            .timeout(_prefsTimeout);
        DebugConfig.print('journal: cleared rejected');
      } catch (e) {
        DebugConfig.print('journal: clear rejected failed: $e');
      }
    });
  }
}

/// Μικρό helper για κανονικοποίηση ids χωρίς εξάρτηση από policy αρχεία.
class TransactionReferenceIds {
  TransactionReferenceIds._();

  static String? normalize(String? id) {
    final value = id?.trim() ?? '';
    return value.isEmpty ? null : value;
  }
}
