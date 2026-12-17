// ============================================================
// FILE: budgets_provider.dart
// Path: lib/providers/budgets_provider.dart
// Ρόλος: Real-time Firestore listener for budgets
// NOTE: spent_amount is calculated dynamically, NOT stored!
//
// E101: ΜΙΑ διαδρομή υπολογισμού — syncSpentFromCache() από τις κινήσεις
// της περιόδου BUDGETS_PAGE. Το fingerprint (budget_spent_sync_policy.dart)
// αποφασίζει πότε χρειάζεται recalc, ώστε να μη μηδενίζονται τα Spent πριν
// φτάσουν τα δεδομένα και να μη γίνονται άσκοποι υπολογισμοί.
// ============================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:family_economy/models/budget_model.dart';
import 'package:family_economy/providers/transactions_provider.dart';
import 'package:family_economy/core/data/user_doc_policy.dart';
import 'package:family_economy/core/utils/budget_batch_policy.dart';
import 'package:family_economy/core/utils/budget_spent_sync_policy.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';

class BudgetsProvider extends ChangeNotifier {
  final String userId;
  final FirebaseFirestore _db;
  final Duration _commitTimeout;
  final Future<void> Function(WriteBatch) _commitBatch;

  StreamSubscription<QuerySnapshot>? _budgetsSubscription;

  List<BudgetModel> _budgets = [];
  bool _isLoading = true;
  String? _error;

  /// SEC-007: άρνηση εγγραφής — μένει μέχρι να την κλείσει ο χρήστης.
  String? _writeError;

  /// E106: μετά το dispose κανένα `notifyListeners()`.
  bool _disposed = false;

  /// E139: server snapshots / spent recalculations υπερισχύουν optimistic.
  int _dataGeneration = 0;

  /// E139: token ασφαλούς rollback μετά από optimistic mutation.
  int _mutationSeq = 0;

  // Cache for spent amounts (calculated dynamically)
  final Map<String, double> _spentAmountCache = {};

  // E101: τελευταίο επιτυχές αποτύπωμα δεδομένων/περιόδου
  String? _lastSpentFingerprint;
  String? _lastSpentRangeKey;

  BudgetsProvider({
    required this.userId,
    FirebaseFirestore? db,
    Duration commitTimeout = const Duration(seconds: 3),
    Future<void> Function(WriteBatch)? commitBatch,
  }) : _db = db ?? FirebaseFirestore.instance,
       _commitTimeout = commitTimeout,
       _commitBatch = commitBatch ?? ((batch) => batch.commit()) {
    _initBudgetsListener();
  }

  // ============================================================
  // GETTERS
  // ============================================================

  List<BudgetModel> get budgets {
    final filtered = _budgets.where((b) => !b.deleted && b.isActive).toList();
    filtered.sort((a, b) => b.startDate.compareTo(a.startDate));
    return filtered;
  }

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// SEC-007: μήνυμα άρνησης εγγραφής (banner — δεν καθαρίζεται από snapshot).
  String? get writeError => _writeError;

  void clearWriteError() {
    if (_writeError == null) return;
    _writeError = null;
    if (!_disposed) notifyListeners();
  }

  /// Get spent amount for a budget (from cache or calculate)
  double getSpentAmount(String budgetUuid) {
    return _spentAmountCache[budgetUuid] ?? 0.0;
  }

  /// Group budgets by (name, account, start_date, end_date)
  Map<String, List<BudgetModel>> get groupedBudgets {
    final Map<String, List<BudgetModel>> groups = {};

    for (final budget in budgets) {
      final key = '${budget.name}_${budget.accountId}_'
          '${budget.startDate.toIso8601String()}_'
          '${budget.endDate.toIso8601String()}';

      groups.putIfAbsent(key, () => []).add(budget);
    }

    return groups;
  }

  // ============================================================
  // INIT LISTENERS
  // ============================================================

  void _initBudgetsListener() {
    DebugConfig.print('↳ BudgetsProvider: Starting budgets real-time listener...');

    _budgetsSubscription = _db
        .collection('users')
        .doc(userId)
        .collection('budgets')
        .where('deleted', isEqualTo: false)
        .where('is_active', isEqualTo: true)
        .snapshots()
        .listen(
      _onBudgetsChanged,
      onError: _onError,
    );
    DebugConfig.print('→ BudgetsProvider: listener initialized for userId=$userId');
  }

  void _onBudgetsChanged(QuerySnapshot snapshot) {
    if (_disposed) return;

    try {
      final newBudgets = snapshot.docs
          .map((doc) => BudgetModel.fromFirestore(doc))
          .toList();

      // ✅ Καθάρισε cache για budgets που δεν υπάρχουν πλέον
      final newIds = newBudgets.map((b) => b.uuid).toSet();
      _spentAmountCache.removeWhere((key, _) => !newIds.contains(key));

      _budgets = newBudgets;
      _dataGeneration++;
      _isLoading = false;
      _error = null;

      DebugConfig.print('✅ Budgets loaded: ${_budgets.length}');

      if (!_disposed) notifyListeners();

    } catch (e) {
      DebugConfig.print('🔴 Error parsing budgets: $e');
      _error = 'Αποτυχία φόρτωσης προϋπολογισμών. Δοκιμάστε ξανά.';
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }


  void _onError(Object error) {
    if (_disposed) return;

    DebugConfig.print('🔴 Budgets listener error: $error');
    _error = 'Αποτυχία φόρτωσης προϋπολογισμών. Δοκιμάστε ξανά.';
    _isLoading = false;
    if (!_disposed) notifyListeners();
  }

  // ============================================================
  // SPENT AMOUNT CALCULATION
  // ============================================================

  /// E101: ξαναϋπολογίζει τα Spent μόνο όταν το dataset είναι έτοιμο και
  /// το αποτύπωμα άλλαξε. Επιστρέφει true μόνο όταν έγινε πραγματικός
  /// υπολογισμός (και άρα `notifyListeners()`).
  bool syncSpentFromCache({
    required List<TransactionModel> transactions,
    required bool datasetReady,
    required String rangeKey,
  }) {
    if (!datasetReady) return false;

    final fingerprint = BudgetSpentSyncPolicy.buildSpentFingerprint(
      transactions: transactions,
      budgets: _budgets,
      rangeKey: rangeKey,
    );

    final shouldSync = BudgetSpentSyncPolicy.shouldSyncSpent(
      datasetReady: datasetReady,
      fingerprint: fingerprint,
      rangeKey: rangeKey,
      previousFingerprint: _lastSpentFingerprint,
      previousRangeKey: _lastSpentRangeKey,
    );

    if (!shouldSync) return false;

    try {
      calculateSpentAmountsFromCache(transactions);
      _lastSpentFingerprint = fingerprint;
      _lastSpentRangeKey = rangeKey;
      return true;
    } catch (e) {
      DebugConfig.print('🔴 BudgetsProvider: sync spent error: $e');
      return false;
    }
  }

  /// E101: ακυρώνει το αποτύπωμα (π.χ. app resume) χωρίς να αγγίξει το cache.
  void invalidateSpentFingerprint() {
    _lastSpentFingerprint = null;
    _lastSpentRangeKey = null;
  }

  /// Υπολογίζει spent amounts για ΟΛΑ τα budgets από ήδη φορτωμένες συναλλαγές
  /// (in-memory, χωρίς Firestore queries).
  /// [transactions]: λίστα από TransactionsProvider (περίοδος BUDGETS_PAGE)
  void calculateSpentAmountsFromCache(List<TransactionModel> transactions) {
    DebugConfig.print('📊 BudgetsProvider: calculating spent amounts from cache (${transactions.length} transactions, ${_budgets.length} budgets)');

    int matchedCount = 0;

    for (final budget in _budgets.where((b) => !b.deleted && b.isActive)) {
      // SPoT: μόνο έξοδα (doc kind)· το matching προϋπολογισμού μένει εδώ.
      final total = MovementSumPolicy.sum(
        transactions.where(budget.matchesTransaction),
        MovementSumPolicy.optionsFor(MovementSurface.budgets),
      );

      matchedCount += total.count;
      _spentAmountCache[budget.uuid] = total.amount;
    }

    DebugConfig.print('✅ BudgetsProvider: cache updated — $matchedCount transaction matches across ${_budgets.length} budgets');
    _dataGeneration++;
    if (!_disposed) notifyListeners();
  }

  // ============================================================
  // WRITE HELPERS (SEC-007 / E139)
  // ============================================================

  /// Εκτελεί ένα chunk/commit και επιστρέφει την έκβασή του.
  ///
  /// - offline/timeout: [WriteOutcome.queued] — η εγγραφή μένει στην ουρά.
  /// - permission-denied: [WriteOutcome.denied] (το banner το βάζει ο caller).
  /// - οποιοδήποτε άλλο σφάλμα: [WriteOutcome.failed].
  /// Το [onLateError] πιάνει σφάλματα που φτάνουν μετά το timeout.
  Future<WriteOutcome> _commitBudgetBatch(
    WriteBatch batch, {
    required String label,
    required int opCount,
  }) async {
    try {
      final outcome = await awaitWriteOutcome(
        _commitBatch(batch),
        timeout: _commitTimeout,
        onLateError: (error) {
          if (_reportWriteDenied(error)) return;
          final code = error is FirebaseException ? error.code : null;
          DebugConfig.print(
            '⚠️ $label: late error${code == null ? '' : ' (code=$code)'}',
          );
        },
      );

      switch (outcome) {
        case WriteOutcome.confirmed:
          DebugConfig.print('✅ $label: Server confirmed $opCount writes');
          break;
        case WriteOutcome.queued:
          DebugConfig.print('⏱️ $label timeout (offline) - queued for sync');
          break;
        case WriteOutcome.denied:
          DebugConfig.print('⚠️ $label: denied by rules');
          break;
        case WriteOutcome.failed:
          DebugConfig.print('⚠️ $label: failed');
          break;
      }
      return outcome;
    } catch (_) {
      DebugConfig.print('⚠️ $label: commit failed');
      return WriteOutcome.failed;
    }
  }

  /// true όταν ο κωδικός είναι άρνηση κανόνων — ενημερώνει το banner.
  bool _reportWriteDenied(Object error) {
    final code = error is FirebaseException ? error.code : null;
    if (UserDocPolicy.writeErrorKind(code) != WriteErrorKind.denied) {
      return false;
    }
    _setWriteErrorBanner(MessagePolicy.writeDenied);
    return true;
  }

  void _setWriteErrorBanner(String text) {
    if (_writeError == text) return;
    _writeError = text;
    if (!_disposed) notifyListeners();
  }

  /// Εφαρμόζει banner/ακύρωση fingerprint για μια τελική έκβαση batch.
  void _applyOutcome(WriteOutcomeResult result) {
    if (result.outcome == WriteOutcome.denied) {
      _setWriteErrorBanner(
        result.partial ? MessagePolicy.writeUnconfirmed : MessagePolicy.writeDenied,
      );
    }
    if (result.outcome != WriteOutcome.confirmed) {
      invalidateSpentFingerprint();
    }
  }

  /// Επαναφέρει το optimistic snapshot μόνο σε denied/failed χωρίς κανένα
  /// επιβεβαιωμένο chunk και μόνο αν δεν μεσολάβησε νεότερο snapshot/spent
  /// recalc/newer mutation.
  ///
  /// Σε πραγματικό Firestore ο listener μπορεί να φέρει νεότερο snapshot όσο
  /// περιμένουμε, οπότε αυτός ο έλεγχος μπορεί να μη firedάρει· τότε ο
  /// listener συγκλίνει και δεν κάνουμε rollback πάνω σε νεότερα δεδομένα.
  /// Απαιτείται device test για τη σύγκλιση σε denied.
  void _rollbackIfSafe(
    WriteOutcomeResult result, {
    required int startGeneration,
    required int tokenSeq,
    required List<BudgetModel> previousBudgets,
    required Map<String, double> previousSpent,
  }) {
    final failedWithoutConfirmation =
        result.outcome == WriteOutcome.denied ||
        result.outcome == WriteOutcome.failed;
    if (!failedWithoutConfirmation || result.confirmedChunks > 0) return;
    if (_dataGeneration != startGeneration || _mutationSeq != tokenSeq) {
      return;
    }

    _budgets
      ..clear()
      ..addAll(previousBudgets);
    _spentAmountCache
      ..clear()
      ..addAll(previousSpent);
    if (!_disposed) notifyListeners();
  }

  WriteBatch _newBudgetBatch({
    List<BudgetModel> budgets = const <BudgetModel>[],
    List<String> deleteUuids = const <String>[],
    Set<String> createUuids = const <String>{},
  }) {
    final batch = _db.batch();
    for (final budget in budgets) {
      batch.set(
        _db
            .collection('users')
            .doc(userId)
            .collection('budgets')
            .doc(budget.uuid),
        budget.toMap(forCreate: createUuids.contains(budget.uuid)),
        SetOptions(merge: true),
      );
      DebugConfig.print(
        '  ➕ Added to batch: ${budget.uuid} (${budget.budgetType})',
      );
    }
    for (final uuid in deleteUuids) {
      batch.update(
        _db
            .collection('users')
            .doc(userId)
            .collection('budgets')
            .doc(uuid),
        {
          'deleted': true,
          'updated_at': FieldValue.serverTimestamp(),
        },
      );
      DebugConfig.print('  ➖ Added to delete batch: $uuid');
    }
    return batch;
  }

  // ============================================================
  // CRUD OPERATIONS
  // ============================================================

  /// ✅ Batch save multiple budgets (OFFLINE SAFE)
  ///
  /// E139: ενιαία σειρά saves → deletes, χωρισμένη σε chunks ≤499 (ένα
  /// [WriteBatch] ανά chunk) και έναρξη όλων των commits πριν το πρώτο await,
  /// με typed έκβαση· όταν το σύνολο ops ≤499 γράφονται όλα σε ένα atomic
  /// batch. Το optimistic state μένει σε queued/partial· rollback μόνο σε
  /// denied/failed χωρίς επιβεβαιωμένο chunk και χωρίς νεότερα δεδομένα.
  Future<WriteOutcomeResult> saveBudgetBatch(
    List<BudgetModel> budgets, {
    required Set<String> createUuids,
    List<String> deleteUuids = const <String>[],
  }) async {
    if (budgets.isEmpty && deleteUuids.isEmpty) {
      DebugConfig.print('⚠️ saveBudgetBatch: No budgets to save');
      return const WriteOutcomeResult.empty();
    }

    DebugConfig.print(
      '📦 BATCH SAVE: Starting ${budgets.length} budgets'
      '${deleteUuids.isEmpty ? '' : ' + ${deleteUuids.length} deletes'}...',
    );

    final previousBudgets = List<BudgetModel>.of(_budgets);
    final previousSpent = Map<String, double>.of(_spentAmountCache);
    final startGeneration = _dataGeneration;
    final tokenSeq = ++_mutationSeq;

    // ✅ OPTIMISTIC UPDATE: τοπική ενημέρωση της λίστας
    // Αφαίρεσε τυχόν υπάρχοντα budgets με ίδια uuid (π.χ. από προηγούμενη επεξεργασία)
    for (final b in budgets) {
      _budgets.removeWhere((existing) => existing.uuid == b.uuid);
    }
    // Πρόσθεσε τα νέα
    _budgets.addAll(budgets);
    // Αφαίρεσε τα παλιά που διαγράφονται στο ίδιο batch
    if (deleteUuids.isNotEmpty) {
      _budgets.removeWhere((b) => deleteUuids.contains(b.uuid));
      for (final uuid in deleteUuids) {
        _spentAmountCache.remove(uuid);
      }
    }
    if (!_disposed) notifyListeners(); // άμεση ενημέρωση UI

    // Ενιαία σειρά ops (saves πρώτα, deletes μετά)· ένα WriteBatch ανά chunk
    // ώστε όταν το σύνολο ≤499 όλα να γράφονται σε ένα atomic commit. Οι
    // τρέχοντες callers δίνουν disjoint save/delete σύνολα (BudgetEditPolicy
    // εξαιρεί reused/preserved από deletes· stats4 δημιουργεί νέα uuid).
    final ops = <({BudgetModel? save, String? deleteUuid})>[
      for (final budget in budgets) (save: budget, deleteUuid: null),
      for (final uuid in deleteUuids) (save: null, deleteUuid: uuid),
    ];
    final plans = <({WriteBatch batch, String label, int opCount})>[];
    for (final chunk in BudgetBatchPolicy.chunks(ops)) {
      final saves = <BudgetModel>[
        for (final op in chunk)
          if (op.save != null) op.save!,
      ];
      final deletes = <String>[
        for (final op in chunk)
          if (op.deleteUuid != null) op.deleteUuid!,
      ];
      final label = saves.isNotEmpty && deletes.isNotEmpty
          ? 'BATCH SAVE+DELETE'
          : (saves.isNotEmpty ? 'BATCH SAVE' : 'BATCH DELETE');
      plans.add((
        batch: _newBudgetBatch(
          budgets: saves,
          deleteUuids: deletes,
          createUuids: createUuids,
        ),
        label: label,
        opCount: chunk.length,
      ));
    }

    // E139: Ξεκινάμε ΟΛΑ τα commits με αυτή τη σειρά πριν από κάθε await,
    // ώστε τα timeouts να τρέχουν παράλληλα (≈ ένα timeout συνολικά). Το
    // Firestore SDK διατηρεί τη σειρά των commits που ξεκίνησαν έτσι.
    final futures = <Future<WriteOutcome>>[];
    for (final plan in plans) {
      futures.add(
        _commitBudgetBatch(
          plan.batch,
          label: plan.label,
          opCount: plan.opCount,
        ),
      );
    }

    final outcomes = await Future.wait(futures);
    final result = WriteOutcomeResult.combine(
      outcomes.map(WriteOutcomeResult.single),
    );
    _applyOutcome(result);
    _rollbackIfSafe(
      result,
      startGeneration: startGeneration,
      tokenSeq: tokenSeq,
      previousBudgets: previousBudgets,
      previousSpent: previousSpent,
    );

    DebugConfig.print('✅ BATCH SAVE: Complete');
    return result;
  }

  /// ✅ Batch delete multiple budgets by UUID (OFFLINE SAFE)
  ///
  /// E139: chunks ≤499, παράλληλη έναρξη commits, typed έκβαση και
  /// ασφαλές rollback του optimistic state.
  Future<WriteOutcomeResult> deleteBudgetBatch(List<String> budgetUuids) async {
    if (budgetUuids.isEmpty) {
      DebugConfig.print('⚠️ deleteBudgetBatch: No budgets to delete');
      return const WriteOutcomeResult.empty();
    }

    DebugConfig.print('🗒️ BATCH DELETE: Starting ${budgetUuids.length} budgets...');

    final previousBudgets = List<BudgetModel>.of(_budgets);
    final previousSpent = Map<String, double>.of(_spentAmountCache);
    final startGeneration = _dataGeneration;
    final tokenSeq = ++_mutationSeq;

    // ✅ OPTIMISTIC UPDATE: αφαίρεσε από τοπική λίστα
    _budgets.removeWhere((b) => budgetUuids.contains(b.uuid));
    for (final uuid in budgetUuids) {
      _spentAmountCache.remove(uuid);
    }
    if (!_disposed) notifyListeners(); // άμεση ενημέρωση UI

    // E139: όλα τα commits ξεκινούν με σειρά πριν το πρώτο await (βλ. save).
    final futures = <Future<WriteOutcome>>[];
    for (final chunk in BudgetBatchPolicy.chunks(budgetUuids)) {
      futures.add(
        _commitBudgetBatch(
          _newBudgetBatch(deleteUuids: chunk),
          label: 'BATCH DELETE',
          opCount: chunk.length,
        ),
      );
    }

    final outcomes = await Future.wait(futures);
    final result = WriteOutcomeResult.combine(
      outcomes.map(WriteOutcomeResult.single),
    );
    _applyOutcome(result);
    _rollbackIfSafe(
      result,
      startGeneration: startGeneration,
      tokenSeq: tokenSeq,
      previousBudgets: previousBudgets,
      previousSpent: previousSpent,
    );

    DebugConfig.print('✅ BATCH DELETE: Complete');
    return result;
  }

  /// Update budget dates
  ///
  /// E139: chunks ≤499, παράλληλη έναρξη commits, typed έκβαση. Χωρίς
  /// optimistic update — notify μετά την έκβαση.
  Future<WriteOutcomeResult> updateBudgetDates({
    required List<BudgetModel> groupBudgets,
    required DateTime newStartDate,
    required DateTime newEndDate,
  }) async {
    if (groupBudgets.isEmpty) {
      DebugConfig.print('⚠️ updateBudgetDates: No budgets');
      return const WriteOutcomeResult.empty();
    }

    final startDate = newStartDate.toIso8601String().split('T')[0];
    final endDate = newEndDate.toIso8601String().split('T')[0];
    final futures = <Future<WriteOutcome>>[];

    for (final chunk in BudgetBatchPolicy.chunks(groupBudgets)) {
      final batch = _db.batch();
      for (final budget in chunk) {
        final budgetRef = _db
            .collection('users')
            .doc(userId)
            .collection('budgets')
            .doc(budget.uuid);

        batch.update(budgetRef, {
          'start_date': startDate,
          'end_date': endDate,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      // E139: όλα τα chunks ξεκινούν πριν από κάθε await (παράλληλα timeouts).
      futures.add(
        _commitBudgetBatch(
          batch,
          label: 'UPDATE BUDGET DATES',
          opCount: chunk.length,
        ),
      );
    }

    final outcomes = await Future.wait(futures);
    final result = WriteOutcomeResult.combine(
      outcomes.map(WriteOutcomeResult.single),
    );
    _applyOutcome(result);

    if (!_disposed) notifyListeners(); // ✅ FIX: notify after date update too

    DebugConfig.print(
      '✅ Updated dates for ${groupBudgets.length} budgets in group',
    );
    return result;
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _disposed = true;

    _budgetsSubscription?.cancel();
    _spentAmountCache.clear();

    DebugConfig.print('→ BudgetsProvider disposed, subscription cancelled, cache cleared');

    super.dispose();
  }
}