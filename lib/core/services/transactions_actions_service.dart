// ============================================================
// FILE: transactions_actions_service.dart
// Path: lib/core/services/transactions_actions_service.dart
//
// Ρόλος: ΕΝΙΑΙΟ σημείο αλήθειας για:
// 1) Εισαγωγή (income/expense/transfer)
// 2) Μεταβολή (income/expense/transfer)
// 3) Διαγραφή (income/expense/transfer)
// + ΕΝΗΜΕΡΩΣΗ ΥΠΟΛΟΙΠΩΝ ΛΟΓΑΡΙΑΣΜΩΝ (balances) ΜΟΝΟ ΕΔΩ
//
// ✅ Στόχος: Οι σελίδες ΔΕΝ υπολογίζουν balances με άλλο τρόπο.
// ✅ Online/Offline: όλα με batch + cache fallback όπου χρειάζεται.
// ✅ Soft-delete: deleted=true (όπως ήδη έχεις)
//
// Σημείωση: Κρατάμε τη λογική που ήδη έχεις για delete/edit transfers,
// και προσθέτουμε "create" (insert) ώστε να καλούν όλοι αυτό το service.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import 'package:family_economy/core/data/onboarding_defaults.dart';
import 'package:family_economy/core/utils/account_balance.dart';
import 'package:family_economy/core/utils/account_budget_usage.dart';
import 'package:family_economy/core/utils/account_delete_guard.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/transaction_write_policy.dart';

/// Αποτέλεσμα ελέγχου επάρκειας υπολοίπου (AUD-023).
enum BalanceCheckResult { ok, insufficient, unavailable }

/// Έκβαση online διαγραφής κίνησης (AUD-039).
enum TransactionDeleteOutcome {
  deleted,
  alreadyDeleted,
  notFound,
  scheduledPending,
  inconsistentPair,
}

/// Έκβαση online επεξεργασίας κίνησης (AUD-039).
enum TransactionEditOutcome {
  saved,
  alreadyDeleted,
  notFound,
  scheduledPending,
  inconsistentPair,
}

class TransactionsActionsService {
  final FirebaseFirestore _db;
  final Uuid _uuid;
  String? _transferCategoryCache;

  TransactionsActionsService({FirebaseFirestore? db, Uuid? uuid})
    : _db = db ?? FirebaseFirestore.instance,
      _uuid = uuid ?? const Uuid();

  // ============================================================
  // PUBLIC API (ένα σημείο για όλα)
  // ============================================================

  /// ------------------------------------------------------------
  /// CREATE: Income / Expense / Transfer
  /// ------------------------------------------------------------
  ///
  /// - Income/Expense: γράφει 1 transaction doc
  /// - Transfer: γράφει 2 transaction docs με κοινό transfer_group_id
  /// - ΠΑΝΤΑ ενημερώνει balances με FieldValue.increment μέσα στο ίδιο batch
  ///
  /// Returns:
  /// - income/expense: transactionUuid
  /// - transfer: transferGroupId
  Future<String> create({
    required String userId,
    required String transactionType, // 'income' | 'expense' | 'transfer'
    required DateTime date,
    required double amountAbs, // ΠΑΝΤΑ θετικό
    required String currency,

    // Source account (πάντα απαιτείται)
    required String accountUuid,

    // Transfer target (μόνο για transfer)
    String? targetAccountUuid,

    // Category (μόνο για non-transfer)
    String? categoryUuid,
    String? subcategoryUuid,

    String? notes,
    List<String>? tagIds,

    /// E120: προαιρετικό προκαθορισμένο doc id, ώστε ο caller να μπορεί να
    /// γράψει το journal πριν την εγγραφή και να επαληθεύσει μετά.
    String? transactionUuid,
  }) async {
    final type = transactionType.trim();
    if (amountAbs <= 0) {
      throw ArgumentError('amountAbs must be > 0');
    }
    if (accountUuid.trim().isEmpty) {
      throw ArgumentError('accountUuid is required');
    }

    if (type == 'transfer') {
      if ((targetAccountUuid ?? '').trim().isEmpty) {
        throw ArgumentError('targetAccountUuid is required for transfer');
      }
      if (targetAccountUuid == accountUuid) {
        // Προαιρετική προστασία (αν θες να το επιτρέπεις, βγάλ' το)
        throw ArgumentError('source and target account cannot be the same');
      }
      return _createTransfer(
        userId: userId,
        sourceAccountUuid: accountUuid,
        targetAccountUuid: targetAccountUuid!,
        date: date,
        amountAbs: amountAbs,
        notes: notes,
        currency: currency,
        tagIds: tagIds,
      );
    }

    // income/expense
    if ((categoryUuid ?? '').trim().isEmpty) {
      throw ArgumentError('categoryUuid is required for income/expense');
    }

    return _createIncomeExpense(
      userId: userId,
      accountUuid: accountUuid,
      categoryUuid: categoryUuid!,
      subcategoryUuid: subcategoryUuid,
      date: date,
      amountAbs: amountAbs,
      notes: notes,
      currency: currency,
      transactionType: type,
      tagIds: tagIds,
      transactionUuid: transactionUuid,
    );
  }

  /// ------------------------------------------------------------
  /// BALANCE CHECK (AUD-023)
  /// ------------------------------------------------------------
  ///
  /// Φρέσκια ανάγνωση του λογαριασμού πριν από create/edit.
  ///
  /// - income → `ok` χωρίς ανάγνωση.
  /// - expense/transfer → έλεγχος του λογαριασμού προέλευσης.
  /// - edit → «νέο υπόλοιπο ≥ 0» σε κάθε λογαριασμό που χρεώνεται (ίδιος,
  ///   νέος όταν μετακινείται, peer μεταφοράς).
  ///
  /// Ανάγνωση από cache, timeout 5″ ή σφάλμα → [BalanceCheckResult.unavailable]
  /// και η κλήση **επιτρέπεται** (απόφαση 1Α). Καμία εξαίρεση δεν διαρρέει.
  Future<BalanceCheckResult> checkBalanceBeforeWrite({
    required String userId,
    required String transactionType,
    required double amountAbs,
    required String accountUuid,
    String? newAccountId,
    Map<String, dynamic>? editTx,
  }) async {
    final amount = amountAbs.abs();
    if (amount <= 0) return BalanceCheckResult.ok;

    final BalanceCheckResult result;
    if (editTx == null) {
      // Έσοδο (και άγνωστος τύπος) δεν μπορεί να ρίξει το υπόλοιπο.
      if (transactionType != 'expense' && transactionType != 'transfer') {
        return BalanceCheckResult.ok;
      }
      final balance = await _readFreshBalance(userId, accountUuid);
      if (balance == null) {
        result = BalanceCheckResult.unavailable;
      } else if (AccountBalanceRules.blocksNewDebit(
        balance: balance,
        amountAbs: amount,
      )) {
        result = BalanceCheckResult.insufficient;
      } else {
        result = BalanceCheckResult.ok;
      }
    } else {
      result = await _checkEditBalance(
        userId: userId,
        amountAbs: amount,
        newAccountId: newAccountId,
        editTx: editTx,
      );
    }

    if (result == BalanceCheckResult.insufficient) {
      DebugConfig.print('⚠️ Balance check: insufficient');
    } else if (result == BalanceCheckResult.unavailable) {
      DebugConfig.print('⚠️ Balance check: unavailable (offline/cache/error)');
    }
    return result;
  }

  /// ------------------------------------------------------------
  /// DELETE: Soft delete + reverse balances (income/expense/transfer)
  /// ------------------------------------------------------------
  ///
  /// Online-only: η απόφαση λαμβάνεται με φρέσκια ανάγνωση μέσα σε
  /// `runTransaction` (AUD-039). Η offline διαδρομή είναι ξεχωριστή.
  Future<TransactionDeleteOutcome> delete({
    required String userId,
    required Map<String, dynamic> tx,
  }) {
    return deleteTransaction(userId: userId, tx: tx);
  }

  /// ------------------------------------------------------------
  /// EDIT: Ενημέρωση tx + balances σωστά (income/expense/transfer)
  /// ------------------------------------------------------------
  ///
  /// Δένει με το υπάρχον TransactionEditSheet σου:
  /// - newAmountAbs (πάντα θετικό)
  /// - newDate
  /// - για non-transfer: μπορεί να αλλάξει category/subcategory/account
  /// - για transfer: στο sheet τα έχεις disabled (σωστό)
  ///
  /// Online-only: φρέσκια ανάγνωση μέσα σε `runTransaction` (AUD-039).
  Future<TransactionEditOutcome> edit({
    required String userId,
    required Map<String, dynamic> tx,
    required double newAmountAbs,
    required DateTime newDate,
    required String? newCategoryId,
    required String? newSubcategoryId,
    required String? newAccountId,

    // ✅ ΝΕΟ
    String? newNotes,
  }) {
    return saveTransactionEdit(
      userId: userId,
      tx: tx,
      newAmountAbs: newAmountAbs,
      newDate: newDate,
      newCategoryId: newCategoryId,
      newSubcategoryId: newSubcategoryId,
      newAccountId: newAccountId,

      // ✅ ΝΕΟ
      newNotes: newNotes,
    );
  }

  // ============================================================
  // CREATE IMPLEMENTATION
  // ============================================================

  Future<String> _createIncomeExpense({
    required String userId,
    required String accountUuid,
    required String categoryUuid,
    String? subcategoryUuid,
    required String transactionType, // 'income'|'expense'
    required DateTime date,
    required double amountAbs,
    required String currency,
    String? notes,
    List<String>? tagIds,
    String? transactionUuid,
  }) async {
    final requestedUuid = transactionUuid?.trim() ?? '';
    final txUuid = requestedUuid.isEmpty ? _uuid.v4() : requestedUuid;

    final signedAmount = (transactionType == 'expense')
        ? -amountAbs.abs()
        : amountAbs.abs();

    final txRef = _db
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .doc(txUuid);

    final batch = _db.batch();

    batch.set(txRef, {
      'user_id': userId,
      'account_id': accountUuid,
      'category_id': categoryUuid,
      'subcategory_id': subcategoryUuid,
      'date': Timestamp.fromDate(date),
      'amount': signedAmount,
      'currency': currency,
      'exchange_rate': 1.0,
      'notes': notes,
      'attachment_path': null,
      'transaction_type': transactionType, // 'income'|'expense'
      'transfer_group_id': null,
      'is_recurring': false,
      'recurring_schedule_id': null,
      'tags': tagIds ?? <String>[],
      'location_lat': null,
      'location_lng': null,
      'is_split': false,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'last_modified_device_id': '',
      'deleted': false,
    });

    // balances: increment signedAmount
    batch.update(_accountRef(userId, accountUuid), {
      'current_balance': FieldValue.increment(signedAmount),
      'updated_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    return txUuid;
  }

  Future<String> _createTransfer({
    required String userId,
    required String sourceAccountUuid,
    required String targetAccountUuid,
    required DateTime date,
    required double amountAbs,
    required String currency,
    String? notes,
    List<String>? tagIds,
  }) async {
    final transferGroupId = _uuid.v4();

    // AUD-042: μόνο cache ανάγνωση — καμία αναμονή δικτύου πριν χτιστεί το
    // batch. Αν η κατηγορία λείπει, η δημιουργία της μπαίνει στο ίδιο batch
    // με τα σκέλη και τις ενημερώσεις υπολοίπων (5 writes, ατομικά).
    final cachedCategoryId = await _readTransferCategoryFromCache(userId);
    final transferCategoryUuid =
        cachedCategoryId ?? OnboardingDefaults.transferCategoryId;

    final sourceTxUuid = _uuid.v4();
    final targetTxUuid = _uuid.v4();

    final sourceRef = _db
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .doc(sourceTxUuid);

    final targetRef = _db
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .doc(targetTxUuid);

    final batch = _db.batch();

    // AUD-042: η κατηγορία «Μεταφορά» δημιουργείται στο ίδιο batch όταν δεν
    // βρέθηκε στην cache (νέος χρήστης ή cache miss). Έτσι το σύνολο των
    // εγγραφών μπαίνει στην τοπική ουρά με ένα μόνο `commit()`.
    if (cachedCategoryId == null) {
      _addTransferCategoryToBatch(batch, userId, transferCategoryUuid);
    }

    // Source leg (negative)
    batch.set(sourceRef, {
      'user_id': userId,
      'account_id': sourceAccountUuid,
      'category_id': transferCategoryUuid,
      'subcategory_id': null,
      'date': Timestamp.fromDate(date),
      'amount': -amountAbs.abs(),
      'currency': currency,
      'exchange_rate': 1.0,
      'notes': notes,
      'attachment_path': null,
      'transaction_type': 'transfer',
      'transfer_group_id': transferGroupId,
      'is_recurring': false,
      'recurring_schedule_id': null,
      'tags': tagIds ?? <String>[],
      'location_lat': null,
      'location_lng': null,
      'is_split': false,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'last_modified_device_id': '',
      'deleted': false,
      'transfer_peer_uuid': targetTxUuid,
      'transfer_peer_account_id': targetAccountUuid,
    });

    // Target leg (positive)
    batch.set(targetRef, {
      'user_id': userId,
      'account_id': targetAccountUuid,
      'category_id': transferCategoryUuid,
      'subcategory_id': null,
      'date': Timestamp.fromDate(date),
      'amount': amountAbs.abs(),
      'currency': currency,
      'exchange_rate': 1.0,
      'notes': notes,
      'attachment_path': null,
      'transaction_type': 'transfer',
      'transfer_group_id': transferGroupId,
      'is_recurring': false,
      'recurring_schedule_id': null,
      'tags': tagIds ?? <String>[],
      'location_lat': null,
      'location_lng': null,
      'is_split': false,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'last_modified_device_id': '',
      'deleted': false,
      'transfer_peer_uuid': sourceTxUuid,
      'transfer_peer_account_id': sourceAccountUuid,
    });

    // balances in same batch:
    batch.update(_accountRef(userId, sourceAccountUuid), {
      'current_balance': FieldValue.increment(-amountAbs.abs()),
      'updated_at': FieldValue.serverTimestamp(),
    });
    batch.update(_accountRef(userId, targetAccountUuid), {
      'current_balance': FieldValue.increment(amountAbs.abs()),
      'updated_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    return transferGroupId;
  }

  // ============================================================
  // DELETE — ONLINE (AUD-039)
  // ============================================================

  /// Online διαγραφή: φρέσκια ανάγνωση self + peer μέσα σε transaction.
  ///
  /// Επιστρέφει typed έκβαση· η offline διαδρομή είναι η
  /// [deleteTransactionOffline] και επιλέγεται **πριν** την κλήση.
  Future<TransactionDeleteOutcome> deleteTransaction({
    required String userId,
    required Map<String, dynamic> tx,
  }) async {
    final txUuid = (tx['uuid'] as String?)?.trim() ?? '';
    if (txUuid.isEmpty) return TransactionDeleteOutcome.notFound;

    final hint = await _readLegacyPeerHint(
      userId: userId,
      selfId: txUuid,
      tx: tx,
    );

    final txCol = _db
        .collection('users')
        .doc(userId)
        .collection('transactions');
    final txRef = txCol.doc(txUuid);

    return _db.runTransaction<TransactionDeleteOutcome>((transaction) async {
      final selfSnap = await transaction.get(txRef);
      final self = selfSnap.data();
      if (!selfSnap.exists || self == null) {
        return TransactionDeleteOutcome.notFound;
      }

      final isDeleted = self['deleted'] == true;
      final isScheduled = self['is_scheduled'] == true;
      final isExecuted = self['is_executed'] == true;
      final isTransfer = self['transaction_type'] == 'transfer';
      final selfAmount = (self['amount'] as num?)?.toDouble() ?? 0.0;
      final selfAccountId = (self['account_id'] as String?)?.trim() ?? '';

      // Πρώιμα τερματικές αποφάσεις: καμία ανάγνωση peer, καμία εγγραφή.
      final early = _mapDeleteDecision(
        TransactionWritePolicy.deleteDecision(
          exists: true,
          isDeleted: isDeleted,
          isScheduled: isScheduled,
          isExecuted: isExecuted,
          hasPeerPointer: false,
          peerState: isTransfer
              ? TransactionPeerState.none
              : TransactionPeerState.notApplicable,
        ),
      );
      if (early != null) return early;

      if (!isTransfer) {
        transaction.update(txRef, _softDeleteFields());
        _applyBalanceDeltas(transaction, userId, <String, double>{
          if (selfAccountId.isNotEmpty && selfAmount != 0)
            selfAccountId: -selfAmount,
        });
        return TransactionDeleteOutcome.deleted;
      }

      final freshPointer =
          (self['transfer_peer_uuid'] as String?)?.trim() ?? '';
      final freshGroup = (self['transfer_group_id'] as String?)?.trim() ?? '';

      final resolved = await _resolvePeerState(
        transaction: transaction,
        txCol: txCol,
        self: self,
        selfId: txUuid,
        freshPointer: freshPointer,
        freshGroup: freshGroup,
        hint: hint,
      );

      final decision = TransactionWritePolicy.deleteDecision(
        exists: true,
        isDeleted: isDeleted,
        isScheduled: isScheduled,
        isExecuted: isExecuted,
        hasPeerPointer: freshPointer.isNotEmpty,
        peerState: resolved.state,
      );

      switch (decision) {
        case TransactionDeleteDecision.deletePair:
          final peer = resolved.peer!;
          final peerAmount = (peer['amount'] as num?)?.toDouble() ?? 0.0;
          final peerAccountId = (peer['account_id'] as String?)?.trim() ?? '';

          transaction.update(txRef, _softDeleteFields());
          transaction.update(resolved.peerRef!, _softDeleteFields());
          _applyBalanceDeltas(transaction, userId, <String, double>{
            selfAccountId: -selfAmount,
            peerAccountId: -peerAmount,
          });
          break;
        case TransactionDeleteDecision.deleteSelfAndTombstonePeer:
          transaction.update(txRef, _softDeleteFields());
          final peerRef = resolved.peerRef;
          if (peerRef != null) {
            transaction.set(peerRef, <String, dynamic>{
              'deleted': true,
              'updated_at': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
          _applyBalanceDeltas(transaction, userId, <String, double>{
            if (selfAccountId.isNotEmpty && selfAmount != 0)
              selfAccountId: -selfAmount,
          });
          break;
        case TransactionDeleteDecision.deleteSelfOnly:
          transaction.update(txRef, _softDeleteFields());
          _applyBalanceDeltas(transaction, userId, <String, double>{
            if (selfAccountId.isNotEmpty && selfAmount != 0)
              selfAccountId: -selfAmount,
          });
          break;
        case TransactionDeleteDecision.alreadyDeleted:
        case TransactionDeleteDecision.notFound:
        case TransactionDeleteDecision.scheduledPending:
        case TransactionDeleteDecision.inconsistentPair:
          return _mapDeleteDecision(decision)!;
      }

      return TransactionDeleteOutcome.deleted;
    });
  }

  TransactionDeleteOutcome? _mapDeleteDecision(
    TransactionDeleteDecision decision,
  ) {
    switch (decision) {
      case TransactionDeleteDecision.deleteSelfOnly:
      case TransactionDeleteDecision.deletePair:
      case TransactionDeleteDecision.deleteSelfAndTombstonePeer:
        return null; // εκτελέσιμη απόφαση
      case TransactionDeleteDecision.alreadyDeleted:
        return TransactionDeleteOutcome.alreadyDeleted;
      case TransactionDeleteDecision.notFound:
        return TransactionDeleteOutcome.notFound;
      case TransactionDeleteDecision.scheduledPending:
        return TransactionDeleteOutcome.scheduledPending;
      case TransactionDeleteDecision.inconsistentPair:
        return TransactionDeleteOutcome.inconsistentPair;
    }
  }

  // ============================================================
  // OFFLINE DELETE (σημερινό batch, χωρίς φρέσκα reads)
  // ============================================================

  Future<void> deleteTransactionOffline({
    required String userId,
    required Map<String, dynamic> tx,
  }) async {
    final txUuid = tx['uuid'] as String;
    final isTransfer = tx['transaction_type'] == 'transfer';

    final txRef = _db
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .doc(txUuid);

    if (isTransfer) {
      final transferGroupId = tx['transfer_group_id'];
      final peerUuid = tx['transfer_peer_uuid'] as String?;
      final peerAccountId = tx['transfer_peer_account_id'] as String?;
      final thisAccountId = tx['account_id'] as String?;
      final thisAmount = (tx['amount'] as num?)?.toDouble() ?? 0.0;

      // ✅ Offline-safe path: αν έχουμε peer info, δεν χρειάζεται query
      if ((peerUuid ?? '').isNotEmpty &&
          (peerAccountId ?? '').isNotEmpty &&
          (thisAccountId ?? '').isNotEmpty) {
        final batch = _db.batch();

        // ✅ soft delete ΚΑΙ τα 2 docs χωρίς να χρειάζονται στην cache
        batch.set(txRef, {
          'deleted': true,
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        final peerRef = _db
            .collection('users')
            .doc(userId)
            .collection('transactions')
            .doc(peerUuid);

        batch.set(peerRef, {
          'deleted': true,
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // ✅ reverse balances με βάση το amount του τρέχοντος leg
        // delta για αυτόν τον λογαριασμό = -thisAmount
        batch.update(_accountRef(userId, thisAccountId!), {
          'current_balance': FieldValue.increment(-thisAmount),
          'updated_at': FieldValue.serverTimestamp(),
        });

        final peerAmount = -thisAmount;
        batch.update(_accountRef(userId, peerAccountId!), {
          'current_balance': FieldValue.increment(-peerAmount),
          'updated_at': FieldValue.serverTimestamp(),
        });

        await batch.commit();
        return;
      }

      if (transferGroupId == null) {
        // fallback: διαγράφει μόνο αυτό + ενημερώνει balance
        final accountId = tx['account_id'] as String?;
        final amount = (tx['amount'] as num?)?.toDouble() ?? 0.0;

        final batch = _db.batch();
        batch.update(txRef, {
          'deleted': true,
          'updated_at': FieldValue.serverTimestamp(),
        });

        if (accountId != null && accountId.isNotEmpty) {
          batch.update(_accountRef(userId, accountId), {
            'current_balance': FieldValue.increment(-amount),
            'updated_at': FieldValue.serverTimestamp(),
          });
        }

        await batch.commit();
        return;
      }

      // Αν έχουμε peer uuid, κάνουμε delete ΚΑΙ το άλλο leg στοχευμένα
      if ((peerUuid ?? '').trim().isNotEmpty) {
        final peerRef = _db
            .collection('users')
            .doc(userId)
            .collection('transactions')
            .doc(peerUuid);

        final peerSnap = await _getDocWithCacheFallback(peerRef);
        final peerData = peerSnap.data();

        // Αν για κάποιο λόγο δεν υπάρχει, πέφτουμε στο query fallback
        if (peerData != null) {
          final peerAmount = (peerData['amount'] as num?)?.toDouble() ?? 0.0;
          final peerAccountIdFromDoc =
              (peerData['account_id'] as String?) ?? peerAccountId;

          final batch = _db.batch();

          // Soft delete: και τα 2 legs
          batch.update(txRef, {
            'deleted': true,
            'updated_at': FieldValue.serverTimestamp(),
          });
          batch.update(peerRef, {
            'deleted': true,
            'updated_at': FieldValue.serverTimestamp(),
          });

          // Reverse balances:
          // delta = -amount (αντιστρέφει την κίνηση)
          if ((thisAccountId ?? '').trim().isNotEmpty) {
            batch.update(_accountRef(userId, thisAccountId!), {
              'current_balance': FieldValue.increment(-thisAmount),
              'updated_at': FieldValue.serverTimestamp(),
            });
          }

          if ((peerAccountIdFromDoc ?? '').trim().isNotEmpty) {
            batch.update(_accountRef(userId, peerAccountIdFromDoc!), {
              'current_balance': FieldValue.increment(-peerAmount),
              'updated_at': FieldValue.serverTimestamp(),
            });
          }

          await batch.commit();
          return;
        }
      }

      // ✅ 2) Fallback: query by transfer_group_id (και ΜΟΝΟ μη-deleted)
      final snap = await _getQueryWithCacheFallback(
        _db
            .collection('users')
            .doc(userId)
            .collection('transactions')
            .where('transfer_group_id', isEqualTo: transferGroupId)
            .where('deleted', isEqualTo: false),
      );

      final Map<String, double> deltas = {};
      final batch = _db.batch();

      for (final doc in snap.docs) {
        final data = doc.data();

        // Guard (αν έρθει κάτι περίεργο)
        if (data['deleted'] == true) continue;

        final accountId = data['account_id'] as String?;
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;

        batch.update(doc.reference, {
          'deleted': true,
          'updated_at': FieldValue.serverTimestamp(),
        });

        if (accountId != null && accountId.isNotEmpty) {
          deltas[accountId] = (deltas[accountId] ?? 0.0) + (-amount);
        }
      }

      deltas.forEach((accountId, delta) {
        batch.update(_accountRef(userId, accountId), {
          'current_balance': FieldValue.increment(delta),
          'updated_at': FieldValue.serverTimestamp(),
        });
      });

      await batch.commit();
      return;
    }

    // Non-transfer
    final accountId = tx['account_id'] as String?;
    final amount = (tx['amount'] as num?)?.toDouble() ?? 0.0;

    final batch = _db.batch();

    batch.update(txRef, {
      'deleted': true,
      'updated_at': FieldValue.serverTimestamp(),
    });

    if (accountId != null && accountId.isNotEmpty) {
      batch.update(_accountRef(userId, accountId), {
        'current_balance': FieldValue.increment(-amount),
        'updated_at': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  // ============================================================
  // EDIT — ONLINE (AUD-039)
  // ============================================================

  /// Online επεξεργασία: φρέσκια ανάγνωση self + peer μέσα σε transaction.
  ///
  /// Επιστρέφει typed έκβαση· η offline διαδρομή είναι η
  /// [saveTransactionEditOffline] και επιλέγεται **πριν** την κλήση.
  Future<TransactionEditOutcome> saveTransactionEdit({
    required String userId,
    required Map<String, dynamic> tx,
    required double newAmountAbs, // πάντα θετικό
    required DateTime newDate,
    required String? newCategoryId,
    required String? newSubcategoryId,
    required String? newAccountId,

    // ✅ ΝΕΟ
    String? newNotes,
  }) async {
    final txUuid = (tx['uuid'] as String?)?.trim() ?? '';
    if (txUuid.isEmpty) return TransactionEditOutcome.notFound;

    final hint = await _readLegacyPeerHint(
      userId: userId,
      selfId: txUuid,
      tx: tx,
    );

    final txCol = _db
        .collection('users')
        .doc(userId)
        .collection('transactions');
    final txRef = txCol.doc(txUuid);

    return _db.runTransaction<TransactionEditOutcome>((transaction) async {
      final selfSnap = await transaction.get(txRef);
      final self = selfSnap.data();
      if (!selfSnap.exists || self == null) {
        return TransactionEditOutcome.notFound;
      }

      final isDeleted = self['deleted'] == true;
      final isScheduled = self['is_scheduled'] == true;
      final isExecuted = self['is_executed'] == true;
      final isTransfer = self['transaction_type'] == 'transfer';
      final oldAmount = (self['amount'] as num?)?.toDouble() ?? 0.0;
      final oldAccountId = (self['account_id'] as String?)?.trim() ?? '';
      final absAmount = newAmountAbs.abs();

      // Πρώιμα τερματικές αποφάσεις: καμία ανάγνωση peer, καμία εγγραφή.
      final early = _mapEditDecision(
        TransactionWritePolicy.editDecision(
          exists: true,
          isDeleted: isDeleted,
          isScheduled: isScheduled,
          isExecuted: isExecuted,
          peerState: isTransfer
              ? TransactionPeerState.none
              : TransactionPeerState.notApplicable,
        ),
      );
      if (early != null) return early;

      if (!isTransfer) {
        final signedAmount = oldAmount >= 0 ? absAmount : -absAmount;
        final targetAccountId = (newAccountId ?? '').trim();

        final updateData = <String, dynamic>{
          'amount': signedAmount,
          'date': Timestamp.fromDate(newDate),
          'category_id': newCategoryId,
          'subcategory_id': newSubcategoryId,
          'account_id': newAccountId,
          'updated_at': FieldValue.serverTimestamp(),
        };
        if (newNotes != null) {
          updateData['notes'] = newNotes.trim();
        }
        transaction.update(txRef, updateData);

        final isMove =
            oldAccountId.isNotEmpty &&
            targetAccountId.isNotEmpty &&
            oldAccountId != targetAccountId;

        if (isMove) {
          _applyBalanceDeltas(transaction, userId, <String, double>{
            oldAccountId: -oldAmount,
            targetAccountId: signedAmount,
          });
        } else if (oldAccountId.isNotEmpty) {
          final delta = signedAmount - oldAmount;
          if (delta != 0) {
            _applyBalanceDeltas(transaction, userId, <String, double>{
              oldAccountId: delta,
            });
          }
        }
        return TransactionEditOutcome.saved;
      }

      final freshPointer =
          (self['transfer_peer_uuid'] as String?)?.trim() ?? '';
      final freshGroup = (self['transfer_group_id'] as String?)?.trim() ?? '';

      final resolved = await _resolvePeerState(
        transaction: transaction,
        txCol: txCol,
        self: self,
        selfId: txUuid,
        freshPointer: freshPointer,
        freshGroup: freshGroup,
        hint: hint,
      );

      final decision = TransactionWritePolicy.editDecision(
        exists: true,
        isDeleted: isDeleted,
        isScheduled: isScheduled,
        isExecuted: isExecuted,
        peerState: resolved.state,
      );

      switch (decision) {
        case TransactionEditDecision.editPair:
          final peer = resolved.peer!;
          final peerAmount = (peer['amount'] as num?)?.toDouble() ?? 0.0;
          final peerAccountId = (peer['account_id'] as String?)?.trim() ?? '';

          final newThisAmount = oldAmount >= 0 ? absAmount : -absAmount;
          final newPeerAmount = peerAmount >= 0 ? absAmount : -absAmount;

          final thisUpdate = <String, dynamic>{
            'amount': newThisAmount,
            'date': Timestamp.fromDate(newDate),
            'updated_at': FieldValue.serverTimestamp(),
          };
          final peerUpdate = <String, dynamic>{
            'amount': newPeerAmount,
            'date': Timestamp.fromDate(newDate),
            'updated_at': FieldValue.serverTimestamp(),
          };
          if (newNotes != null) {
            final trimmed = newNotes.trim();
            thisUpdate['notes'] = trimmed;
            peerUpdate['notes'] = trimmed;
          }

          transaction.update(txRef, thisUpdate);
          transaction.update(resolved.peerRef!, peerUpdate);

          _applyBalanceDeltas(transaction, userId, <String, double>{
            oldAccountId: newThisAmount - oldAmount,
            peerAccountId: newPeerAmount - peerAmount,
          });
          return TransactionEditOutcome.saved;
        case TransactionEditDecision.editSelfOnly:
          final signedAmount = oldAmount >= 0 ? absAmount : -absAmount;
          final updateData = <String, dynamic>{
            'amount': signedAmount,
            'date': Timestamp.fromDate(newDate),
            'updated_at': FieldValue.serverTimestamp(),
          };
          if (newNotes != null) {
            updateData['notes'] = newNotes.trim();
          }
          transaction.update(txRef, updateData);

          if (oldAccountId.isNotEmpty) {
            final delta = signedAmount - oldAmount;
            if (delta != 0) {
              _applyBalanceDeltas(transaction, userId, <String, double>{
                oldAccountId: delta,
              });
            }
          }
          return TransactionEditOutcome.saved;
        case TransactionEditDecision.alreadyDeleted:
        case TransactionEditDecision.notFound:
        case TransactionEditDecision.scheduledPending:
        case TransactionEditDecision.inconsistentPair:
          return _mapEditDecision(decision)!;
      }
    });
  }

  TransactionEditOutcome? _mapEditDecision(TransactionEditDecision decision) {
    switch (decision) {
      case TransactionEditDecision.editSelfOnly:
      case TransactionEditDecision.editPair:
        return null; // εκτελέσιμη απόφαση
      case TransactionEditDecision.alreadyDeleted:
        return TransactionEditOutcome.alreadyDeleted;
      case TransactionEditDecision.notFound:
        return TransactionEditOutcome.notFound;
      case TransactionEditDecision.scheduledPending:
        return TransactionEditOutcome.scheduledPending;
      case TransactionEditDecision.inconsistentPair:
        return TransactionEditOutcome.inconsistentPair;
    }
  }

  // ============================================================
  // OFFLINE EDIT (σημερινό batch, χωρίς φρέσκα reads)
  // ============================================================

  Future<void> saveTransactionEditOffline({
    required String userId,
    required Map<String, dynamic> tx,
    required double newAmountAbs, // πάντα θετικό
    required DateTime newDate,
    required String? newCategoryId,
    required String? newSubcategoryId,
    required String? newAccountId,

    // ✅ ΝΕΟ
    String? newNotes,
  }) async {
    final txUuid = tx['uuid'] as String;
    final isTransfer = tx['transaction_type'] == 'transfer';

    final txRef = _db
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .doc(txUuid);

    // ------------------------------------------------------------
    // TRANSFER: update BOTH legs + balances with deltas
    // ------------------------------------------------------------
    if (isTransfer) {
      // ✅ OFFLINE-SAFE TRANSFER EDIT (χωρίς query) αν έχουμε peer info
      // ✅ TRANSFER EDIT: αν έχουμε peer_uuid, κάνουμε στοχευμένο update και στα 2 legs
      final peerUuid = (tx['transfer_peer_uuid'] as String?)?.trim();
      final thisAccountId = (tx['account_id'] as String?)?.trim();

      if ((peerUuid ?? '').isNotEmpty && (thisAccountId ?? '').isNotEmpty) {
        final oldThisAmount = (tx['amount'] as num?)?.toDouble() ?? 0.0;

        final peerRef = _db
            .collection('users')
            .doc(userId)
            .collection('transactions')
            .doc(peerUuid!);

        // AUD-041: οι σύγχρονες μεταφορές έχουν transfer_peer_account_id και
        // τα legs είναι αντίθετα (ίδιο abs). Δεν χρειάζεται peer read, άρα
        // δουλεύει σωστά offline χωρίς cache.
        final peerAccountIdFromTx = (tx['transfer_peer_account_id'] as String?)
            ?.trim();
        final hasPeerInfo = (peerAccountIdFromTx ?? '').isNotEmpty;

        // Legacy μεταφορές (χωρίς peer account στο tx): διαβάζουμε το peer doc.
        Map<String, dynamic>? peerData;
        if (!hasPeerInfo) {
          final peerSnap = await _getDocWithCacheFallback(peerRef);
          peerData = peerSnap.data();
        }

        if (hasPeerInfo || peerData != null) {
          final peerAccountIdFromDoc = hasPeerInfo
              ? peerAccountIdFromTx
              : (peerData!['account_id'] as String?)?.trim();
          final oldPeerAmount = hasPeerInfo
              ? -oldThisAmount
              : ((peerData!['amount'] as num?)?.toDouble() ?? 0.0);

          if ((peerAccountIdFromDoc ?? '').isNotEmpty) {
            // κρατάμε πρόσημο σε κάθε leg όπως ήταν
            final newThisAmount = oldThisAmount >= 0
                ? newAmountAbs.abs()
                : -newAmountAbs.abs();

            final newPeerAmount = oldPeerAmount >= 0
                ? newAmountAbs.abs()
                : -newAmountAbs.abs();

            final deltaThis = newThisAmount - oldThisAmount;
            final deltaPeer = newPeerAmount - oldPeerAmount;

            final batch = _db.batch();

            final thisUpdate = <String, dynamic>{
              'amount': newThisAmount,
              'date': Timestamp.fromDate(newDate),
              'updated_at': FieldValue.serverTimestamp(),
            };
            final peerUpdate = <String, dynamic>{
              'amount': newPeerAmount,
              'date': Timestamp.fromDate(newDate),
              'updated_at': FieldValue.serverTimestamp(),
            };

            // ✅ ΝΕΟ: notes και στα 2 legs (μόνο αν δόθηκαν)
            if (newNotes != null) {
              final trimmed = newNotes.trim();
              thisUpdate['notes'] = trimmed;
              peerUpdate['notes'] = trimmed;
            }

            batch.set(txRef, thisUpdate, SetOptions(merge: true));
            batch.set(peerRef, peerUpdate, SetOptions(merge: true));

            final thisAcc = thisAccountId!;
            final peerAcc = peerAccountIdFromDoc!;

            if (deltaThis != 0) {
              batch.update(_accountRef(userId, thisAcc), {
                'current_balance': FieldValue.increment(deltaThis),
                'updated_at': FieldValue.serverTimestamp(),
              });
            }

            if (deltaPeer != 0) {
              batch.update(_accountRef(userId, peerAcc), {
                'current_balance': FieldValue.increment(deltaPeer),
                'updated_at': FieldValue.serverTimestamp(),
              });
            }

            await batch.commit();
            return;
          }
        }

        // Αν δεν βρούμε peer doc, συνεχίζουμε στο transfer_group_id fallback από κάτω.
      }

      final transferGroupId = tx['transfer_group_id'];

      // “ορφανό transfer” fallback: treat as single doc but still fix balances delta
      if (transferGroupId == null) {
        final oldAmount = (tx['amount'] as num?)?.toDouble() ?? 0.0;
        final oldAccountId = tx['account_id'] as String?;
        final signedAmount = oldAmount >= 0 ? newAmountAbs : -newAmountAbs;

        final batch = _db.batch();

        batch.update(txRef, {
          'amount': signedAmount,
          'date': Timestamp.fromDate(newDate),
          'updated_at': FieldValue.serverTimestamp(),
        });

        // Balance delta = new - old
        if (oldAccountId != null && oldAccountId.isNotEmpty) {
          final delta = signedAmount - oldAmount;
          if (delta != 0) {
            batch.update(_accountRef(userId, oldAccountId), {
              'current_balance': FieldValue.increment(delta),
              'updated_at': FieldValue.serverTimestamp(),
            });
          }
        }

        await batch.commit();
        return;
      }

      // Φέρνουμε και τα 2 legs με cache fallback
      final snap = await _getQueryWithCacheFallback(
        _db
            .collection('users')
            .doc(userId)
            .collection('transactions')
            .where('transfer_group_id', isEqualTo: transferGroupId)
            .where('deleted', isEqualTo: false),
      );

      // ✅ ΑΣΦΑΛΕΙΑ: transfer πρέπει να έχει ΠΑΝΤΑ 2 legs
      if (snap.docs.length != 2) {
        throw StateError(
          'Transfer delete mismatch: expected 2 legs, got ${snap.docs.length} '
          '(transfer_group_id: $transferGroupId)',
        );
      }

      final editedOldAmount = (tx['amount'] as num?)?.toDouble() ?? 0.0;
      final editedIsPositive = editedOldAmount >= 0;
      final absAmount = newAmountAbs.abs();
      final batch = _db.batch();

      // Deltas ανά account (1 update ανά account)
      final Map<String, double> deltasByAccount = {};

      if (snap.docs.length != 2) {
        throw StateError(
          'Transfer legs mismatch: expected 2, got ${snap.docs.length} '
          '(transfer_group_id: $transferGroupId)',
        );
      }

      for (final doc in snap.docs) {
        final data = doc.data();
        final oldLegAmount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final accountId = data['account_id'] as String?;

        // Preserve sign: one positive, one negative
        final isEditedDoc = doc.id == txUuid;
        final shouldBePositive = isEditedDoc
            ? editedIsPositive
            : !editedIsPositive;
        final newLegAmount = shouldBePositive ? absAmount : -absAmount;

        final legUpdate = <String, dynamic>{
          'amount': newLegAmount,
          'date': Timestamp.fromDate(newDate),
          'updated_at': FieldValue.serverTimestamp(),
        };

        // ✅ ΝΕΟ: notes (μόνο αν δόθηκαν)
        if (newNotes != null) {
          legUpdate['notes'] = newNotes.trim();
        }

        batch.update(doc.reference, legUpdate);

        // Balance delta for that account = new - old
        if (accountId != null && accountId.isNotEmpty) {
          final delta = newLegAmount - oldLegAmount;
          if (delta != 0) {
            deltasByAccount[accountId] =
                (deltasByAccount[accountId] ?? 0.0) + delta;
          }
        }
      }

      // Apply balance deltas
      deltasByAccount.forEach((accountId, delta) {
        batch.update(_accountRef(userId, accountId), {
          'current_balance': FieldValue.increment(delta),
          'updated_at': FieldValue.serverTimestamp(),
        });
      });

      await batch.commit();
      return;
    }

    // ------------------------------------------------------------
    // NON-TRANSFER: update tx + balances correctly
    // ------------------------------------------------------------
    final oldAmount = (tx['amount'] as num?)?.toDouble() ?? 0.0;
    final oldAccountId = tx['account_id'] as String?;
    final signedAmount = oldAmount >= 0 ? newAmountAbs : -newAmountAbs;

    final batch = _db.batch();

    final updateData = <String, dynamic>{
      'amount': signedAmount,
      'date': Timestamp.fromDate(newDate),
      'category_id': newCategoryId,
      'subcategory_id': newSubcategoryId,
      'account_id': newAccountId,
      'updated_at': FieldValue.serverTimestamp(),
    };

    // ✅ ΝΕΟ: notes (μόνο αν δόθηκαν)
    if (newNotes != null) {
      updateData['notes'] = newNotes.trim();
    }

    batch.update(txRef, updateData);

    final newAccId = (newAccountId ?? '').trim();
    final oldAccId = (oldAccountId ?? '').trim();

    if (oldAccId.isNotEmpty && newAccId.isNotEmpty && oldAccId != newAccId) {
      // moved to another account:
      batch.update(_accountRef(userId, oldAccId), {
        'current_balance': FieldValue.increment(-oldAmount),
        'updated_at': FieldValue.serverTimestamp(),
      });
      batch.update(_accountRef(userId, newAccId), {
        'current_balance': FieldValue.increment(signedAmount),
        'updated_at': FieldValue.serverTimestamp(),
      });
    } else if (oldAccId.isNotEmpty) {
      // same account -> apply delta only
      final delta = signedAmount - oldAmount;
      if (delta != 0) {
        batch.update(_accountRef(userId, oldAccId), {
          'current_balance': FieldValue.increment(delta),
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
    }

    await batch.commit();
  }

  // ============================================================
  // E26 — ΑΡΧΕΙΟΘΕΤΗΣΗ ΛΟΓΑΡΙΑΣΜΟΥ (1 write, 0 reads)
  // ============================================================

  /// Αρχειοθετεί τον λογαριασμό: `is_active=false` + `archived_at`.
  ///
  /// **Καμία κίνηση δεν αγγίζεται** → ιστορικό και υπόλοιπο μένουν.
  /// Το `archived_at` γράφεται με **client** timestamp, ώστε το τοπικό
  /// snapshot να το βλέπει αμέσως (με `serverTimestamp` θα ήταν `null`
  /// μέχρι το ack και ο λογαριασμός θα έβγαινε στιγμιαία από το σύνολο).
  Future<void> archiveAccount({
    required String userId,
    required String accountUuid,
  }) async {
    await _accountRef(userId, accountUuid).update({
      'is_active': false,
      'archived_at': Timestamp.fromDate(DateTime.now()),
      'updated_at': FieldValue.serverTimestamp(),
    });
    DebugConfig.print('🗄️ Account archived: $accountUuid');
  }

  /// Επαναφέρει αρχειοθετημένο λογαριασμό. Δεν αγγίζει κινήσεις.
  Future<void> restoreArchivedAccount({
    required String userId,
    required String accountUuid,
  }) async {
    await _accountRef(userId, accountUuid).update({
      'is_active': true,
      'archived_at': FieldValue.delete(),
      'updated_at': FieldValue.serverTimestamp(),
    });
    DebugConfig.print('♻️ Account unarchived: $accountUuid');
  }

  // ============================================================
  // E11 — ΔΙΑΓΡΑΦΗ ΛΟΓΑΡΙΑΣΜΟΥ: ΑΚΥΡΩΣΗ ΜΕΤΑΦΟΡΩΝ
  // ============================================================

  /// Διαβάζει τις ενεργές κινήσεις του λογαριασμού και χτίζει το πλάνο
  /// ακύρωσης των μεταφορών του. **Καμία εγγραφή.**
  ///
  /// - Νέα ζεύγη (`transfer_peer_uuid`): 0 επιπλέον reads.
  /// - Scheduled/legacy: 1 query ανά `transfer_group_id` (best effort).
  Future<AccountDeletePlan> previewAccountDelete({
    required String userId,
    required String accountUuid,
  }) async {
    final txCol = _db
        .collection('users')
        .doc(userId)
        .collection('transactions');

    final snapshot = await txCol
        .where('account_id', isEqualTo: accountUuid)
        .where('deleted', isEqualTo: false)
        .get();

    final activeLegs = snapshot.docs
        .map((doc) => <String, dynamic>{'uuid': doc.id, ...doc.data()})
        .toList();

    // AUD-039: σύγχρονα ζεύγη → φρέσκια ανάγνωση κάθε peer doc.
    // Αποτυχία ανάγνωσης ματαιώνει το preview (δεν υποθέτουμε «missing»).
    final peerIdsToRead = <String>{};
    for (final leg in activeLegs) {
      if (leg['transaction_type'] != 'transfer') continue;
      final peerId = (leg['transfer_peer_uuid'] as String?)?.trim() ?? '';
      if (peerId.isNotEmpty) peerIdsToRead.add(peerId);
    }

    final peerLegsById = <String, Map<String, dynamic>?>{};
    for (final peerId in peerIdsToRead) {
      final peerSnap = await txCol.doc(peerId).get();
      final peerData = peerSnap.data();
      peerLegsById[peerId] = peerSnap.exists && peerData != null
          ? <String, dynamic>{'uuid': peerSnap.id, ...peerData}
          : null;
    }

    // Σκέλη χωρίς peer pointer (scheduled/legacy) → 1 query ανά ομάδα.
    final groupsToRead = <String>{};
    for (final leg in activeLegs) {
      if (leg['transaction_type'] != 'transfer') continue;
      final hasPeer = ((leg['transfer_peer_uuid'] as String?) ?? '')
          .trim()
          .isNotEmpty;
      if (hasPeer) continue;
      final groupId = (leg['transfer_group_id'] as String?)?.trim() ?? '';
      if (groupId.isNotEmpty) groupsToRead.add(groupId);
    }

    final peerLegsByGroup = <String, List<Map<String, dynamic>>>{};
    for (final groupId in groupsToRead) {
      try {
        final legsSnap = await _getQueryWithCacheFallback(
          txCol.where('transfer_group_id', isEqualTo: groupId),
        );
        peerLegsByGroup[groupId] = legsSnap.docs
            .map((doc) => <String, dynamic>{'uuid': doc.id, ...doc.data()})
            .toList();
      } catch (e) {
        // Best effort (π.χ. offline χωρίς cache): κρύβεται μόνο το σκέλος.
        DebugConfig.print('⚠️ previewAccountDelete group=$groupId: $e');
      }
    }

    // L26: το gate χρειάζεται **όλα** τα μη διαγραμμένα budgets του
    // λογαριασμού (ο provider βλέπει μόνο `deleted=false & is_active=true`).
    // Ξεχωριστό try/catch: αποτυχία ανάγνωσης **δεν** ρίχνει το preflight —
    // η αρχειοθέτηση μένει offline-safe· η διαγραφή φράσσει στο UI.
    var budgetUsage = AccountBudgetUsage.none;
    var budgetsUnknown = false;
    try {
      final budgetsSnap = await _db
          .collection('users')
          .doc(userId)
          .collection('budgets')
          .where('account_id', isEqualTo: accountUuid)
          .get();
      budgetUsage = AccountBudgetUsage.count(
        budgetsSnap.docs.map((doc) => doc.data()),
        accountUuid,
      );
    } catch (e) {
      budgetsUnknown = true;
      DebugConfig.print('⚠️ previewAccountDelete budgets: $e');
    }

    DebugConfig.print(
      '🗂️ Budget gate $accountUuid: total=${budgetUsage.total}, '
      'inactive=${budgetUsage.inactive}, unknown=$budgetsUnknown',
    );

    return AccountDeleteGuard.buildPlan(
      accountUuid: accountUuid,
      activeLegs: activeLegs,
      peerLegsByGroup: peerLegsByGroup,
      peerLegsById: peerLegsById,
      budgetsCount: budgetUsage.total,
      inactiveBudgetsCount: budgetUsage.inactive,
      budgetsUnknown: budgetsUnknown,
    );
  }

  /// Εφαρμόζει το πλάνο:
  /// - ≤499 writes: **ένα** ατομικό batch (legs + deltas + λογαριασμός).
  /// - >499: chunks (λοιπά legs → ζεύγη **ποτέ split** → λογαριασμός τελευταίος).
  Future<void> applyAccountDeletePlan({
    required String userId,
    required AccountDeletePlan plan,
  }) async {
    final updatedAt = FieldValue.serverTimestamp();
    final txCol = _db
        .collection('users')
        .doc(userId)
        .collection('transactions');

    DocumentReference<Map<String, dynamic>> legRef(String uuid) =>
        txCol.doc(uuid);

    Map<String, dynamic> annulFields() => <String, dynamic>{
      'deleted': true,
      'annulled_by_account_deleted': plan.accountUuid,
      'updated_at': updatedAt,
    };

    final ownDelta = plan.deltasByAccount[plan.accountUuid] ?? 0.0;

    if (plan.fitsSingleBatch) {
      final batch = _db.batch();

      for (final uuid in plan.plainLegUuids) {
        batch.update(legRef(uuid), {'deleted': true, 'updated_at': updatedAt});
      }

      for (final pair in plan.annulledPairs) {
        batch.set(legRef(pair.legUuid), annulFields(), SetOptions(merge: true));
        batch.set(
          legRef(pair.peerUuid),
          annulFields(),
          SetOptions(merge: true),
        );
      }

      plan.deltasByAccount.forEach((accountId, delta) {
        if (accountId == plan.accountUuid) return;
        batch.update(_accountRef(userId, accountId), {
          'current_balance': FieldValue.increment(delta),
          'updated_at': updatedAt,
        });
      });

      final accountUpdate = <String, dynamic>{
        'deleted': true,
        'updated_at': updatedAt,
      };
      if (ownDelta.abs() >= AccountDeleteGuard.epsilon) {
        accountUpdate['current_balance'] = FieldValue.increment(ownDelta);
      }
      batch.update(_accountRef(userId, plan.accountUuid), accountUpdate);

      await batch.commit();
      return;
    }

    // 1) Λοιπά legs (ανεξάρτητα writes).
    for (final chunk in plan.buildPlainChunks()) {
      final batch = _db.batch();
      for (final uuid in chunk) {
        batch.update(legRef(uuid), {'deleted': true, 'updated_at': updatedAt});
      }
      await batch.commit();
    }

    // 2) Ζεύγη: κάθε chunk κουβαλά **μόνο** τα δικά του deltas (σωστό retry).
    for (final chunk in plan.buildPairChunks()) {
      await _commitTransferAnnulmentChunk(
        userId: userId,
        plan: plan,
        chunk: chunk,
        annulFields: annulFields,
        updatedAt: updatedAt,
      );
    }

    // 3) Ο λογαριασμός τελευταίος (τα deltas έχουν ήδη εφαρμοστεί).
    await _accountRef(
      userId,
      plan.accountUuid,
    ).update({'deleted': true, 'updated_at': updatedAt});
  }

  Future<void> _commitTransferAnnulmentChunk({
    required String userId,
    required AccountDeletePlan plan,
    required AccountDeletePairChunk chunk,
    required Map<String, dynamic> Function() annulFields,
    required FieldValue updatedAt,
  }) async {
    final txCol = _db
        .collection('users')
        .doc(userId)
        .collection('transactions');

    Future<void> commit({required bool withDeltas}) async {
      final batch = _db.batch();

      for (final pair in chunk.pairs) {
        batch.set(
          txCol.doc(pair.legUuid),
          annulFields(),
          SetOptions(merge: true),
        );
        batch.set(
          txCol.doc(pair.peerUuid),
          annulFields(),
          SetOptions(merge: true),
        );
      }

      if (withDeltas) {
        chunk.deltasByAccount.forEach((accountId, delta) {
          batch.update(_accountRef(userId, accountId), {
            'current_balance': FieldValue.increment(delta),
            'updated_at': updatedAt,
          });
        });
      }

      await batch.commit();
    }

    try {
      await commit(withDeltas: true);
    } on FirebaseException catch (e) {
      // Peer account doc που δεν υπάρχει (μόνο με αλλοιωμένο/legacy δεδομένο):
      // κρύβουμε χωρίς deltas ώστε να μη μπλοκάρεται η διαγραφή.
      if (e.code == 'not-found' || e.code == 'failed-precondition') {
        DebugConfig.print(
          '⚠️ Account delete (${plan.accountUuid}): '
          'chunk χωρίς deltas λόγω ${e.code}',
        );
        await commit(withDeltas: false);
        return;
      }
      rethrow;
    }
  }

  // ============================================================
  // HELPERS
  // ============================================================

  DocumentReference<Map<String, dynamic>> _accountRef(
    String userId,
    String accountId,
  ) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('accounts')
        .doc(accountId);
  }

  /// AUD-039: προ-ανάγνωση legacy peer από το `transfer_group_id`.
  /// Για σύγχρονα ζεύγη (pointer) δεν γίνεται query — το peer διαβάζεται
  /// φρέσκο μέσα στο transaction.
  Future<_TransferPeerHint> _readLegacyPeerHint({
    required String userId,
    required String selfId,
    required Map<String, dynamic> tx,
  }) async {
    if (tx['transaction_type'] != 'transfer') {
      return const _TransferPeerHint.none();
    }

    final pointer = (tx['transfer_peer_uuid'] as String?)?.trim() ?? '';
    if (pointer.isNotEmpty) return const _TransferPeerHint.none();

    final groupId = (tx['transfer_group_id'] as String?)?.trim() ?? '';
    if (groupId.isEmpty) return const _TransferPeerHint.none();

    final snap = await _getQueryWithCacheFallback(
      _db
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .where('transfer_group_id', isEqualTo: groupId)
          .where('deleted', isEqualTo: false),
    );

    String? peerId;
    if (snap.docs.length == 2) {
      for (final doc in snap.docs) {
        if (doc.id == selfId) continue;
        peerId = doc.id;
        break;
      }
    }

    return _TransferPeerHint(groupId: groupId, peerId: peerId, hasGroup: true);
  }

  /// AUD-039: κατάσταση peer μέσα στο transaction (φρέσκια ανάγνωση).
  Future<_ResolvedPeer> _resolvePeerState({
    required Transaction transaction,
    required CollectionReference<Map<String, dynamic>> txCol,
    required Map<String, dynamic> self,
    required String selfId,
    required String freshPointer,
    required String freshGroup,
    required _TransferPeerHint hint,
  }) async {
    String? peerId;
    var fromPointer = false;

    if (freshPointer.isNotEmpty) {
      peerId = freshPointer;
      fromPointer = true;
    } else if (hint.hasGroup) {
      if (freshGroup != hint.groupId) {
        return const _ResolvedPeer(state: TransactionPeerState.inconsistent);
      }
      peerId = hint.peerId;
    }

    if (peerId != null && peerId == selfId) {
      return const _ResolvedPeer(state: TransactionPeerState.inconsistent);
    }

    if (peerId == null || peerId.isEmpty) {
      if (!fromPointer && freshGroup.isEmpty) {
        // Ορφανό: ούτε pointer ούτε group.
        return const _ResolvedPeer(state: TransactionPeerState.none);
      }
      // Legacy group χωρίς επαληθεύσιμο ζεύγος.
      return const _ResolvedPeer(state: TransactionPeerState.missing);
    }

    final peerRef = txCol.doc(peerId);
    final peerSnap = await transaction.get(peerRef);
    final peer = peerSnap.data();

    if (!peerSnap.exists || peer == null) {
      return _ResolvedPeer(
        state: TransactionPeerState.missing,
        peerRef: peerRef,
      );
    }
    if (peer['deleted'] == true) {
      return _ResolvedPeer(
        state: TransactionPeerState.deleted,
        peer: peer,
        peerRef: peerRef,
      );
    }
    if (!_isConsistentTransferPair(
      self: self,
      selfId: selfId,
      peer: peer,
      requiredGroupId: fromPointer ? null : hint.groupId,
    )) {
      return _ResolvedPeer(
        state: TransactionPeerState.inconsistent,
        peer: peer,
        peerRef: peerRef,
      );
    }

    return _ResolvedPeer(
      state: TransactionPeerState.active,
      peer: peer,
      peerRef: peerRef,
    );
  }

  /// Το φρέσκο peer πρέπει να είναι ενεργό και συνεπές με το self.
  bool _isConsistentTransferPair({
    required Map<String, dynamic> self,
    required String selfId,
    required Map<String, dynamic> peer,
    required String? requiredGroupId,
  }) {
    if (self['transaction_type'] != 'transfer') return false;
    if (peer['transaction_type'] != 'transfer') return false;

    final selfGroup = (self['transfer_group_id'] as String?)?.trim() ?? '';
    final peerGroup = (peer['transfer_group_id'] as String?)?.trim() ?? '';
    final requiredGroup = (requiredGroupId ?? '').trim();
    if (requiredGroup.isNotEmpty &&
        (selfGroup != requiredGroup || peerGroup != requiredGroup)) {
      return false;
    }
    if (selfGroup.isNotEmpty &&
        peerGroup.isNotEmpty &&
        selfGroup != peerGroup) {
      return false;
    }

    final selfAccount = (self['account_id'] as String?)?.trim() ?? '';
    final peerAccount = (peer['account_id'] as String?)?.trim() ?? '';
    if (selfAccount.isEmpty ||
        peerAccount.isEmpty ||
        selfAccount == peerAccount) {
      return false;
    }

    final selfAmount = (self['amount'] as num?)?.toDouble() ?? 0.0;
    final peerAmount = (peer['amount'] as num?)?.toDouble() ?? 0.0;
    if (selfAmount.abs() < AccountDeleteGuard.epsilon) return false;
    if (peerAmount.abs() < AccountDeleteGuard.epsilon) return false;
    if ((selfAmount > 0) == (peerAmount > 0)) return false;
    if ((selfAmount.abs() - peerAmount.abs()).abs() >=
        AccountDeleteGuard.epsilon) {
      return false;
    }

    final peerPointer = (peer['transfer_peer_uuid'] as String?)?.trim() ?? '';
    if (peerPointer.isNotEmpty && peerPointer != selfId) return false;

    return true;
  }

  Map<String, dynamic> _softDeleteFields() => <String, dynamic>{
    'deleted': true,
    'updated_at': FieldValue.serverTimestamp(),
  };

  void _applyBalanceDeltas(
    Transaction transaction,
    String userId,
    Map<String, double> deltas,
  ) {
    deltas.forEach((accountId, delta) {
      final id = accountId.trim();
      if (id.isEmpty || delta.abs() < AccountDeleteGuard.epsilon) return;
      transaction.update(_accountRef(userId, id), <String, dynamic>{
        'current_balance': FieldValue.increment(delta),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Προσπαθεί να κάνει query στο server, αν αποτύχει χρησιμοποιεί cache
  Future<QuerySnapshot<Map<String, dynamic>>> _getQueryWithCacheFallback(
    Query<Map<String, dynamic>> query,
  ) async {
    return await query.get();
  }

  /// Διαβάζει το id της κατηγορίας «Μεταφορά» **μόνο από την cache**.
  ///
  /// AUD-042: δεν περιμένει δίκτυο. Επιστρέφει `null` όταν η κατηγορία δεν
  /// υπάρχει ακόμη τοπικά· τότε ο caller χρησιμοποιεί το σταθερό
  /// [OnboardingDefaults.transferCategoryId] και την προσθέτει στο batch.
  Future<String?> _readTransferCategoryFromCache(String userId) async {
    if (_transferCategoryCache != null) return _transferCategoryCache;

    try {
      final query = await _db
          .collection('users')
          .doc(userId)
          .collection('categories')
          .where('type', isEqualTo: 'transfer')
          .where('is_system', isEqualTo: true)
          .limit(1)
          .get(const GetOptions(source: Source.cache));

      if (query.docs.isNotEmpty) {
        _transferCategoryCache = query.docs.first.id;
        return _transferCategoryCache;
      }
    } catch (e) {
      DebugConfig.print('Transfer category cache read failed: $e');
    }

    return null;
  }

  /// Προσθέτει στο batch τη δημιουργία/ενημέρωση της κατηγορίας «Μεταφορά».
  ///
  /// E5: σταθερό id → δύο συσκευές γράφουν το ίδιο document. Με merge το
  /// ίδιο batch είναι ασφαλές και όταν το document υπάρχει ήδη.
  void _addTransferCategoryToBatch(
    WriteBatch batch,
    String userId,
    String categoryUuid,
  ) {
    batch.set(
      _db
          .collection('users')
          .doc(userId)
          .collection('categories')
          .doc(categoryUuid),
      {
        'user_id': userId,
        'name': 'Μεταφορά',
        'type': 'transfer',
        'icon_index': null,
        'color': '#0277BD',
        'is_system': true,
        'hidden': true,
        'display_order': 999,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'last_modified_device_id': '',
        'deleted': false,
      },
      SetOptions(merge: true),
    );
  }

  /// Έλεγχος επεξεργασίας· διαβάζει μόνο όταν το νέο ποσό μπορεί να ρίξει
  /// κάποιο υπόλοιπο (αύξηση χρέωσης, μείωση πίστωσης ή μετακίνηση εσόδου).
  Future<BalanceCheckResult> _checkEditBalance({
    required String userId,
    required double amountAbs,
    required String? newAccountId,
    required Map<String, dynamic> editTx,
  }) async {
    final oldSigned = (editTx['amount'] as num?)?.toDouble() ?? 0.0;
    final oldAccId = (editTx['account_id'] as String?)?.trim() ?? '';
    final newSigned = oldSigned >= 0 ? amountAbs : -amountAbs;

    if (editTx['transaction_type'] == 'transfer') {
      return _checkTransferEdit(
        userId: userId,
        editTx: editTx,
        oldAccId: oldAccId,
        oldSigned: oldSigned,
        newSigned: newSigned,
      );
    }

    final targetAccId = (newAccountId ?? '').trim();
    final isMove = targetAccId.isNotEmpty && targetAccId != oldAccId;

    if (isMove) {
      return _checkMoveEdit(
        userId: userId,
        oldAccId: oldAccId,
        oldSigned: oldSigned,
        newAccId: targetAccId,
        newSigned: newSigned,
      );
    }

    // Ίδιος λογαριασμός: μόνο το αρνητικό delta μπορεί να ρίξει το υπόλοιπο.
    if (newSigned >= oldSigned) return BalanceCheckResult.ok;
    return _checkFinalBalance(
      userId: userId,
      accountId: oldAccId,
      oldSigned: oldSigned,
      newSigned: newSigned,
    );
  }

  /// Μετακίνηση σε άλλο λογαριασμό: ο παλιός χάνει το παλιό ποσό και ο νέος
  /// παίρνει το νέο. Ελέγχονται **και οι δύο** όταν το πρόσημο χρεώνει.
  Future<BalanceCheckResult> _checkMoveEdit({
    required String userId,
    required String oldAccId,
    required double oldSigned,
    required String newAccId,
    required double newSigned,
  }) async {
    var sawUnavailable = false;

    // Αφαίρεση εσόδου από τον παλιό λογαριασμό.
    if (oldSigned > 0) {
      final result = await _checkFinalBalance(
        userId: userId,
        accountId: oldAccId,
        oldSigned: oldSigned,
        newSigned: 0,
      );
      if (result == BalanceCheckResult.insufficient) return result;
      if (result == BalanceCheckResult.unavailable) sawUnavailable = true;
    }

    // Νέα χρέωση στον νέο λογαριασμό.
    if (newSigned < 0) {
      final result = await _checkFinalBalance(
        userId: userId,
        accountId: newAccId,
        oldSigned: 0,
        newSigned: newSigned,
      );
      if (result == BalanceCheckResult.insufficient) return result;
      if (result == BalanceCheckResult.unavailable) sawUnavailable = true;
    }

    return sawUnavailable
        ? BalanceCheckResult.unavailable
        : BalanceCheckResult.ok;
  }

  /// Μεταφορά: το επεξεργαζόμενο σκέλος και το peer κινούνται αντίθετα.
  /// Ελέγχεται το σκέλος που χρεώνεται (ποτέ και τα δύο μαζί).
  Future<BalanceCheckResult> _checkTransferEdit({
    required String userId,
    required Map<String, dynamic> editTx,
    required String oldAccId,
    required double oldSigned,
    required double newSigned,
  }) async {
    final deltaThis = newSigned - oldSigned;
    if (deltaThis == 0) return BalanceCheckResult.ok;

    if (deltaThis < 0) {
      // Το επεξεργαζόμενο σκέλος χρεώνεται· το peer πιστώνεται.
      return _checkFinalBalance(
        userId: userId,
        accountId: oldAccId,
        oldSigned: oldSigned,
        newSigned: newSigned,
      );
    }

    // Το επεξεργαζόμενο σκέλος πιστώνεται· το peer χρεώνεται.
    final peer = await _readTransferPeer(userId, editTx);
    if (peer == null) return BalanceCheckResult.unavailable;

    final peerNewSigned = peer.oldSigned >= 0
        ? newSigned.abs()
        : -newSigned.abs();
    if (peerNewSigned >= peer.oldSigned) return BalanceCheckResult.ok;
    return _checkFinalBalance(
      userId: userId,
      accountId: peer.accountId,
      oldSigned: peer.oldSigned,
      newSigned: peerNewSigned,
    );
  }

  /// Peer σκέλους μεταφοράς: πρώτα `transfer_peer_uuid`, αλλιώς query στο
  /// `transfer_group_id`. `null` = cache/timeout/σφάλμα/ελλιπές δεδομένο.
  Future<_TransferPeer?> _readTransferPeer(
    String userId,
    Map<String, dynamic> editTx,
  ) async {
    final peerUuid = (editTx['transfer_peer_uuid'] as String?)?.trim() ?? '';

    if (peerUuid.isNotEmpty) {
      try {
        final snap = await _getDocWithCacheFallback(
          _db
              .collection('users')
              .doc(userId)
              .collection('transactions')
              .doc(peerUuid),
        ).timeout(const Duration(seconds: 5));
        if (snap.metadata.isFromCache) return null;
        final data = snap.data();
        if (data == null || (data['deleted'] as bool? ?? false)) return null;
        final accountId = (data['account_id'] as String?)?.trim() ?? '';
        if (accountId.isEmpty) return null;
        return _TransferPeer(
          accountId: accountId,
          oldSigned: (data['amount'] as num?)?.toDouble() ?? 0.0,
        );
      } catch (_) {
        return null;
      }
    }

    final groupId = (editTx['transfer_group_id'] as String?)?.trim() ?? '';
    final txUuid = (editTx['uuid'] as String?)?.trim() ?? '';
    if (groupId.isEmpty || txUuid.isEmpty) return null;

    try {
      final snap = await _getQueryWithCacheFallback(
        _db
            .collection('users')
            .doc(userId)
            .collection('transactions')
            .where('transfer_group_id', isEqualTo: groupId)
            .where('deleted', isEqualTo: false),
      ).timeout(const Duration(seconds: 5));
      if (snap.metadata.isFromCache) return null;

      for (final doc in snap.docs) {
        if (doc.id == txUuid) continue;
        final data = doc.data();
        final accountId = (data['account_id'] as String?)?.trim() ?? '';
        if (accountId.isEmpty) continue;
        return _TransferPeer(
          accountId: accountId,
          oldSigned: (data['amount'] as num?)?.toDouble() ?? 0.0,
        );
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  Future<BalanceCheckResult> _checkFinalBalance({
    required String userId,
    required String accountId,
    required double oldSigned,
    required double newSigned,
  }) async {
    final balance = await _readFreshBalance(userId, accountId);
    if (balance == null) return BalanceCheckResult.unavailable;
    return AccountBalanceRules.blocksEdit(
          balance: balance,
          oldSignedAmount: oldSigned,
          newSignedAmount: newSigned,
        )
        ? BalanceCheckResult.insufficient
        : BalanceCheckResult.ok;
  }

  /// `current_balance` από ανάγνωση serverAndCache· `null` = cache/timeout/σφάλμα.
  Future<double?> _readFreshBalance(String userId, String accountId) async {
    final uid = userId.trim();
    final accId = accountId.trim();
    if (uid.isEmpty || accId.isEmpty) return null;

    try {
      final snap = await _getDocWithCacheFallback(
        _accountRef(uid, accId),
      ).timeout(const Duration(seconds: 5));
      if (snap.metadata.isFromCache) return null;
      final data = snap.data();
      if (data == null || (data['deleted'] as bool? ?? false)) return null;
      final raw = data['current_balance'];
      return raw is num ? raw.toDouble() : null;
    } catch (_) {
      return null;
    }
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _getDocWithCacheFallback(
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    return await ref.get();
  }
}

class _TransferPeer {
  const _TransferPeer({required this.accountId, required this.oldSigned});

  final String accountId;
  final double oldSigned;
}

/// AUD-039: legacy peer hint από το `transfer_group_id` (πριν το transaction).
class _TransferPeerHint {
  const _TransferPeerHint({
    required this.groupId,
    required this.peerId,
    required this.hasGroup,
  });

  const _TransferPeerHint.none()
    : groupId = '',
      peerId = null,
      hasGroup = false;

  final String groupId;
  final String? peerId;
  final bool hasGroup;
}

/// AUD-039: φρέσκια κατάσταση peer μέσα στο transaction.
class _ResolvedPeer {
  const _ResolvedPeer({required this.state, this.peer, this.peerRef});

  final TransactionPeerState state;
  final Map<String, dynamic>? peer;
  final DocumentReference<Map<String, dynamic>>? peerRef;
}
