// ============================================================
// FILE: scheduled_transactions_service.dart
// Path: lib/services/scheduled_transactions_service.dart
// Ρόλος: Διαχείριση προγραμματισμένων κινήσεων
// VERSION: Final - Uses transactions table with scheduling flags
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:family_economy/core/data/onboarding_defaults.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/scheduled_execution_policy.dart';
import 'package:family_economy/core/utils/transaction_reference_policy.dart';
import 'package:family_economy/services/notifications_service.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';

/// Κατάσταση μίας προσπάθειας εκτέλεσης (AUD-022).
enum ScheduledExecutionStatus {
  executed,
  skipped,
  insufficient,
  retryable,
  denied,
  missingData,
  referenceMissing,
}

/// Αποτέλεσμα εκτέλεσης μίας προγραμματισμένης κίνησης.
///
/// Περιέχει ό,τι χρειάζεται το summary και η ειδοποίηση, ώστε να μη
/// γίνονται επιπλέον reads μετά το commit.
class ScheduledExecutionResult {
  const ScheduledExecutionResult({
    required this.uuid,
    required this.status,
    this.skipReason,
    this.transactionType,
    this.amount,
    this.accountId,
    this.accountName,
    this.scheduledForDate,
    this.errorCode,
    this.failureReason,
  });

  final String uuid;
  final ScheduledExecutionStatus status;
  final ScheduledSkipReason? skipReason;
  final String? transactionType;
  final double? amount;
  final String? accountId;
  final String? accountName;
  final DateTime? scheduledForDate;
  final String? errorCode;
  final String? failureReason;

  bool get isExecuted => status == ScheduledExecutionStatus.executed;

  /// Συμβατό summary με την προηγούμενη μορφή του `checkAndExecute`.
  Map<String, dynamic> toSummary() => <String, dynamic>{
    'uuid': uuid,
    'type': transactionType,
    'amount': amount,
    'account_id': accountId,
  };
}

/// Αποτέλεσμα ακύρωσης προγραμματισμένης κίνησης (AUD-022).
enum ScheduledCancelOutcome {
  cancelled,
  alreadyExecuted,
  alreadyCancelled,
  notFound,
  inconsistentPair,
}

/// Αποτέλεσμα επαναπρογραμματισμού αποτυχημένης κίνησης (AUD-045).
enum ScheduledRescheduleOutcome {
  rescheduled,
  notFound,
  alreadyExecuted,
  alreadyCancelled,
  notFailed,
  inconsistentPair,
  notFuture,
}

/// Legacy μεταφορά χωρίς `transfer_peer_uuid`: το peer πρέπει να βρεθεί
/// με query εκτός transaction (`Transaction.get` δέχεται μόνο refs).
class _LegacyPairLookupRequired implements Exception {
  const _LegacyPairLookupRequired(this.groupId);

  final String groupId;
}

/// E120: η αποτυχημένη κίνηση δεν διορθώνεται με αλλαγή ημερομηνίας.
class ScheduledReferenceFailureException implements Exception {
  const ScheduledReferenceFailureException(this.reason);

  final String reason;
}

class ScheduledTransactionsService {
  ScheduledTransactionsService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  final Uuid _uuid = const Uuid();

  // ✅ ΜΟΝΗ ΠΡΟΣΘΗΚΗ: Static field για startup notification
  static int lastExecutedCount = 0;

  /// Δημιουργία προγραμματισμένης κίνησης (Income/Expense)
  Future<String> createScheduledTransaction({
    required String userId,
    required String accountUuid,
    required String categoryUuid,
    String? subcategoryUuid,
    required double amount,
    required String transactionType, // 'income' | 'expense'
    required DateTime scheduledDate,
    String? notes,
    String currency = 'EUR',
    // AUD-043: ετικέτες της κίνησης (όπως στην άμεση καταχώρηση)
    List<String>? tagIds,
    // E120: προαιρετικό doc id για journal/reconciliation.
    String? transactionUuid,
  }) async {
    try {
      final requestedUuid = transactionUuid?.trim() ?? '';
      final txUuid = requestedUuid.isEmpty ? _uuid.v4() : requestedUuid;

      final data = {
        'user_id': userId,
        'account_id': accountUuid,
        'category_id': categoryUuid,
        'subcategory_id': subcategoryUuid,
        'date': Timestamp.fromDate(
          scheduledDate,
        ), // Η ημερομηνία που θα εμφανίζεται
        'scheduled_for_date': Timestamp.fromDate(
          scheduledDate,
        ), // Πότε θα εκτελεστεί
        'amount': transactionType == 'expense' ? -amount.abs() : amount.abs(),
        'currency': currency,
        'exchange_rate': 1.0,
        'notes': notes,
        'attachment_path': null,
        'transaction_type': transactionType,
        'transfer_group_id': null,
        'is_recurring': false,
        'recurring_schedule_id': null,
        'tags': tagIds ?? <String>[],
        'location_lat': null,
        'location_lng': null,
        'is_split': false,
        // ✅ Scheduled flags
        'is_scheduled': true,
        'is_executed': false,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'last_modified_device_id': '',
        'deleted': false,
      };

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .doc(txUuid)
          .set(data);

      DebugConfig.print('✅ Scheduled transaction created: $txUuid');
      return txUuid;
    } catch (e) {
      DebugConfig.print('🔴 Error creating scheduled transaction: $e');
      rethrow;
    }
  }

  /// Δημιουργία προγραμματισμένης μεταφοράς
  Future<String> createScheduledTransfer({
    required String userId,
    required String sourceAccountUuid,
    required String targetAccountUuid,
    required double amount,
    required DateTime scheduledDate,
    String? notes,
    String currency = 'EUR',
    // AUD-043: ετικέτες της κίνησης (και στα δύο σκέλη)
    List<String>? tagIds,
  }) async {
    try {
      final transferGroupId = _uuid.v4();

      // AUD-042: μόνο cache ανάγνωση — καμία αναμονή δικτύου πριν χτιστεί το
      // batch. Αν η κατηγορία λείπει, μπαίνει στο ίδιο batch με τα σκέλη.
      final cachedCategoryId = await _readTransferCategoryFromCache(userId);
      final transferCategoryUuid =
          cachedCategoryId ?? OnboardingDefaults.transferCategoryId;

      // Transaction 1: Source account (outgoing = negative)
      final sourceTransactionUuid = _uuid.v4();
      final targetTransactionUuid = _uuid.v4();
      final sourceData = {
        'user_id': userId,
        'account_id': sourceAccountUuid,
        'category_id': transferCategoryUuid,
        'subcategory_id': null,
        'date': Timestamp.fromDate(scheduledDate),
        'scheduled_for_date': Timestamp.fromDate(scheduledDate),
        'amount': -amount.abs(),
        'currency': currency,
        'exchange_rate': 1.0,
        'notes': notes,
        'attachment_path': null,
        'transaction_type': 'transfer',
        'transfer_group_id': transferGroupId,
        // E11: δείκτης προς το άλλο σκέλος (0 επιπλέον reads στη διαγραφή)
        'transfer_peer_uuid': targetTransactionUuid,
        'transfer_peer_account_id': targetAccountUuid,
        'is_recurring': false,
        'recurring_schedule_id': null,
        'tags': tagIds ?? <String>[],
        'location_lat': null,
        'location_lng': null,
        'is_split': false,
        // ✅ Scheduled flags
        'is_scheduled': true,
        'is_executed': false,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'last_modified_device_id': '',
        'deleted': false,
      };

      // Transaction 2: Target account (incoming = positive)
      final targetData = {
        'user_id': userId,
        'account_id': targetAccountUuid,
        'category_id': transferCategoryUuid,
        'subcategory_id': null,
        'date': Timestamp.fromDate(scheduledDate),
        'scheduled_for_date': Timestamp.fromDate(scheduledDate),
        'amount': amount.abs(),
        'currency': currency,
        'exchange_rate': 1.0,
        'notes': notes,
        'attachment_path': null,
        'transaction_type': 'transfer',
        'transfer_group_id': transferGroupId,
        // E11: δείκτης προς το άλλο σκέλος (0 επιπλέον reads στη διαγραφή)
        'transfer_peer_uuid': sourceTransactionUuid,
        'transfer_peer_account_id': sourceAccountUuid,
        'is_recurring': false,
        'recurring_schedule_id': null,
        'tags': tagIds ?? <String>[],
        'location_lat': null,
        'location_lng': null,
        'is_split': false,
        // ✅ Scheduled flags
        'is_scheduled': true,
        'is_executed': false,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'last_modified_device_id': '',
        'deleted': false,
      };

      // Batch write
      final batch = _firestore.batch();

      // AUD-042: η κατηγορία «Μεταφορά» δημιουργείται στο ίδιο batch όταν δεν
      // βρέθηκε στην cache (νέος χρήστης ή cache miss).
      if (cachedCategoryId == null) {
        _addTransferCategoryToBatch(batch, userId, transferCategoryUuid);
      }

      batch.set(
        _firestore
            .collection('users')
            .doc(userId)
            .collection('transactions')
            .doc(sourceTransactionUuid),
        sourceData,
      );

      batch.set(
        _firestore
            .collection('users')
            .doc(userId)
            .collection('transactions')
            .doc(targetTransactionUuid),
        targetData,
      );

      await batch.commit();

      DebugConfig.print('✅ Scheduled transfer created: $transferGroupId');
      return transferGroupId;
    } catch (e) {
      DebugConfig.print('🔴 Error creating scheduled transfer: $e');
      rethrow;
    }
  }

  /// Εκτέλεση προγραμματισμένης κίνησης — ατομικά, σε ένα transaction.
  ///
  /// Κάθε κλήση αξιολογεί ξανά τη φρέσκια κατάσταση μέσα στο transaction:
  /// flags, ημερομηνία, ζεύγος μεταφοράς και λογαριασμοί. Όλα τα reads
  /// γίνονται πριν από οποιοδήποτε write.
  Future<ScheduledExecutionResult> executeScheduledTransaction(
    String userId,
    String transactionUuid, {
    Map<String, dynamic>? knownData,
  }) async {
    final txRef = _transactionRef(userId, transactionUuid);

    // Το hint από το query του checkAndExecute αποφεύγει ένα read. Χωρίς
    // αυτό, διαβάζουμε μία φορά εκτός transaction μόνο για να εντοπίσουμε
    // legacy μεταφορές χωρίς peer pointer.
    Map<String, dynamic>? hint = knownData;
    if (hint == null) {
      try {
        hint = (await txRef.get()).data();
      } catch (e) {
        DebugConfig.print('🔴 Scheduled execution pre-read error: $e');
        return _errorResult(transactionUuid, e);
      }
    }
    if (hint == null) {
      return _missingDataResult(transactionUuid);
    }

    List<String> legacyPairIds;
    try {
      final hintIds = await _legacyPairIdsFromHint(userId, hint);
      if (hintIds != null && hintIds.isEmpty) {
        return _missingDataResult(transactionUuid, hint);
      }
      legacyPairIds = hintIds ?? const <String>[];
    } catch (e) {
      DebugConfig.print('🔴 Scheduled execution peer lookup error: $e');
      return _errorResult(transactionUuid, e);
    }

    final now = DateTime.now();
    var legacyLookupDone = legacyPairIds.isNotEmpty;

    while (true) {
      try {
        final result = await _firestore
            .runTransaction<ScheduledExecutionResult>(
              (transaction) => _executeInTransaction(
                transaction: transaction,
                userId: userId,
                transactionUuid: transactionUuid,
                legacyPairIds: legacyPairIds,
                now: now,
              ),
            );

        if (result.status == ScheduledExecutionStatus.executed) {
          await _notifyExecuted(result);
        } else if (result.status == ScheduledExecutionStatus.insufficient) {
          await _notifyInsufficient(result);
        } else if (result.status == ScheduledExecutionStatus.referenceMissing) {
          await _notifyReferenceMissing(result);
        }

        return result;
      } on _LegacyPairLookupRequired catch (e) {
        if (legacyLookupDone) {
          return _missingDataResult(transactionUuid);
        }
        legacyLookupDone = true;
        final ids = await _queryActivePairIds(userId, e.groupId);
        if (ids.length != 2) {
          return _missingDataResult(transactionUuid);
        }
        legacyPairIds = ids;
      } catch (e) {
        DebugConfig.print('🔴 Error executing scheduled transaction: $e');
        return _errorResult(transactionUuid, e);
      }
    }
  }

  /// Έλεγχος και εκτέλεση εκκρεμών προγραμματισμένων κινήσεων.
  ///
  /// Κρατά το ίδιο query/order/index (D6). Κάθε doc εκτελείται σε δικό του
  /// transaction και σε δικό του try/catch· ένα σφάλμα δεν σταματά τα
  /// επόμενα. Επιστρέφονται μόνο τα executed summaries.
  Future<List<ScheduledExecutionResult>> checkAndExecutePendingTransactions(
    String userId,
  ) async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final executed = <ScheduledExecutionResult>[];

      final todayStart = Timestamp.fromDate(today);
      final query = await _firestore
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .where('is_scheduled', isEqualTo: true)
          .where('is_executed', isEqualTo: false)
          .where('deleted', isEqualTo: false)
          .where('scheduled_for_date', isLessThanOrEqualTo: todayStart)
          .get();

      // ✅ Σειρά εκτέλεσης: ημερομηνία ↑ και μέσα στην ίδια ημέρα πρώτα τα έσοδα
      final docs = query.docs.toList()
        ..sort((a, b) {
          final da = (a.data()['scheduled_for_date'] as Timestamp)
              .toDate()
              .toLocal();
          final db = (b.data()['scheduled_for_date'] as Timestamp)
              .toDate()
              .toLocal();
          final dayA = DateTime(da.year, da.month, da.day);
          final dayB = DateTime(db.year, db.month, db.day);
          final byDay = dayA.compareTo(dayB);
          if (byDay != 0) return byDay;
          final pa = a.data()['transaction_type'] == 'income' ? 0 : 1;
          final pb = b.data()['transaction_type'] == 'income' ? 0 : 1;
          return pa.compareTo(pb);
        });

      for (final doc in docs) {
        try {
          final result = await executeScheduledTransaction(
            userId,
            doc.id,
            knownData: doc.data(),
          );
          if (result.status == ScheduledExecutionStatus.executed) {
            executed.add(result);
          }
        } catch (e) {
          DebugConfig.print('🔴 Scheduled execution failed for ${doc.id}: $e');
        }
      }

      if (executed.isNotEmpty) {
        DebugConfig.print(
          '✅ Executed ${executed.length} scheduled transactions',
        );
      }

      return executed;
    } catch (e) {
      DebugConfig.print('🔴 Error checking pending transactions: $e');
      return [];
    }
  }

  /// Μία ατομική εκτέλεση. Όλα τα reads προηγούνται των writes.
  Future<ScheduledExecutionResult> _executeInTransaction({
    required Transaction transaction,
    required String userId,
    required String transactionUuid,
    required List<String> legacyPairIds,
    required DateTime now,
  }) async {
    final txRef = _transactionRef(userId, transactionUuid);
    final mainSnapshot = await transaction.get(txRef);
    if (!mainSnapshot.exists) {
      return _missingDataResult(transactionUuid);
    }

    final main = mainSnapshot.data()!;
    final transactionType = main['transaction_type'] as String?;
    final amount = (main['amount'] as num?)?.toDouble();
    final scheduledForDate = _toLocalDate(main['scheduled_for_date']);

    final blockReason = ScheduledExecutionPolicy.executionBlockReason(
      isScheduled: main['is_scheduled'] as bool? ?? false,
      isExecuted: main['is_executed'] as bool? ?? false,
      isDeleted: main['deleted'] as bool? ?? false,
      executionFailed: main['execution_failed'] as bool? ?? false,
      scheduledForDate: scheduledForDate,
      now: now,
    );
    if (blockReason != null) {
      return _skippedResult(transactionUuid, blockReason, main);
    }

    if (transactionType == null || transactionType.isEmpty || amount == null) {
      return _missingDataResult(transactionUuid, main);
    }
    if (amount == 0) {
      return _missingDataResult(transactionUuid, main);
    }

    if (transactionType != 'transfer') {
      if (transactionType != 'income' && transactionType != 'expense') {
        return _missingDataResult(transactionUuid, main);
      }

      final accountId = (main['account_id'] as String?)?.trim() ?? '';
      if (accountId.isEmpty) {
        return _missingDataResult(transactionUuid, main);
      }

      // E120: έλεγχος αναφοράς πριν από κάθε εκτέλεση (reads before writes).
      final referenceReason = await _referenceFailureReason(
        transaction,
        userId,
        main,
      );
      if (referenceReason != null) {
        transaction.update(txRef, _failureFields(referenceReason));
        return _referenceMissingResult(
          transactionUuid,
          main,
          referenceReason,
        );
      }

      final accountRef = _accountRef(userId, accountId);
      final accountSnapshot = await transaction.get(accountRef);
      if (!_accountUsable(accountSnapshot)) {
        return _missingDataResult(transactionUuid, main);
      }
      final account = accountSnapshot.data()!;
      final balance = (account['current_balance'] as num?)?.toDouble() ?? 0.0;

      if (transactionType == 'expense' &&
          !CurrencyFormatter.covers(balance, amount.abs())) {
        transaction.update(txRef, _failureFields());
        return _insufficientResult(
          transactionUuid,
          main,
          accountId: accountId,
          accountName: account['name'] as String?,
          scheduledForDate: scheduledForDate,
        );
      }

      transaction.update(txRef, _executionFields());
      transaction.update(accountRef, _balanceIncrementFields(amount));

      return _executedResult(
        transactionUuid,
        main,
        accountId: accountId,
        accountName: account['name'] as String?,
        scheduledForDate: scheduledForDate,
      );
    }

    // ── Μεταφορά: και τα δύο legs + και τα δύο υπόλοιπα, ή κανένα ──
    final currentLeg = _legFromDoc(transactionUuid, main);
    final peerPointer = currentLeg.peerUuid ?? '';

    DocumentReference<Map<String, dynamic>> peerRef;
    if (peerPointer.isNotEmpty) {
      peerRef = _transactionRef(userId, peerPointer);
    } else {
      if (legacyPairIds.length != 2) {
        final groupId = currentLeg.groupId ?? '';
        if (groupId.isEmpty) {
          return _missingDataResult(transactionUuid, main);
        }
        throw _LegacyPairLookupRequired(groupId);
      }
      String? otherId;
      for (final id in legacyPairIds) {
        if (id != transactionUuid) {
          otherId = id;
          break;
        }
      }
      if (otherId == null) {
        return _missingDataResult(transactionUuid, main);
      }
      peerRef = _transactionRef(userId, otherId);
    }

    final peerSnapshot = await transaction.get(peerRef);
    if (!peerSnapshot.exists) {
      return _missingDataResult(transactionUuid, main);
    }
    final peerData = peerSnapshot.data()!;
    final peerLeg = _legFromDoc(peerSnapshot.id, peerData);

    if (!ScheduledExecutionPolicy.isTransferPairIntact(currentLeg, peerLeg)) {
      return _missingDataResult(transactionUuid, main);
    }

    final debitLeg = currentLeg.amount! < 0 ? currentLeg : peerLeg;
    final creditLeg = currentLeg.amount! < 0 ? peerLeg : currentLeg;
    final debitAccountId = debitLeg.accountId ?? '';
    final creditAccountId = creditLeg.accountId ?? '';
    final debitAccountRef = _accountRef(userId, debitAccountId);
    final creditAccountRef = _accountRef(userId, creditAccountId);

    final debitSnapshot = await transaction.get(debitAccountRef);
    final creditSnapshot = await transaction.get(creditAccountRef);
    if (!_accountUsable(debitSnapshot) || !_accountUsable(creditSnapshot)) {
      return _missingDataResult(transactionUuid, main);
    }

    final debitAccount = debitSnapshot.data()!;
    final debitBalance =
        (debitAccount['current_balance'] as num?)?.toDouble() ?? 0.0;

    if (!CurrencyFormatter.covers(debitBalance, debitLeg.amount!.abs())) {
      transaction.update(txRef, _failureFields());
      transaction.update(peerRef, _failureFields());
      return _insufficientResult(
        transactionUuid,
        main,
        accountId: debitAccountId,
        accountName: debitAccount['name'] as String?,
        scheduledForDate: scheduledForDate,
      );
    }

    transaction.update(txRef, _executionFields());
    transaction.update(peerRef, _executionFields());
    transaction.update(
      debitAccountRef,
      _balanceIncrementFields(debitLeg.amount!),
    );
    transaction.update(
      creditAccountRef,
      _balanceIncrementFields(creditLeg.amount!),
    );

    return _executedResult(
      transactionUuid,
      main,
      accountId: debitAccountId,
      accountName: debitAccount['name'] as String?,
      scheduledForDate: scheduledForDate,
    );
  }

  /// Legacy μεταφορές χωρίς peer pointer: βρες τα 2 ενεργά IDs εκτός
  /// transaction. Επιστρέφει `null` όταν δεν χρειάζεται lookup.
  Future<List<String>?> _legacyPairIdsFromHint(
    String userId,
    Map<String, dynamic> data,
  ) async {
    if (data['transaction_type'] != 'transfer') return null;

    final pointer = (data['transfer_peer_uuid'] as String?)?.trim() ?? '';
    if (pointer.isNotEmpty) return null;

    final groupId = (data['transfer_group_id'] as String?)?.trim() ?? '';
    if (groupId.isEmpty) return const <String>[];

    return _queryActivePairIds(userId, groupId);
  }

  /// Ενεργά legs ενός transfer group — μόνο για legacy (χωρίς peer pointer).
  Future<List<String>> _queryActivePairIds(
    String userId,
    String groupId,
  ) async {
    final legs = await _firestore
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .where('transfer_group_id', isEqualTo: groupId)
        .get();

    final activeIds = legs.docs
        .where((doc) => doc.data()['deleted'] != true)
        .map((doc) => doc.id)
        .toList();

    return activeIds.length == 2 ? activeIds : const <String>[];
  }

  DocumentReference<Map<String, dynamic>> _transactionRef(
    String userId,
    String transactionUuid,
  ) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .doc(transactionUuid);
  }

  DocumentReference<Map<String, dynamic>> _accountRef(
    String userId,
    String accountId,
  ) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('accounts')
        .doc(accountId);
  }

  bool _accountUsable(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    return snapshot.exists && snapshot.data()?['deleted'] != true;
  }

  ScheduledTransferLeg _legFromDoc(String uuid, Map<String, dynamic> data) {
    return ScheduledTransferLeg(
      uuid: uuid,
      groupId: (data['transfer_group_id'] as String?)?.trim(),
      accountId: (data['account_id'] as String?)?.trim(),
      amount: (data['amount'] as num?)?.toDouble(),
      isScheduled: data['is_scheduled'] as bool? ?? false,
      isExecuted: data['is_executed'] as bool? ?? false,
      isDeleted: data['deleted'] as bool? ?? false,
      executionFailed: data['execution_failed'] as bool? ?? false,
      annulledByAccountDeleted: data['annulled_by_account_deleted'] as String?,
      peerUuid: (data['transfer_peer_uuid'] as String?)?.trim(),
    );
  }

  DateTime? _toLocalDate(dynamic value) {
    if (value is Timestamp) return value.toDate().toLocal();
    if (value is DateTime) return value.toLocal();
    return null;
  }

  Map<String, dynamic> _executionFields() {
    return <String, dynamic>{
      'is_executed': true,
      'is_scheduled': false,
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> _failureFields([String reason = 'insufficient_balance']) {
    return <String, dynamic>{
      'execution_failed': true,
      'execution_failed_reason': reason,
      'execution_failed_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  /// E120: reads κατηγορίας/υποκατηγορίας μέσα στο transaction.
  Future<String?> _referenceFailureReason(
    Transaction transaction,
    String userId,
    Map<String, dynamic> data,
  ) async {
    // Οι μεταφορές δεν έχουν κατηγορία χρήστη (μόνο το system doc).
    if ((data['transaction_type'] as String?)?.trim() == 'transfer') {
      return null;
    }

    final categoryId = (data['category_id'] as String?)?.trim() ?? '';
    if (categoryId.isEmpty) {
      return TransactionReferencePolicy.categoryMissingReason;
    }

    final categoryRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('categories')
        .doc(categoryId);

    final categorySnapshot = await transaction.get(categoryRef);
    if (!categorySnapshot.exists) {
      return TransactionReferencePolicy.categoryMissingReason;
    }
    if (categorySnapshot.data()?['deleted'] == true) {
      return TransactionReferencePolicy.categoryDeletedReason;
    }

    final subcategoryId = (data['subcategory_id'] as String?)?.trim() ?? '';
    if (subcategoryId.isEmpty) return null;

    final subcategorySnapshot = await transaction.get(
      categoryRef.collection('subcategories').doc(subcategoryId),
    );
    if (!subcategorySnapshot.exists) {
      return TransactionReferencePolicy.subcategoryMissingReason;
    }
    if (subcategorySnapshot.data()?['deleted'] == true) {
      return TransactionReferencePolicy.subcategoryDeletedReason;
    }

    return null;
  }

  Map<String, dynamic> _balanceIncrementFields(double amount) {
    return <String, dynamic>{
      'current_balance': FieldValue.increment(amount),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  ScheduledExecutionResult _executedResult(
    String uuid,
    Map<String, dynamic> data, {
    String? accountId,
    String? accountName,
    DateTime? scheduledForDate,
  }) {
    return ScheduledExecutionResult(
      uuid: uuid,
      status: ScheduledExecutionStatus.executed,
      transactionType: data['transaction_type'] as String?,
      amount: (data['amount'] as num?)?.toDouble(),
      accountId: accountId,
      accountName: accountName,
      scheduledForDate: scheduledForDate,
    );
  }

  ScheduledExecutionResult _insufficientResult(
    String uuid,
    Map<String, dynamic> data, {
    required String accountId,
    String? accountName,
    DateTime? scheduledForDate,
  }) {
    return ScheduledExecutionResult(
      uuid: uuid,
      status: ScheduledExecutionStatus.insufficient,
      transactionType: data['transaction_type'] as String?,
      amount: (data['amount'] as num?)?.toDouble(),
      accountId: accountId,
      accountName: accountName,
      scheduledForDate: scheduledForDate,
    );
  }

  ScheduledExecutionResult _referenceMissingResult(
    String uuid,
    Map<String, dynamic> data,
    String reason,
  ) {
    return ScheduledExecutionResult(
      uuid: uuid,
      status: ScheduledExecutionStatus.referenceMissing,
      transactionType: data['transaction_type'] as String?,
      amount: (data['amount'] as num?)?.toDouble(),
      accountId: (data['account_id'] as String?)?.trim(),
      scheduledForDate: _toLocalDate(data['scheduled_for_date']),
      failureReason: reason,
    );
  }

  ScheduledExecutionResult _skippedResult(
    String uuid,
    ScheduledSkipReason reason,
    Map<String, dynamic> data,
  ) {
    if (reason == ScheduledSkipReason.missingData) {
      return _missingDataResult(uuid, data);
    }
    return ScheduledExecutionResult(
      uuid: uuid,
      status: ScheduledExecutionStatus.skipped,
      skipReason: reason,
      transactionType: data['transaction_type'] as String?,
      amount: (data['amount'] as num?)?.toDouble(),
      accountId: (data['account_id'] as String?)?.trim(),
      scheduledForDate: _toLocalDate(data['scheduled_for_date']),
    );
  }

  ScheduledExecutionResult _missingDataResult(
    String uuid, [
    Map<String, dynamic>? data,
  ]) {
    return ScheduledExecutionResult(
      uuid: uuid,
      status: ScheduledExecutionStatus.missingData,
      transactionType: data?['transaction_type'] as String?,
      amount: (data?['amount'] as num?)?.toDouble(),
      accountId: (data?['account_id'] as String?)?.trim(),
      scheduledForDate: _toLocalDate(data?['scheduled_for_date']),
    );
  }

  ScheduledExecutionResult _errorResult(String uuid, Object error) {
    if (error is FirebaseException) {
      final code = error.code;
      DebugConfig.print(
        '🔴 Scheduled execution Firebase error ($code): ${error.message}',
      );
      if (code == 'permission-denied') {
        return ScheduledExecutionResult(
          uuid: uuid,
          status: ScheduledExecutionStatus.denied,
          errorCode: code,
        );
      }
      return ScheduledExecutionResult(
        uuid: uuid,
        status: ScheduledExecutionStatus.retryable,
        errorCode: code,
      );
    }

    DebugConfig.print(
      '🔴 Scheduled execution error (${error.runtimeType}): $error',
    );
    return ScheduledExecutionResult(
      uuid: uuid,
      status: ScheduledExecutionStatus.retryable,
      errorCode: 'unknown',
    );
  }

  Future<void> _notifyExecuted(ScheduledExecutionResult result) async {
    try {
      final transactionType = result.transactionType;
      final typeLabel = transactionType == 'income'
          ? 'Έσοδο'
          : transactionType == 'expense'
          ? 'Έξοδο'
          : 'Μεταφορά';
      final formattedAmount = CurrencyFormatter.format(
        (result.amount ?? 0).abs().toDouble(),
      );

      await NotificationsService().showImmediateNotification(
        title: 'Προγραμματισμένη Κίνηση',
        message: '$typeLabel $formattedAmount εκτελέστηκε',
      );
    } catch (e) {
      DebugConfig.print('⚠️ Could not send notification: $e');
    }
  }

  Future<void> _notifyInsufficient(ScheduledExecutionResult result) async {
    try {
      final transactionType = result.transactionType;
      final typeLabel = transactionType == 'transfer'
          ? 'Η μεταφορά'
          : 'Το έξοδο';
      final date = result.scheduledForDate ?? DateTime.now();
      final dateStr = '${date.day}/${date.month}/${date.year}';
      final accountName = result.accountName ?? 'Άγνωστος Λογαριασμός';
      final amount = (result.amount ?? 0).abs();

      await NotificationsService().showImmediateNotification(
        title: 'Προγραμματισμένη Κίνηση',
        message:
            '$typeLabel ${CurrencyFormatter.format(amount.toDouble())} '
            'ημερομηνίας $dateStr από «$accountName» δεν εκτελέστηκε '
            'λόγω ανεπαρκούς υπολοίπου.',
      );
    } catch (e) {
      DebugConfig.print('⚠️ Could not send failure notification: $e');
    }
  }

  /// E120: ειδοποίηση όταν η αναφορά της κίνησης δεν υπάρχει πλέον.
  Future<void> _notifyReferenceMissing(ScheduledExecutionResult result) async {
    try {
      final transactionType = result.transactionType;
      final typeLabel = transactionType == 'transfer'
          ? 'Η μεταφορά'
          : 'Το έξοδο';
      final date = result.scheduledForDate ?? DateTime.now();
      final dateStr = '${date.day}/${date.month}/${date.year}';
      final amount = (result.amount ?? 0).abs();
      final reason = TransactionReferencePolicy.failureMessage(
        result.failureReason,
      );

      await NotificationsService().showImmediateNotification(
        title: 'Προγραμματισμένη Κίνηση',
        message:
            '$typeLabel ${CurrencyFormatter.format(amount.toDouble())} '
            'ημερομηνίας $dateStr δεν εκτελέστηκε. $reason '
            'Διαγράψτε την και καταχωρίστε την ξανά με ενεργή αναφορά.',
      );
    } catch (e) {
      DebugConfig.print('⚠️ Could not send reference notification: $e');
    }
  }

  /// Κινήσεις που απέτυχαν λόγω ανεπαρκούς υπολοίπου και περιμένουν απόφαση χρήστη.
  /// Για μεταφορά επιστρέφεται μία εγγραφή (το σκέλος χρέωσης).
  Future<List<Map<String, dynamic>>> getFailedScheduledTransactions(
    String userId,
  ) async {
    final snap = await _firestore
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .where('execution_failed', isEqualTo: true)
        .where('is_executed', isEqualTo: false)
        .where('deleted', isEqualTo: false)
        .get();

    final result = <Map<String, dynamic>>[];
    for (final doc in snap.docs) {
      final data = doc.data();
      final type = data['transaction_type'] as String? ?? 'expense';
      final amount = (data['amount'] as num).toDouble();

      // Μεταφορά: μόνο το σκέλος χρέωσης (αρνητικό ποσό)
      if (type == 'transfer' && amount > 0) continue;

      result.add({
        'uuid': doc.id,
        'type': type,
        'amount': amount.abs(),
        'date': (data['scheduled_for_date'] as Timestamp).toDate().toLocal(),
        'account_id': data['account_id'] as String,
        'reason': data['execution_failed_reason'] as String?,
      });
    }

    result.sort(
      (a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime),
    );
    return result;
  }

  /// Αλλαγή ημερομηνίας εκτέλεσης αποτυχημένης κίνησης (και των δύο σκελών
  /// αν είναι μεταφορά).
  ///
  /// AUD-045: online-only — η απόφαση λαμβάνεται μέσα σε transaction (server
  /// truth), όπως `cancelScheduledTransaction`. Επιστρέφει typed outcome· σε
  /// αποτυχία αναφοράς (E120) πετά `ScheduledReferenceFailureException`.
  Future<ScheduledRescheduleOutcome> rescheduleFailedTransaction(
    String userId,
    String transactionUuid,
    DateTime newDate,
  ) async {
    final txRef = _transactionRef(userId, transactionUuid);

    // Pre-read μόνο για legacy μεταφορές χωρίς peer pointer.
    final hintData = (await txRef.get()).data();
    if (hintData == null) {
      return ScheduledRescheduleOutcome.notFound;
    }

    String? legacyPeerId;
    final hintIds = await _legacyPairIdsFromHint(userId, hintData);
    if (hintIds != null && hintIds.length == 2) {
      for (final id in hintIds) {
        if (id != transactionUuid) {
          legacyPeerId = id;
          break;
        }
      }
    }

    return _firestore.runTransaction<ScheduledRescheduleOutcome>((
      transaction,
    ) async {
      final mainSnapshot = await transaction.get(txRef);
      if (!mainSnapshot.exists) {
        return ScheduledRescheduleOutcome.notFound;
      }

      final main = mainSnapshot.data()!;
      final isTransfer = main['transaction_type'] == 'transfer';
      final isExecuted = main['is_executed'] as bool? ?? false;
      final isDeleted = main['deleted'] as bool? ?? false;
      final isScheduled = main['is_scheduled'] as bool? ?? false;
      final executionFailed = main['execution_failed'] as bool? ?? false;
      final failureReason = main['execution_failed_reason'] as String?;

      ScheduledTransferLeg? currentLeg;
      ScheduledTransferLeg? peerLeg;
      DocumentReference<Map<String, dynamic>>? peerRef;

      if (isTransfer) {
        currentLeg = _legFromDoc(transactionUuid, main);
        final freshPointer =
            (main['transfer_peer_uuid'] as String?)?.trim() ?? '';
        final resolvedPeerId = freshPointer.isNotEmpty
            ? freshPointer
            : legacyPeerId;

        if (resolvedPeerId != null &&
            resolvedPeerId.isNotEmpty &&
            resolvedPeerId != transactionUuid) {
          peerRef = _transactionRef(userId, resolvedPeerId);
          final peerSnapshot = await transaction.get(peerRef);
          if (peerSnapshot.exists) {
            peerLeg = _legFromDoc(peerSnapshot.id, peerSnapshot.data()!);
          }
        }
      }

      final decision = ScheduledExecutionPolicy.rescheduleDecision(
        exists: true,
        isScheduled: isScheduled,
        isExecuted: isExecuted,
        isDeleted: isDeleted,
        executionFailed: executionFailed,
        failureReason: failureReason,
        isTransfer: isTransfer,
        currentLeg: currentLeg,
        peerLeg: peerLeg,
        newDate: newDate,
        now: DateTime.now(),
      );

      switch (decision) {
        case ScheduledRescheduleDecision.referenceFailure:
          throw ScheduledReferenceFailureException(failureReason ?? '');
        case ScheduledRescheduleDecision.rescheduled:
          final fields = _rescheduleFields(newDate);
          transaction.update(txRef, fields);
          if (peerRef != null) {
            transaction.update(peerRef, fields);
          }
          return ScheduledRescheduleOutcome.rescheduled;
        case ScheduledRescheduleDecision.notFound:
          return ScheduledRescheduleOutcome.notFound;
        case ScheduledRescheduleDecision.alreadyExecuted:
          return ScheduledRescheduleOutcome.alreadyExecuted;
        case ScheduledRescheduleDecision.alreadyCancelled:
          return ScheduledRescheduleOutcome.alreadyCancelled;
        case ScheduledRescheduleDecision.notFailed:
          return ScheduledRescheduleOutcome.notFailed;
        case ScheduledRescheduleDecision.inconsistentPair:
          return ScheduledRescheduleOutcome.inconsistentPair;
        case ScheduledRescheduleDecision.notFuture:
          return ScheduledRescheduleOutcome.notFuture;
      }
    });
  }

  Map<String, dynamic> _rescheduleFields(DateTime newDate) {
    return <String, dynamic>{
      'date': Timestamp.fromDate(newDate),
      'scheduled_for_date': Timestamp.fromDate(newDate),
      'execution_failed': false,
      'execution_failed_reason': null,
      'execution_failed_at': null,
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  /// Ακύρωση προγραμματισμένης κίνησης (soft delete).
  ///
  /// Online-only: η απόφαση λαμβάνεται μέσα σε transaction, ώστε μια
  /// ταυτόχρονη εκτέλεση να μην διαγραφεί. Καμία αλλαγή υπολοίπου.
  Future<ScheduledCancelOutcome> cancelScheduledTransaction(
    String userId,
    String transactionUuid,
  ) async {
    final txRef = _transactionRef(userId, transactionUuid);

    // Pre-read μόνο για legacy μεταφορές χωρίς peer pointer.
    final hintData = (await txRef.get()).data();
    if (hintData == null) {
      return ScheduledCancelOutcome.notFound;
    }

    String? peerId;
    if (hintData['transaction_type'] == 'transfer') {
      final pointer = (hintData['transfer_peer_uuid'] as String?)?.trim() ?? '';
      if (pointer.isNotEmpty) {
        peerId = pointer;
      } else {
        final groupId =
            (hintData['transfer_group_id'] as String?)?.trim() ?? '';
        if (groupId.isNotEmpty) {
          final ids = await _queryActivePairIds(userId, groupId);
          if (ids.length == 2) {
            for (final id in ids) {
              if (id != transactionUuid) {
                peerId = id;
                break;
              }
            }
          }
        }
      }
    }

    return _firestore.runTransaction<ScheduledCancelOutcome>((
      transaction,
    ) async {
      final mainSnapshot = await transaction.get(txRef);
      if (!mainSnapshot.exists) {
        return ScheduledCancelOutcome.notFound;
      }

      final main = mainSnapshot.data()!;
      final isTransfer = main['transaction_type'] == 'transfer';
      final isExecuted = main['is_executed'] as bool? ?? false;
      final isDeleted = main['deleted'] as bool? ?? false;
      final isScheduled = main['is_scheduled'] as bool? ?? false;

      ScheduledTransferLeg? currentLeg;
      ScheduledTransferLeg? peerLeg;
      DocumentReference<Map<String, dynamic>>? peerRef;

      if (isTransfer) {
        currentLeg = _legFromDoc(transactionUuid, main);
        final freshPointer =
            (main['transfer_peer_uuid'] as String?)?.trim() ?? '';
        final resolvedPeerId = freshPointer.isNotEmpty ? freshPointer : peerId;

        if (resolvedPeerId != null &&
            resolvedPeerId.isNotEmpty &&
            resolvedPeerId != transactionUuid) {
          peerRef = _transactionRef(userId, resolvedPeerId);
          final peerSnapshot = await transaction.get(peerRef);
          if (peerSnapshot.exists) {
            peerLeg = _legFromDoc(peerSnapshot.id, peerSnapshot.data()!);
          }
        }
      }

      final decision = ScheduledExecutionPolicy.cancelDecision(
        exists: true,
        isScheduled: isScheduled,
        isExecuted: isExecuted,
        isDeleted: isDeleted,
        isTransfer: isTransfer,
        currentLeg: currentLeg,
        peerLeg: peerLeg,
      );
      final outcome = _toCancelOutcome(decision);
      if (outcome != ScheduledCancelOutcome.cancelled) {
        return outcome;
      }

      transaction.update(txRef, _cancelFields());
      if (peerRef != null) {
        transaction.update(peerRef, _cancelFields());
      }

      return ScheduledCancelOutcome.cancelled;
    });
  }

  ScheduledCancelOutcome _toCancelOutcome(ScheduledCancelDecision decision) {
    switch (decision) {
      case ScheduledCancelDecision.cancelled:
        return ScheduledCancelOutcome.cancelled;
      case ScheduledCancelDecision.alreadyExecuted:
        return ScheduledCancelOutcome.alreadyExecuted;
      case ScheduledCancelDecision.alreadyCancelled:
        return ScheduledCancelOutcome.alreadyCancelled;
      case ScheduledCancelDecision.notFound:
        return ScheduledCancelOutcome.notFound;
      case ScheduledCancelDecision.inconsistentPair:
        return ScheduledCancelOutcome.inconsistentPair;
    }
  }

  Map<String, dynamic> _cancelFields() {
    return <String, dynamic>{
      'deleted': true,
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  /// Λήψη προγραμματισμένων κινήσεων
  Stream<List<Map<String, dynamic>>> getScheduledTransactions(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .where('is_scheduled', isEqualTo: true)
        .where('is_executed', isEqualTo: false)
        .where('deleted', isEqualTo: false)
        .orderBy('scheduled_for_date', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            data['uuid'] = doc.id;
            return data;
          }).toList();
        });
  }

  /// Διαβάζει το id της κατηγορίας «Μεταφορά» **μόνο από την cache**.
  ///
  /// AUD-042: δεν περιμένει δίκτυο — επιστρέφει `null` σε cache miss ώστε ο
  /// caller να βάλει τη δημιουργία της κατηγορίας στο ίδιο batch.
  Future<String?> _readTransferCategoryFromCache(String userId) async {
    try {
      final query = await _firestore
          .collection('users')
          .doc(userId)
          .collection('categories')
          .where('type', isEqualTo: 'transfer')
          .where('is_system', isEqualTo: true)
          .limit(1)
          .get(const GetOptions(source: Source.cache));

      if (query.docs.isNotEmpty) {
        return query.docs.first.id;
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
      _firestore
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

  /// Helper: Λήψη account name
  Future<String> getAccountName(String userId, String accountUuid) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .doc(accountUuid)
          .get();

      if (doc.exists) {
        return doc.data()!['name'] as String;
      }
      return 'Άγνωστος Λογαριασμός';
    } catch (e) {
      return 'Άγνωστος Λογαριασμός';
    }
  }

  /// Helper: Λήψη category name
  Future<String> getCategoryName(String userId, String categoryUuid) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('categories')
          .doc(categoryUuid)
          .get();

      if (doc.exists) {
        return doc.data()!['name'] as String;
      }
      return 'Άγνωστη Κατηγορία';
    } catch (e) {
      return 'Άγνωστη Κατηγορία';
    }
  }

  /// ✅ ΝΕΟΣ: Helper: Λήψη subcategory name
  Future<String> getSubcategoryName(
    String userId,
    String subcategoryUuid,
  ) async {
    try {
      // Πρέπει να βρούμε το subcategory μέσα στις κατηγορίες
      final categoriesSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('categories')
          .get();

      for (final categoryDoc in categoriesSnapshot.docs) {
        final subcategoryDoc = await _firestore
            .collection('users')
            .doc(userId)
            .collection('categories')
            .doc(categoryDoc.id)
            .collection('subcategories')
            .doc(subcategoryUuid)
            .get();

        if (subcategoryDoc.exists) {
          return subcategoryDoc.data()!['name'] as String;
        }
      }

      return 'Άγνωστη Υποκατηγορία';
    } catch (e) {
      DebugConfig.print('❌ Error getting subcategory name: $e');
      return 'Άγνωστη Υποκατηγορία';
    }
  }
}
