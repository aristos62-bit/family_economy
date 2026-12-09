// ============================================================
// FILE: transactions_provider.dart
// Path: lib/providers/transactions_provider.dart
// Ρόλος: Centralized transaction data management με REAL-TIME updates
// ✅ IMPROVED: Real-time Firestore listener για αυτόματη ενημέρωση
// ✅ FIX: Safe handling on logout / permission-denied (stop listeners, no spam)
// ✅ FIX: Guards for empty userId + disposed state (Windows-safe too)
// ============================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:family_economy/core/utils/account_balance.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/period_lease_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';

/// Transaction model για charts (lightweight)
class TransactionModel {
  final String id;
  final String userId;
  final String accountId;
  final String? categoryId;
  final String? subcategoryId;
  final String? transferGroupId;
  final double amount;
  final DateTime date;
  final String transactionType; // 'expense' | 'income' | 'transfer'
  final bool isScheduled; // E110: προγραμματισμένη κίνηση
  final bool isExecuted; // E110: έχει εφαρμοστεί στο υπόλοιπο
  final String? notes;
  final List<String> tagIds; // ✅ ΝΕΟΝ: tag UUIDs

  TransactionModel({
    required this.id,
    required this.userId,
    required this.accountId,
    this.categoryId,
    this.subcategoryId,
    this.transferGroupId,
    required this.amount,
    required this.date,
    this.transactionType = 'expense',
    this.isScheduled = false,
    this.isExecuted = false,
    this.notes,
    this.tagIds = const [],
  });

  factory TransactionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return TransactionModel(
      id: doc.id,
      userId: data['user_id'] as String,
      accountId: data['account_id'] as String,
      categoryId: data['category_id'] as String?,
      subcategoryId: data['subcategory_id'] as String?,
      transferGroupId: data['transfer_group_id'] as String?,
      amount: (data['amount'] as num).toDouble(),
      date: (data['date'] as Timestamp).toDate(),
      transactionType: (data['transaction_type'] as String?) ?? 'expense',
      isScheduled: data['is_scheduled'] as bool? ?? false,
      isExecuted: data['is_executed'] as bool? ?? false,
      notes: data['notes'] as String?,
      tagIds: List<String>.from(data['tags'] as List<dynamic>? ?? []),
    );
  }

  /// Check if this is a transfer
  bool get isTransfer => transferGroupId != null;

  /// Κίνηση που μετρά ως έξοδο: ούτε μεταφορά ούτε έσοδο.
  ///
  /// Ένας κανόνας για τα Spent των προϋπολογισμών και το Στόχο Εξοικονόμησης
  /// (stats4), χωρίς αντίγραφο.
  bool get isExpenseMovement =>
      !isTransfer &&
      transactionType != 'transfer' &&
      transactionType != 'income';

  /// E110: εκκρεμής προγραμματισμένη — δεν έχει εφαρμοστεί ακόμη.
  ///
  /// Ίδιος κανόνας με το υπόλοιπο (`AccountBalanceRules`, E20) — χωρίς
  /// αντίγραφο, ώστε γραφήματα και αναλύσεις να μη ξεφύγουν ποτέ.
  bool get isPendingScheduled => AccountBalanceRules.isPending(
        isScheduled: isScheduled,
        isExecuted: isExecuted,
      );

  /// Check if this is income (requires category lookup from provider)
  bool isIncome(String? categoryType) => !isTransfer && categoryType == 'income';

  /// Check if this is expense (requires category lookup from provider)
  bool isExpense(String? categoryType) => !isTransfer && categoryType == 'expense';
}

class TransactionsProvider extends ChangeNotifier {
  final String userId;

  TransactionsProvider({required this.userId}) {
    _periodLeases = PeriodLeasePolicy(onRelease: _onPeriodLeaseReleased);
  }

  // ============================================================
  // STATE
  // ============================================================

  bool _disposed = false;

  /// E118: μετρητές κατόχων ανά κλειδί περιόδου (listener lease).
  late final PeriodLeasePolicy _periodLeases;

  /// Cache: period → transactions
  final Map<String, List<TransactionModel>> _periodCache = {};

  /// Currently loaded period
  String? _currentPeriod;

  /// Loading state per period
  final Map<String, bool> _loadingStates = {};

  /// Error state per period
  final Map<String, String?> _errorStates = {};

  // ✅ Real-time listeners per period
  final Map<String, StreamSubscription<QuerySnapshot>> _periodListeners = {};

  // ✅ Track period date ranges
  final Map<String, _PeriodRange> _periodRanges = {};

  // ============================================================
  // GETTERS
  // ============================================================

  /// Get transactions for a specific period.
  ///
  /// E110: by default επιστρέφονται μόνο κινήσεις που έχουν εφαρμοστεί.
  /// Οι εκκρεμείς προγραμματισμένες (`is_scheduled && !is_executed`) δεν
  /// μετράνε σε κανένα σύνολο· επιστρέφονται μόνο με ρητό opt-in.
  List<TransactionModel> getTransactionsForPeriod(
    String period, {
    bool includePendingScheduled = false,
  }) {
    final cached = _periodCache[period] ?? const <TransactionModel>[];
    if (includePendingScheduled) return cached;
    return cached.where((t) => !t.isPendingScheduled).toList(growable: false);
  }

  /// Test-only: γεμίζει το cache μιας περιόδου χωρίς Firebase.
  @visibleForTesting
  void seedPeriodCacheForTest(
    String period,
    List<TransactionModel> transactions,
  ) {
    _periodCache[period] = List<TransactionModel>.of(transactions);
  }

  /// Test-only: ορίζει range/loading/error και, προαιρετικά, έναν αδρανή
  /// listener ώστε να ελέγχεται το [isPeriodReady] χωρίς Firebase.
  @visibleForTesting
  void seedPeriodReadinessForTest(
    String period, {
    required DateTime start,
    required DateTime end,
    bool loading = false,
    String? error,
    bool withListener = true,
  }) {
    _periodRanges[period] = _PeriodRange(start, end);
    _loadingStates[period] = loading;
    _errorStates[period] = error;
    if (withListener) {
      _periodListeners.putIfAbsent(
        period,
        () => const Stream<QuerySnapshot>.empty().listen((_) {}),
      );
    }
  }

  /// Test-only: πόσοι κάτοχοι κρατούν το [period] αυτή τη στιγμή.
  @visibleForTesting
  int leaseHoldersForTest(String period) => _periodLeases.holdersOf(period);

  /// Check if a period is currently loading
  bool isLoadingPeriod(String period) {
    return _loadingStates[period] ?? false;
  }

  /// Get error for a period
  String? getErrorForPeriod(String period) {
    return _errorStates[period];
  }

  /// Check if period is cached
  bool isPeriodCached(String period) {
    return _periodCache.containsKey(period);
  }

  /// Get current period
  String? get currentPeriod => _currentPeriod;

  /// Check if period has active listener
  bool hasActiveListener(String period) {
    return _periodListeners.containsKey(period);
  }

  /// E101: το dataset της περιόδου είναι έτοιμο για υπολογισμούς spent.
  /// Αληθές μόνο όταν υπάρχει ενεργός listener, το cache έχει περιεχόμενο
  /// και το αποθηκευμένο εύρος ταιριάζει ακριβώς με το ζητούμενο.
  /// E119: δεν είναι έτοιμο όσο φορτώνει ή έχει σφάλμα, ώστε μετά το
  /// άνοιγμα περιόδου να μη χρησιμοποιείται παλιό cache πριν το snapshot.
  bool isPeriodReady(String period, DateTime start, DateTime end) {
    if (isLoadingPeriod(period)) return false;
    if (getErrorForPeriod(period) != null) return false;
    if (!hasActiveListener(period)) return false;
    if (!isPeriodCached(period)) return false;
    final range = _periodRanges[period];
    if (range == null) return false;
    return range.start == start && range.end == end;
  }

  // ============================================================
  // DATA LOADING WITH REAL-TIME LISTENER
  // ============================================================

  /// Load transactions for a period with real-time updates
  Future<void> loadPeriod(
      String period,
      DateTime startDate,
      DateTime endDate,
      ) async {
    final uid = userId.trim();

    DebugConfig.print(
      'TP ▶️ loadPeriod userId=$uid period=$period start=$startDate end=$endDate',
    );

    // ✅ Guard: αν λείπει uid (π.χ. μετά από logout), μην ξεκινάς listener
    if (uid.isEmpty) {
      _loadingStates[period] = false;
      _errorStates[period] = 'Missing userId for TransactionsProvider';
      _currentPeriod = period;
      DebugConfig.print('⚠️ TransactionsProvider: missing userId, listener not started');
      if (!_disposed) notifyListeners();
      return;
    }

    // ✅ Αν υπάρχει ήδη listener, έλεγξε αν άλλαξε το range
    final existingRange = _periodRanges[period];
    final hasListener = _periodListeners.containsKey(period);

    final rangeChanged =
        existingRange == null || existingRange.start != startDate || existingRange.end != endDate;

    if (hasListener && !rangeChanged) {
      DebugConfig.print('TP 🎧 already has listener for period=$period (same range)');

      // ✅ εδώ δεν άλλαξαν δεδομένα, άρα ΔΕΝ χρειάζεται notifyListeners().
      _currentPeriod = period;
      return;
    }

    // ✅ Αν άλλαξε range και υπάρχει listener, κάνε restart
    if (hasListener && rangeChanged) {
      DebugConfig.print('TP 🔁 range changed for period=$period → restarting listener');

      try {
        await _periodListeners[period]?.cancel();
      } catch (_) {}
      _periodListeners.remove(period);

      _periodCache.remove(period);
      _loadingStates.remove(period);
      _errorStates.remove(period);
    }

    // ✅ Store/update period range
    _periodRanges[period] = _PeriodRange(startDate, endDate);

    // Set loading state
    _loadingStates[period] = true;
    _errorStates[period] = null;
    _currentPeriod = period;
    if (!_disposed) notifyListeners();

    try {
      DebugConfig.print('📊 TransactionsProvider: Setting up listener for $period...');

      // ✅ Setup real-time listener
      final listener = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('transactions')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('date', isLessThan: Timestamp.fromDate(endDate.add(const Duration(days: 1))))
          .where('deleted', isEqualTo: false)
          .snapshots()
          .listen(
            (snapshot) => _onPeriodDataChanged(period, snapshot),
        onError: (error) => _onPeriodError(period, error),
      );

      _periodListeners[period] = listener;

      DebugConfig.print('✅ TransactionsProvider: Listener setup complete for $period');
    } catch (e) {
      DebugConfig.print('❌ TransactionsProvider: Error setting up listener for $period: $e');
      _errorStates[period] = 'Αποτυχία φόρτωσης συναλλαγών. Δοκιμάστε ξανά.';
      _loadingStates[period] = false;
      if (!_disposed) notifyListeners();
    }
  }

  // ============================================================
  // REAL-TIME CALLBACKS
  // ============================================================

  /// Handle real-time data changes
  void _onPeriodDataChanged(String period, QuerySnapshot snapshot) {
    if (_disposed) return;

    try {
      DebugConfig.print('TP 🔔 snapshot received for period=$period docs=${snapshot.docs.length}');

      // ✅ Το cache κρατά ΟΛΑ τα docs (και μελλοντικά/εκκρεμή).
      // Το φίλτρο εφαρμόζεται στην ανάγνωση (getTransactionsForPeriod, E110).
      final transactions = snapshot.docs.map((doc) => TransactionModel.fromFirestore(doc)).toList();

      DebugConfig.print('TP ✅ snapshot mapped count=${transactions.length}');

      // Sort by date descending
      transactions.sort((a, b) => b.date.compareTo(a.date));

      // Update cache
      _periodCache[period] = transactions;

      DebugConfig.print(
        '✅ TransactionsProvider: Updated ${transactions.length} transactions for $period',
      );

      _loadingStates[period] = false;
      _errorStates[period] = null;

      // ✅ Notify listeners so charts update
      notifyListeners();
    } catch (e) {
      DebugConfig.print('❌ Error processing snapshot for $period: $e');
      _onPeriodError(period, e);
    }
  }

  /// Handle listener errors
  void _onPeriodError(String period, Object error) {
    if (_disposed) return;

    final msg = error.toString();
    final isPermissionDenied =
        msg.contains('permission-denied') || msg.contains('PERMISSION_DENIED');

    // ✅ Logout / no-permission scenario:
    // σταμάτα τον συγκεκριμένο listener για να μη “σφυροκοπάει” με errors
    if (isPermissionDenied) {
      DebugConfig.print(
        '⚠️ TransactionsProvider: permission-denied for period=$period -> stopping listener',
      );

      // stop listener
      try {
        _periodListeners[period]?.cancel();
      } catch (_) {}
      _periodListeners.remove(period);

      // clear cache + range for that period (ώστε σε νέο login να ξαναφορτώσει σωστά)
      _periodCache.remove(period);
      _periodRanges.remove(period);

      _loadingStates[period] = false;

      // προαιρετικά: μην “κοκκινίζεις” UI σε logout
      _errorStates[period] = null;

      notifyListeners();
      return;
    }

    DebugConfig.print('❌ TransactionsProvider: Listener error for $period: $error');
    _errorStates[period] = 'Αποτυχία φόρτωσης συναλλαγών. Δοκιμάστε ξανά.';
    _loadingStates[period] = false;
    notifyListeners();
  }

  // ============================================================
  // PUBLIC CONTROL
  // ============================================================

  /// E118: κρατά lease για το [period] και εξασφαλίζει listener για το εύρος.
  ///
  /// Αν το κλειδί έχει ήδη κάτοχο, ο listener δεν ξανανοίγει (το
  /// `loadPeriod` είναι idempotent για ίδιο εύρος). Ο κάτοχος πρέπει να
  /// καλέσει `lease.release()` όταν φύγει από τη σελίδα/tab.
  PeriodLease retainPeriod(
    String period,
    DateTime startDate,
    DateTime endDate,
  ) {
    final lease = _periodLeases.acquire(period);
    DebugConfig.print(
      'TP 📌 retain period=$period holders=${_periodLeases.holdersOf(period)}',
    );
    unawaited(loadPeriod(period, startDate, endDate));
    return lease;
  }

  /// E118: απελευθερώνει ένα lease για το [period].
  ///
  /// Ο listener σταματά μόνο όταν φύγει ο τελευταίος κάτοχος· το cache
  /// μένει ώστε η επιστροφή στη σελίδα να δείχνει αμέσως τα προηγούμενα
  /// δεδομένα. Αν ο provider έχει ήδη disposed, δεν κάνει τίποτα.
  void releasePeriod(String period) {
    if (_disposed) return;
    _periodLeases.release(period);
  }

  void _onPeriodLeaseReleased(String period, int remaining, bool isLast) {
    DebugConfig.print(
      'TP 📤 release period=$period holders=$remaining last=$isLast',
    );
    if (isLast) _stopPeriodListener(period);
  }

  void _stopPeriodListener(String period) {
    if (_disposed) return;

    // Πρώτα αφαιρείται από τον χάρτη, ώστε ένα νέο retain να μη βρει
    // listener που μόλις ακυρώνεται.
    final subscription = _periodListeners.remove(period);
    if (subscription != null) {
      unawaited(_cancelQuietly(subscription));
    }

    _periodRanges.remove(period);
    _loadingStates.remove(period);
    _errorStates.remove(period);

    DebugConfig.print('TP 🔇 last lease released, stopped period=$period');

    // Το notify αναβάλλεται σε microtask: το release μπορεί να τρέξει μέσα
    // στο dispose ενός widget (π.χ. αφαίρεση γραφήματος), όπου ένα άμεσο
    // notifyListeners θα έσπαγε το build phase.
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
  }

  Future<void> _cancelQuietly(
    StreamSubscription<QuerySnapshot> subscription,
  ) async {
    try {
      await subscription.cancel();
    } catch (_) {}
  }

  /// Reload current period (cancel and restart listener)
  Future<void> reloadCurrentPeriod(DateTime startDate, DateTime endDate) async {
    if (_currentPeriod == null) return;

    try {
      await _periodListeners[_currentPeriod]?.cancel();
    } catch (_) {}
    _periodListeners.remove(_currentPeriod);

    _periodCache.remove(_currentPeriod);

    await loadPeriod(_currentPeriod!, startDate, endDate);
  }

  /// Stop listening to a period (cleanup)
  Future<void> stopListeningToPeriod(String period) async {
    // E118: πρώτα αφαιρείται από τον χάρτη, πριν το await της ακύρωσης,
    // ώστε ένα νέο retain να μη δει listener που μόλις ακυρώνεται.
    final subscription = _periodListeners.remove(period);
    _periodRanges.remove(period);
    if (subscription != null) {
      try {
        await subscription.cancel();
      } catch (_) {}
    }
    DebugConfig.print('TP 🔇 stopped listener for period=$period');
  }

  // ============================================================
  // FILTERING HELPERS (for charts)
  // ============================================================

  /// Common filter helper to avoid duplicated filters in pages
  /// Notes:
  /// - provider returns the period cache (already sorted by date desc)
  /// - categories provider is NOT imported here, so we accept a callback to resolve category type.
  List<TransactionModel> getFilteredTransactionsForPeriod(
      String period, {
        bool includeTransfers = false,
        bool includeFuture = true,
        bool includePendingScheduled = false,
        DateTime? nowOverride,
        DateTime? from,
        DateTime? to,
        Set<String>? accountIds,
        Set<String>? categoryIds,
        Set<String>? subcategoryIds,
        Set<String> withoutSubcategoryCategoryIds = const <String>{},
        Set<String> orphanSubcategoryCategoryIds = const <String>{},
        String? movementType, // 'income' | 'expense'
        String? Function(String categoryId)? categoryTypeOf,
      }) {
    final txs = getTransactionsForPeriod(
      period,
      includePendingScheduled: includePendingScheduled,
    );
    final now = nowOverride ?? DateTime.now();

    return txs.where((t) {
      // transfers
      if (!includeTransfers && t.isTransfer) return false;

      // future
      if (!includeFuture && t.date.isAfter(now)) return false;

      // optional from/to (inclusive)
      if (from != null && t.date.isBefore(from)) return false;
      if (to != null && t.date.isAfter(to)) return false;

      // account filter
      if (accountIds != null && accountIds.isNotEmpty) {
        if (!accountIds.contains(t.accountId)) return false;
      }

      final catId = t.categoryId;

      // movement type filter (needs categoryTypeOf)
      if (movementType != null) {
        if (catId == null) return false;
        final ct = categoryTypeOf?.call(catId);
        if (ct == null) return false;
        if (ct != movementType) return false;
      }

      // selected categories
      if (categoryIds != null && categoryIds.isNotEmpty) {
        if (catId == null || !categoryIds.contains(catId)) return false;
      }

      // selected subcategories (and «χωρίς υποκατηγορία» per category)
      final hasSubcategoryFilter =
          (subcategoryIds?.isNotEmpty ?? false) ||
          withoutSubcategoryCategoryIds.isNotEmpty ||
          orphanSubcategoryCategoryIds.isNotEmpty;
      if (hasSubcategoryFilter) {
        final matches = SubcategoryPolicy.matchesSelection(
          subcategoryId: t.subcategoryId,
          categoryId: catId,
          subcategoryIds: subcategoryIds ?? const <String>{},
          withoutSubcategoryCategoryIds: withoutSubcategoryCategoryIds,
          orphanSubcategoryCategoryIds: orphanSubcategoryCategoryIds,
        );
        if (!matches) return false;
      }

      return true;
    }).toList();
  }

  /// Get income transactions for period
  List<TransactionModel> getIncomeTransactions(
      String period,
      Map<String, String> categoryTypes, // categoryId → type
      ) {
    final transactions = getTransactionsForPeriod(period);
    return transactions.where((t) {
      if (t.isTransfer) return false;
      final categoryType = t.categoryId != null ? categoryTypes[t.categoryId] : null;
      return categoryType == 'income';
    }).toList();
  }

  /// Get expense transactions for period
  List<TransactionModel> getExpenseTransactions(
      String period,
      Map<String, String> categoryTypes, // categoryId → type
      ) {
    final transactions = getTransactionsForPeriod(period);
    return transactions.where((t) {
      if (t.isTransfer) return false;
      final categoryType = t.categoryId != null ? categoryTypes[t.categoryId] : null;
      return categoryType == 'expense';
    }).toList();
  }

  /// Get transfer transactions for period
  List<TransactionModel> getTransferTransactions(String period) {
    final transactions = getTransactionsForPeriod(period);
    return transactions.where((t) => t.isTransfer).toList();
  }

  /// Get transactions by category
  List<TransactionModel> getTransactionsByCategory(
      String period,
      String categoryId,
      ) {
    final transactions = getTransactionsForPeriod(period);
    return transactions.where((t) => t.categoryId == categoryId).toList();
  }

  /// Get transactions by subcategory
  List<TransactionModel> getTransactionsBySubcategory(
      String period,
      String categoryId,
      String subcategoryId,
      ) {
    final transactions = getTransactionsForPeriod(period);
    return transactions.where((t) => t.categoryId == categoryId && t.subcategoryId == subcategoryId)
        .toList();
  }

  /// Get transactions by account
  List<TransactionModel> getTransactionsByAccount(
      String period,
      String accountId,
      ) {
    final transactions = getTransactionsForPeriod(period);
    return transactions.where((t) => t.accountId == accountId).toList();
  }

  // ============================================================
  // AGGREGATION HELPERS (for charts)
  // ============================================================

  /// Calculate total income for period
  double getTotalIncome(
      String period,
      Map<String, String> categoryTypes,
      ) {
    final incomeTransactions = getIncomeTransactions(period, categoryTypes);
    final total = incomeTransactions.fold(0.0, (total, t) => total + t.amount);
    return CurrencyFormatter.round(total);
  }

  /// Calculate total expense for period
  double getTotalExpense(
      String period,
      Map<String, String> categoryTypes,
      ) {
    final expenseTransactions = getExpenseTransactions(period, categoryTypes);
    final total = expenseTransactions.fold(0.0, (total, t) => total + t.amount.abs());
    return CurrencyFormatter.round(total);
  }

  /// Group transactions by category with totals
  Map<String, double> groupByCategory(
      String period,
      String categoryType, // 'income' or 'expense'
      Map<String, String> categoryTypes,
      ) {
    final transactions = categoryType == 'income'
        ? getIncomeTransactions(period, categoryTypes)
        : getExpenseTransactions(period, categoryTypes);

    final Map<String, double> totals = {};

    for (final t in transactions) {
      if (t.categoryId == null) continue;
      totals[t.categoryId!] = CurrencyFormatter.round((totals[t.categoryId!] ?? 0.0) + t.amount.abs());
    }

    return totals;
  }

  /// Group transactions by subcategory with totals
  Map<String, double> groupBySubcategory(
      String period,
      String categoryId,
      ) {
    final transactions = getTransactionsByCategory(period, categoryId);

    final Map<String, double> totals = {};

    for (final t in transactions) {
      if (t.subcategoryId == null) continue;
      totals[t.subcategoryId!] = CurrencyFormatter.round((totals[t.subcategoryId!] ?? 0.0) + t.amount.abs());
    }

    return totals;
  }

  // ============================================================
  // CACHE MANAGEMENT
  // ============================================================

  /// Clear cache for a specific period (and stop listener)
  Future<void> clearPeriodCache(String period) async {
    await stopListeningToPeriod(period);
    _periodCache.remove(period);
    _loadingStates.remove(period);
    _errorStates.remove(period);
    if (!_disposed) notifyListeners();
  }

  /// Clear all cache (and stop all listeners)
  Future<void> clearAllCache() async {
    // Cancel all listeners
    for (final listener in _periodListeners.values) {
      try {
        await listener.cancel();
      } catch (_) {}
    }

    _periodListeners.clear();
    _periodRanges.clear();
    _periodCache.clear();
    _loadingStates.clear();
    _errorStates.clear();
    _periodLeases.releaseAll();
    _currentPeriod = null;
    if (!_disposed) notifyListeners();
  }

  /// Get cache statistics (for debugging)
  Map<String, dynamic> getCacheStats() {
    return {
      'cached_periods': _periodCache.keys.toList(),
      'active_listeners': _periodListeners.keys.toList(),
      'current_period': _currentPeriod,
      'total_transactions':
      _periodCache.values.fold<int>(0, (total, list) => total + list.length),
    };
  }

  @override
  void dispose() {
    _disposed = true;

    for (final listener in _periodListeners.values) {
      try {
        listener.cancel();
      } catch (_) {}
    }

    _periodListeners.clear();
    _periodRanges.clear();
    _periodCache.clear();
    _loadingStates.clear();
    _errorStates.clear();
    _periodLeases.releaseAll();
    super.dispose();
  }
}

// ============================================================
// HELPER CLASSES
// ============================================================

class _PeriodRange {
  final DateTime start;
  final DateTime end;

  _PeriodRange(this.start, this.end);
}
