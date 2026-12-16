// ============================================================
// FILE: offline_transaction_reconciler.dart
// Path: lib/core/services/offline_transaction_reconciler.dart
// Ρόλος: Έλεγχος των κινήσεων που έμειναν στην τοπική ουρά (E120)
// μόλις επιστρέψει το δίκτυο.
// - Περιμένει να αδειάσει η ουρά του Firestore (με timeout).
// - Server read επιβεβαιώνει ποιες εγγραφές εφαρμόστηκαν.
// - Όσες δεν εφαρμόστηκαν λόγω χαμένης αναφοράς σημαίνονται
//   «δεν καταχωρήθηκε» και εμφανίζονται στον χρήστη.
// - Καμία αυτόματη επανεγγραφή, κανένα ποσό στο journal.
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:family_economy/core/services/offline_transaction_journal_service.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/offline_transaction_journal.dart';
import 'package:family_economy/core/utils/transaction_reference_policy.dart';
import 'package:family_economy/services/notifications_service.dart';

/// Αποτέλεσμα μίας προσπάθειας reconciliation.
class OfflineReconcileReport {
  const OfflineReconcileReport({
    required this.rejected,
    required this.postponed,
    required this.reconciled,
  });

  final List<OfflineTransactionJournalEntry> rejected;
  final bool postponed;
  final int reconciled;
}

/// Συμφιλίωση τοπικού journal με τον server.
class OfflineTransactionReconciler {
  OfflineTransactionReconciler({
    FirebaseFirestore? db,
    OfflineTransactionJournalService? journal,
  }) : _db = db ?? FirebaseFirestore.instance,
       _journal = journal ?? OfflineTransactionJournalService.instance;

  static final OfflineTransactionReconciler instance =
      OfflineTransactionReconciler();

  static const Duration _queueTimeout = Duration(seconds: 10);
  static const Duration _readTimeout = Duration(seconds: 10);
  static const Duration _notifyTimeout = Duration(seconds: 3);

  final FirebaseFirestore _db;
  final OfflineTransactionJournalService _journal;

  /// Ενημερώνεται με τις εγγραφές που δεν καταχωρήθηκαν.
  final ValueNotifier<List<OfflineTransactionJournalEntry>> rejected =
      ValueNotifier<List<OfflineTransactionJournalEntry>>(
        const <OfflineTransactionJournalEntry>[],
      );

  Future<OfflineReconcileReport>? _running;

  /// Εκτελεί reconciliation για τον [userId].
  ///
  /// Δεν πετάει. Αν η ουρά δεν αδειάσει εγκαίρως ή το δίκτυο λείπει,
  /// επιστρέφει `postponed: true` και κρατά το journal για αργότερα.
  Future<OfflineReconcileReport> reconcile(String userId) {
    final uid = userId.trim();
    if (uid.isEmpty) {
      return Future<OfflineReconcileReport>.value(
        const OfflineReconcileReport(
          rejected: <OfflineTransactionJournalEntry>[],
          postponed: false,
          reconciled: 0,
        ),
      );
    }

    final running = _running;
    if (running != null) return running;

    final future = _reconcile(uid);
    _running = future;
    return future.whenComplete(() {
      if (identical(_running, future)) _running = null;
    });
  }

  Future<OfflineReconcileReport> _reconcile(String uid) async {
    final pending = await _journal.pending(uid);
    if (pending.isEmpty) {
      _publishRejected(await _journal.rejectedEntries(uid));
      return OfflineReconcileReport(
        rejected: rejected.value,
        postponed: false,
        reconciled: 0,
      );
    }

    try {
      await _db.waitForPendingWrites().timeout(_queueTimeout);
    } catch (e) {
      DebugConfig.print(
        'reconciler: postponed (queue not empty/offline): ${e.runtimeType}',
      );
      _publishRejected(await _journal.rejectedEntries(uid));
      return OfflineReconcileReport(
        rejected: rejected.value,
        postponed: true,
        reconciled: 0,
      );
    }

    var reconciled = 0;
    var newlyRejected = 0;
    var postponed = false;

    for (final entry in pending) {
      try {
        final snapshot = await _transactionRef(
          uid,
          entry.txId,
        ).get(const GetOptions(source: Source.server)).timeout(_readTimeout);

        if (entry.kind == OfflineTransactionJournalKind.delete) {
          // AUD-047: offline delete = soft delete (`deleted: true`) ή πλήρης
          // απουσία του doc — και τα δύο σημαίνουν ότι η διαγραφή ίσχυσε.
          final data = snapshot.exists ? snapshot.data() : null;
          if (!snapshot.exists || data?['deleted'] == true) {
            await _journal.remove(uid: uid, txId: entry.txId, kind: entry.kind);
            reconciled++;
          } else {
            await _reject(uid, entry, OfflineTransactionRejectReason.unknown);
            newlyRejected++;
          }
          continue;
        }

        if (entry.kind == OfflineTransactionJournalKind.edit) {
          if (!snapshot.exists) {
            await _reject(uid, entry, OfflineTransactionRejectReason.unknown);
            newlyRejected++;
            continue;
          }

          final data = snapshot.data() ?? const <String, dynamic>{};
          final currentCategory = TransactionReferencePolicy.normalizeId(
            data['category_id'] as String?,
          );
          final currentSubcategory = TransactionReferencePolicy.normalizeId(
            data['subcategory_id'] as String?,
          );
          final expectedCategory = TransactionReferencePolicy.normalizeId(
            entry.categoryId,
          );
          final expectedSubcategory = TransactionReferencePolicy.normalizeId(
            entry.subcategoryId,
          );

          if (currentCategory == expectedCategory &&
              currentSubcategory == expectedSubcategory) {
            await _journal.remove(uid: uid, txId: entry.txId, kind: entry.kind);
            reconciled++;
          } else {
            final reason = await _referenceRejectReason(uid, entry);
            await _reject(uid, entry, reason);
            newlyRejected++;
          }
          continue;
        }

        // create / scheduledCreate
        if (snapshot.exists) {
          await _journal.remove(uid: uid, txId: entry.txId, kind: entry.kind);
          reconciled++;
          continue;
        }

        final reason = await _referenceRejectReason(uid, entry);
        await _reject(uid, entry, reason);
        newlyRejected++;
      } catch (e) {
        // Δίκτυο/άδεια: δεν γνωρίζουμε — κρατάμε το journal και σταματάμε.
        DebugConfig.print(
          'reconciler: postponed for ${entry.kind.name}: ${e.runtimeType}',
        );
        postponed = true;
        break;
      }
    }

    _publishRejected(await _journal.rejectedEntries(uid));

    if (newlyRejected > 0) {
      await _notifyRejected(newlyRejected);
    }

    DebugConfig.print(
      'reconciler: reconciled=$reconciled rejected=$newlyRejected '
      'postponed=$postponed',
    );

    return OfflineReconcileReport(
      rejected: rejected.value,
      postponed: postponed,
      reconciled: reconciled,
    );
  }

  Future<void> _reject(
    String uid,
    OfflineTransactionJournalEntry entry,
    OfflineTransactionRejectReason reason,
  ) async {
    await _journal.markRejected(
      uid: uid,
      txId: entry.txId,
      kind: entry.kind,
      reason: reason,
    );
  }

  /// Ελέγχει τις αναφορές της εγγραφής στον server και επιστρέφει αιτία.
  Future<OfflineTransactionRejectReason> _referenceRejectReason(
    String uid,
    OfflineTransactionJournalEntry entry,
  ) async {
    final categoryId = TransactionReferencePolicy.normalizeId(entry.categoryId);
    if (categoryId == null) {
      return OfflineTransactionRejectReason.unknown;
    }

    try {
      final categorySnap = await _categoryRef(
        uid,
        categoryId,
      ).get(const GetOptions(source: Source.server)).timeout(_readTimeout);
      if (!categorySnap.exists) {
        return OfflineTransactionRejectReason.categoryMissing;
      }
      if (categorySnap.data()?['deleted'] == true) {
        return OfflineTransactionRejectReason.categoryDeleted;
      }

      final subcategoryId = TransactionReferencePolicy.normalizeId(
        entry.subcategoryId,
      );
      if (subcategoryId == null) {
        return OfflineTransactionRejectReason.unknown;
      }

      final subSnap = await _categoryRef(uid, categoryId)
          .collection('subcategories')
          .doc(subcategoryId)
          .get(const GetOptions(source: Source.server))
          .timeout(_readTimeout);

      if (!subSnap.exists) {
        return OfflineTransactionRejectReason.subcategoryMissing;
      }
      if (subSnap.data()?['deleted'] == true) {
        return OfflineTransactionRejectReason.subcategoryDeleted;
      }

      return OfflineTransactionRejectReason.unknown;
    } catch (e) {
      DebugConfig.print(
        'reconciler: reference check failed: ${e.runtimeType}',
      );
      return OfflineTransactionRejectReason.unknown;
    }
  }

  /// AUD-047: ενημερώνει το notifier μόνο όταν η λίστα των rejected αλλάξει
  /// πραγματικά, ώστε κάθε reconcile να μην προκαλεί άσκοπα rebuilds.
  void _publishRejected(List<OfflineTransactionJournalEntry> next) {
    final previous = rejected.value;
    if (_sameEntries(previous, next)) return;
    rejected.value = next;
  }

  bool _sameEntries(
    List<OfflineTransactionJournalEntry> a,
    List<OfflineTransactionJournalEntry> b,
  ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final x = a[i];
      final y = b[i];
      if (x.txId != y.txId ||
          x.kind != y.kind ||
          x.status != y.status ||
          x.rejectReason != y.rejectReason ||
          x.createdAt != y.createdAt) {
        return false;
      }
    }
    return true;
  }

  Future<void> _notifyRejected(int count) async {
    try {
      await NotificationsService()
          .showImmediateNotification(
            title: 'Μη ολοκληρωμένες κινήσεις',
            message: count == 1
                ? 'Μία κίνηση δεν ολοκληρώθηκε στον διακομιστή. '
                      'Ανοίξτε τις Κινήσεις για να δείτε τι χρειάζεται.'
                : '$count κινήσεις δεν ολοκληρώθηκαν στον διακομιστή. '
                      'Ανοίξτε τις Κινήσεις για να δείτε τι χρειάζεται.',
          )
          .timeout(_notifyTimeout);
    } catch (e) {
      DebugConfig.print('reconciler: notification failed: $e');
    }
  }

  DocumentReference<Map<String, dynamic>> _transactionRef(
    String uid,
    String txId,
  ) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('transactions')
        .doc(txId);
  }

  DocumentReference<Map<String, dynamic>> _categoryRef(
    String uid,
    String categoryId,
  ) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('categories')
        .doc(categoryId);
  }
}
