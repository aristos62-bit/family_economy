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
import 'package:family_economy/core/utils/budget_spent_sync_policy.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/message_policy.dart';

class BudgetsProvider extends ChangeNotifier {
  final String userId;
  final FirebaseFirestore _db;

  StreamSubscription<QuerySnapshot>? _budgetsSubscription;

  List<BudgetModel> _budgets = [];
  bool _isLoading = true;
  String? _error;

  /// SEC-007: άρνηση εγγραφής — μένει μέχρι να την κλείσει ο χρήστης.
  String? _writeError;

  bool _orphanCleanupDone = false;

  /// E106: μετά το dispose κανένα `notifyListeners()`.
  bool _disposed = false;

  // Cache for spent amounts (calculated dynamically)
  final Map<String, double> _spentAmountCache = {};

  // E101: τελευταίο επιτυχές αποτύπωμα δεδομένων/περιόδου
  String? _lastSpentFingerprint;
  String? _lastSpentRangeKey;

  BudgetsProvider({
    required this.userId,
    FirebaseFirestore? db,
  })  : _db = db ?? FirebaseFirestore.instance {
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
      _isLoading = false;
      _error = null;

      DebugConfig.print('✅ Budgets loaded: ${_budgets.length}');

      // ✅ Τρέχει μόνο όταν έχουμε πράγματι subcategory budgets να ελέγξουμε
      // Αν είμαστε offline και cache κενό, θα τρέξει την επόμενη φορά που έρθουν data
      if (!_orphanCleanupDone) {
        final hasSubs = _budgets.any((b) => !b.deleted && b.isActive && b.isSubcategoryBudget);
        if (hasSubs) {
          _orphanCleanupDone = true;
          Future.microtask(() => _cleanupOrphanedSubcategoryBudgets());
        }
      }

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

  /// ✅ FIX: Διαγράφει subcategory budgets χωρίς parent category budget
  Future<void> _cleanupOrphanedSubcategoryBudgets() async {
    try {
      final all = _budgets.where((b) => !b.deleted && b.isActive).toList();
      final categoryBudgets = all.where((b) => !b.isSubcategoryBudget).toList();
      final subcategoryBudgets = all.where((b) => b.isSubcategoryBudget).toList();

      if (subcategoryBudgets.isEmpty) return;

      final orphanedUuids = <String>[];

      for (final sub in subcategoryBudgets) {
        final hasParent = categoryBudgets.any(
              (cat) =>
          cat.name == sub.name &&
              cat.accountId == sub.accountId &&
              cat.categoryId == sub.categoryId &&
              cat.startDate.isAtSameMomentAs(sub.startDate) &&
              cat.endDate.isAtSameMomentAs(sub.endDate),
        );

        if (!hasParent) {
          orphanedUuids.add(sub.uuid);
          DebugConfig.print('[BudgetsProvider] Ορφανό subcategory budget: ${sub.uuid} cat=${sub.categoryId}');
        }
      }

      if (orphanedUuids.isNotEmpty) {
        DebugConfig.print('[BudgetsProvider] Καθαρισμός ${orphanedUuids.length} ορφανών subcategory budgets');
        await deleteBudgetBatch(orphanedUuids);
      }
    } catch (e) {
      DebugConfig.print('[BudgetsProvider] Σφάλμα cleanup ορφανών: $e');
    }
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
      double total = 0;

      for (final tx in transactions) {
        // ← skip transfers (και με τα δύο σήματα: group id ή transaction_type)
        if (tx.isTransfer || tx.transactionType == 'transfer') continue;

        // ← skip income — τα budgets μετρούν ΜΟΝΟ έξοδα
        if (tx.transactionType == 'income') continue;

        // ← budget matching (ημερομηνία, account, budgetType)
        if (!budget.matchesTransaction(tx)) continue;

        total += tx.amount.abs();
        matchedCount++;
      }

      _spentAmountCache[budget.uuid] = CurrencyFormatter.round(total);
    }

    DebugConfig.print('✅ BudgetsProvider: cache updated — $matchedCount transaction matches across ${_budgets.length} budgets');
    if (!_disposed) notifyListeners();
  }

  // ============================================================
  // WRITE HELPERS (SEC-007)
  // ============================================================

  /// Εκτελεί το commit με timeout 3s και ξεχωρίζει την άρνηση κανόνων.
  ///
  /// - offline/timeout: όπως σήμερα — η εγγραφή μένει στην τοπική ουρά.
  /// - permission-denied (άμεσο): `_writeError` + rethrow στον caller.
  /// - permission-denied (μετά το timeout): μόνο `_writeError` + banner.
  Future<void> _commitBudgetBatch(
    WriteBatch batch, {
    required String label,
    required int opCount,
  }) async {
    bool timedOut = false;
    final commitFuture = batch.commit();

    unawaited(commitFuture.then<void>(
      (_) {},
      onError: (Object error) {
        // Άμεση άρνηση: την χειρίζεται το await παρακάτω (με rethrow).
        if (!timedOut) return;
        _reportWriteDenied(error);
      },
    ));

    try {
      await commitFuture.timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          timedOut = true;
          DebugConfig.print('⏱️ $label timeout (offline) - queued for sync');
        },
      );
      if (!timedOut) {
        DebugConfig.print('✅ $label: Server confirmed $opCount writes');
      }
    } on FirebaseException catch (e) {
      if (_reportWriteDenied(e)) rethrow;
      DebugConfig.print('⚠️ $label: written to cache (will sync when online)');
    } catch (e) {
      DebugConfig.print('⚠️ $label: written to cache (will sync when online)');
    }
  }

  /// true όταν ο κωδικός είναι άρνηση κανόνων — ενημερώνει το banner.
  bool _reportWriteDenied(Object error) {
    final code = error is FirebaseException ? error.code : null;
    if (UserDocPolicy.writeErrorKind(code) != WriteErrorKind.denied) {
      return false;
    }
    _writeError = MessagePolicy.writeDenied;
    if (!_disposed) notifyListeners();
    return true;
  }

  // ============================================================
  // CRUD OPERATIONS
  // ============================================================

  /// ✅ Batch save multiple budgets (OFFLINE SAFE)
  ///
  /// SEC-007: με [deleteUuids] τα παλιά μπαίνουν στο ίδιο batch ως
  /// soft-delete — all-or-nothing, χωρίς ξεχωριστό delete πριν το save.
  Future<void> saveBudgetBatch(
    List<BudgetModel> budgets, {
    required Set<String> createUuids,
    List<String> deleteUuids = const <String>[],
  }) async {
    if (budgets.isEmpty && deleteUuids.isEmpty) {
      DebugConfig.print('⚠️ saveBudgetBatch: No budgets to save');
      return;
    }

    try {
      DebugConfig.print(
        '📦 BATCH SAVE: Starting ${budgets.length} budgets'
        '${deleteUuids.isEmpty ? '' : ' + ${deleteUuids.length} deletes'}...',
      );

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

      final totalOps = budgets.length + deleteUuids.length;

      // Firestore: max 500 writes/batch. Πάνω από 499 → save πρώτα, delete μετά.
      if (totalOps > 499) {
        DebugConfig.print(
          '📦 BATCH SAVE: $totalOps ops > 499 — sequential commits',
        );
        if (budgets.isNotEmpty) {
          final saveBatch = _db.batch();
          for (final budget in budgets) {
            saveBatch.set(
              _db
                  .collection('users')
                  .doc(userId)
                  .collection('budgets')
                  .doc(budget.uuid),
              budget.toMap(forCreate: createUuids.contains(budget.uuid)),
              SetOptions(merge: true),
            );
          }
          await _commitBudgetBatch(
            saveBatch,
            label: 'BATCH SAVE',
            opCount: budgets.length,
          );
        }
        if (deleteUuids.isNotEmpty) {
          final deleteBatch = _db.batch();
          for (final uuid in deleteUuids) {
            deleteBatch.update(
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
          }
          await _commitBudgetBatch(
            deleteBatch,
            label: 'BATCH DELETE',
            opCount: deleteUuids.length,
          );
        }
      } else {
        final batch = _db.batch();

        for (final budget in budgets) {
          final budgetRef = _db
              .collection('users')
              .doc(userId)
              .collection('budgets')
              .doc(budget.uuid);

          batch.set(
            budgetRef,
            budget.toMap(forCreate: createUuids.contains(budget.uuid)),
            SetOptions(merge: true),
          );

          DebugConfig.print(
            '  ➕ Added to batch: ${budget.uuid} (${budget.budgetType})',
          );
        }

        for (final uuid in deleteUuids) {
          final budgetRef = _db
              .collection('users')
              .doc(userId)
              .collection('budgets')
              .doc(uuid);

          batch.update(budgetRef, {
            'deleted': true,
            'updated_at': FieldValue.serverTimestamp(),
          });

          DebugConfig.print('  ➖ Added to delete batch: $uuid');
        }

        await _commitBudgetBatch(
          batch,
          label: 'BATCH SAVE',
          opCount: totalOps,
        );
      }

      DebugConfig.print('✅ BATCH SAVE: Complete');
    } catch (e) {
      DebugConfig.print('🔴 BATCH SAVE ERROR: $e');
      rethrow;
    }
  }

  /// ✅ Batch delete multiple budgets by UUID (OFFLINE SAFE)
  Future<void> deleteBudgetBatch(List<String> budgetUuids) async {
    if (budgetUuids.isEmpty) {
      DebugConfig.print('⚠️ deleteBudgetBatch: No budgets to delete');
      return;
    }

    try {
      DebugConfig.print('🗒️ BATCH DELETE: Starting ${budgetUuids.length} budgets...');

      // ✅ OPTIMISTIC UPDATE: αφαίρεσε από τοπική λίστα
      _budgets.removeWhere((b) => budgetUuids.contains(b.uuid));
      for (final uuid in budgetUuids) {
        _spentAmountCache.remove(uuid);
      }
      if (!_disposed) notifyListeners(); // άμεση ενημέρωση UI

      final batch = _db.batch();

      for (final uuid in budgetUuids) {
        final budgetRef = _db
            .collection('users')
            .doc(userId)
            .collection('budgets')
            .doc(uuid);

        batch.update(budgetRef, {
          'deleted': true,
          'updated_at': FieldValue.serverTimestamp(),
        });

        DebugConfig.print('  ➖ Added to delete batch: $uuid');
      }

      await _commitBudgetBatch(
        batch,
        label: 'BATCH DELETE',
        opCount: budgetUuids.length,
      );

      // Δεν χρειάζεται notifyListeners() ξανά
    } catch (e) {
      DebugConfig.print('🔴 BATCH DELETE ERROR: $e');
      rethrow;
    }
  }

  /// Update budget dates
  Future<void> updateBudgetDates({
    required List<BudgetModel> groupBudgets,
    required DateTime newStartDate,
    required DateTime newEndDate,
  }) async {
    try {
      final batch = _db.batch();

      for (final budget in groupBudgets) {
        final budgetRef = _db
            .collection('users')
            .doc(userId)
            .collection('budgets')
            .doc(budget.uuid);

        batch.update(budgetRef, {
          'start_date': newStartDate.toIso8601String().split('T')[0],
          'end_date': newEndDate.toIso8601String().split('T')[0],
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      // ✅ OFFLINE SAFE
      bool datesTimedOut = false;
      try {
        await batch.commit().timeout(
          const Duration(seconds: 3),
          onTimeout: () {
            datesTimedOut = true;
            DebugConfig.print('⏱️ updateBudgetDates timeout (offline) - queued for sync');
          },
        );
        if (!datesTimedOut) {
          DebugConfig.print('✅ updateBudgetDates: Server confirmed');
        }
      } catch (e) {
        DebugConfig.print('⚠️ updateBudgetDates: written to cache (will sync when online)');
      }

      if (!_disposed) notifyListeners(); // ✅ FIX: notify after date update too

      DebugConfig.print(
          '✅ Updated dates for ${groupBudgets.length} budgets in group');
    } catch (e) {
      DebugConfig.print('🔴 Error updating budget dates: $e');
      rethrow;
    }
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