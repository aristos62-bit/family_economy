// ============================================================
// FILE: movement_sum_policy.dart
// Path: lib/core/utils/movement_sum_policy.dart
// Ρόλος: ΕΝΑ σημείο αλήθειας (SPoT) για κάθε άθροισμα κίνησης (E127).
// - «Τι είδους είναι η κίνηση;» → kindOf (doc → πρόσημο).
// - «Μετράει στο σύνολο που ζητά η σελίδα;» → counts (ένας κανόνας ένταξης).
// - «Πόσο είναι το άθροισμα;» → sum / byCategory / bySubcategory / byMonthOfYear / byDay.
// - Μητρώο επιφανειών (MovementSurface) με τις σταθερές επιλογές κάθε σημείου.
// Καθαρό Dart: χωρίς Flutter/Firebase/I-O. Οι κανόνες δεν αντιγράφονται —
// καλούνται τα υπάρχοντα (SubcategoryPolicy, Stats3Policy, AccountBalanceRules).
// ============================================================

import 'package:family_economy/core/utils/account_balance.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/stats3_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';

/// Είδος κίνησης — από το doc, ποτέ ανά κατηγορία.
enum MovementKind { income, expense, transfer }

/// Πώς αντιμετωπίζονται οι μελλοντικές κινήσεις.
enum MovementFutureMode {
  /// Μέσα (όπως τα γραφήματα και ο προϋπολογισμός).
  include,

  /// Έξω όσες είναι μετά το «τώρα» (ώρα, όπως το stats/report).
  excludeAfterNow,

  /// Έξω όσες είναι μετά τη σημερινή ημερολογιακή ημέρα (stats3/stats4).
  excludeAfterToday,
}

/// Τι άθροισμα ζητά η επιφάνεια: καθαρό (με πρόσημο) ή μικτό (απόλυτα).
enum MovementSumMode { net, gross }

/// Ελάχιστο συμβόλαιο κίνησης — το `TransactionModel` το υλοποιεί.
abstract interface class Movement {
  String get id;
  double get amount;
  DateTime get date;
  String get accountId;
  String? get categoryId;
  String? get subcategoryId;
  String? get transferGroupId;

  /// Ακατέργαστο `transaction_type` του doc (null = λείπει).
  String? get rawType;
  bool get isScheduled;
  bool get isExecuted;
}

/// Επιφάνειες αθροίσματος — μία εγγραφή ανά σημείο της εφαρμογής.
enum MovementSurface {
  graf1Income,
  graf1Expense,
  statsReport,
  tagStats,
  stats2,
  stats3,
  stats4,
  budgets,
  monthlyTrend,
  graf2Categories,
  graf3Categories,
  graf5Subcategories,
  graf6List,
  calendarMonth,
  inputBudgetOn,
  inputBudgetOff,
}

/// Σταθερές επιλογές μιας επιφάνειας. Οι σελίδες δεν τις παρακάμπτουν.
class MovementSurfaceSpec {
  const MovementSurfaceSpec({
    required this.futureMode,
    this.kinds = const <MovementKind>{},
    this.mode = MovementSumMode.net,
    this.includeTransfers = false,
    this.catalogRestricted = false,
    this.categoryRequiredWithKind = false,
    this.positiveOnly = false,
  });

  final MovementFutureMode futureMode;
  final Set<MovementKind> kinds;
  final MovementSumMode mode;
  final bool includeTransfers;

  /// Περιορισμός στον ορατό κατάλογο (`allowedCategoryIds`).
  final bool catalogRestricted;

  /// Όταν υπάρχει φίλτρο είδους, απαιτείται κατηγορία (όπως σήμερα στο report).
  final bool categoryRequiredWithKind;

  /// Μόνο κινήσεις με θετικό ποσό (input budget «μόνο έσοδα»).
  final bool positiveOnly;
}

/// Δυναμικές επιλογές που δίνει η σελίδα πάνω στις σταθερές της επιφάνειας.
class MovementSumOptions {
  const MovementSumOptions({
    required this.mode,
    this.futureMode = MovementFutureMode.include,
    this.includeTransfers = false,
    this.includePendingScheduled = false,
    this.now,
    this.from,
    this.to,
    this.accountIds = const <String>{},
    this.categoryIds = const <String>{},
    this.subcategoryIds = const <String>{},
    this.withoutSubcategoryCategoryIds = const <String>{},
    this.orphanSubcategoryCategoryIds = const <String>{},
    this.kinds = const <MovementKind>{},
    this.allowedCategoryIds,
    this.categoryRequiredWithKind = false,
    this.positiveOnly = false,
  });

  final MovementSumMode mode;
  final MovementFutureMode futureMode;
  final bool includeTransfers;
  final bool includePendingScheduled;
  final DateTime? now;
  final DateTime? from;
  final DateTime? to;

  /// null ή κενό = κανένας περιορισμός.
  final Set<String> accountIds;
  final Set<String> categoryIds;
  final Set<String> subcategoryIds;
  final Set<String> withoutSubcategoryCategoryIds;
  final Set<String> orphanSubcategoryCategoryIds;

  /// null ή κενό = όλα τα είδη.
  final Set<MovementKind> kinds;

  /// Ορατός κατάλογος. `null` = κανένας περιορισμός· **κενό σύνολο = τίποτα δεν περνά**
  /// (ο κατάλογος δεν έχει φορτώσει ακόμη).
  final Set<String>? allowedCategoryIds;

  /// Απαιτεί κατηγορία όταν εφαρμόζεται φίλτρο είδους.
  final bool categoryRequiredWithKind;

  /// Μόνο θετικά ποσά.
  final bool positiveOnly;
}

/// Αποτέλεσμα αθροίσματος — μία στρογγυλοποίηση, στο τέλος.
class MovementTotal {
  const MovementTotal({
    required this.mode,
    required this.netCents,
    required this.grossCents,
    required this.count,
    required this.netByKind,
    required this.grossByKind,
    required this.countByKind,
  });

  final MovementSumMode mode;
  final int netCents;
  final int grossCents;
  final int count;
  final Map<MovementKind, int> netByKind;
  final Map<MovementKind, int> grossByKind;
  final Map<MovementKind, int> countByKind;

  int get valueCents =>
      mode == MovementSumMode.gross ? grossCents : netCents;

  /// Ποσό σε ευρώ για εμφάνιση/εξαγωγή (στρογγυλοποιημένο μία φορά).
  double get amount => CurrencyFormatter.round(valueCents / 100);

  double get net => CurrencyFormatter.round(netCents / 100);
  double get gross => CurrencyFormatter.round(grossCents / 100);

  int netCentsOf(MovementKind kind) => netByKind[kind] ?? 0;
  int grossCentsOf(MovementKind kind) => grossByKind[kind] ?? 0;
  int countOf(MovementKind kind) => countByKind[kind] ?? 0;

  double netOf(MovementKind kind) =>
      CurrencyFormatter.round(netCentsOf(kind) / 100);
  double grossOf(MovementKind kind) =>
      CurrencyFormatter.round(grossCentsOf(kind) / 100);
}

/// Ένα σημείο αλήθειας για τα αθροίσματα κινήσεων.
class MovementSumPolicy {
  MovementSumPolicy._();

  /// Κλειδί bucket για υποκατηγορία που δεν υπάρχει πλέον στον κατάλογο.
  static const String orphanSubcategoryBucketId = '__orphan__';

  /// Μητρώο: σταθερές επιλογές ανά σημείο (καμία απόφαση στο call site).
  static const Map<MovementSurface, MovementSurfaceSpec> surfaces =
      <MovementSurface, MovementSurfaceSpec>{
    MovementSurface.graf1Income: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      kinds: <MovementKind>{MovementKind.income},
      mode: MovementSumMode.net,
      catalogRestricted: true,
    ),
    MovementSurface.graf1Expense: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      kinds: <MovementKind>{MovementKind.expense},
      mode: MovementSumMode.gross,
      catalogRestricted: true,
    ),
    MovementSurface.statsReport: MovementSurfaceSpec(
      futureMode: MovementFutureMode.excludeAfterNow,
      mode: MovementSumMode.net,
      categoryRequiredWithKind: true,
    ),
    MovementSurface.tagStats: MovementSurfaceSpec(
      futureMode: MovementFutureMode.excludeAfterNow,
      mode: MovementSumMode.net,
      categoryRequiredWithKind: true,
    ),
    MovementSurface.stats2: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      kinds: <MovementKind>{MovementKind.expense},
      mode: MovementSumMode.gross,
      catalogRestricted: true,
    ),
    MovementSurface.stats3: MovementSurfaceSpec(
      futureMode: MovementFutureMode.excludeAfterToday,
      mode: MovementSumMode.gross,
      catalogRestricted: true,
    ),
    MovementSurface.stats4: MovementSurfaceSpec(
      futureMode: MovementFutureMode.excludeAfterToday,
      kinds: <MovementKind>{MovementKind.expense},
      mode: MovementSumMode.gross,
      catalogRestricted: true,
    ),
    MovementSurface.budgets: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      kinds: <MovementKind>{MovementKind.expense},
      mode: MovementSumMode.gross,
    ),
    MovementSurface.monthlyTrend: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      mode: MovementSumMode.gross,
    ),
    MovementSurface.graf2Categories: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      kinds: <MovementKind>{MovementKind.income},
      mode: MovementSumMode.gross,
      catalogRestricted: true,
    ),
    MovementSurface.graf3Categories: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      kinds: <MovementKind>{MovementKind.expense},
      mode: MovementSumMode.gross,
      catalogRestricted: true,
    ),
    MovementSurface.graf5Subcategories: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      mode: MovementSumMode.gross,
      catalogRestricted: true,
    ),
    MovementSurface.graf6List: MovementSurfaceSpec(
      futureMode: MovementFutureMode.excludeAfterNow,
      mode: MovementSumMode.gross,
      includeTransfers: true,
    ),
    MovementSurface.calendarMonth: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      mode: MovementSumMode.gross,
      catalogRestricted: true,
    ),
    MovementSurface.inputBudgetOn: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      mode: MovementSumMode.net,
      positiveOnly: true,
    ),
    MovementSurface.inputBudgetOff: MovementSurfaceSpec(
      futureMode: MovementFutureMode.include,
      kinds: <MovementKind>{MovementKind.income, MovementKind.expense},
      mode: MovementSumMode.net,
    ),
  };

  /// Χτίζει τις επιλογές μιας επιφάνειας.
  ///
  /// [catalog] είναι ο ορατός κατάλογος (όχι deleted, όχι hidden). Υποχρεωτικός
  /// για επιφάνειες με `catalogRestricted`· κενός κατάλογος σημαίνει «τίποτα».
  /// [kind] είναι η δυναμική επιλογή του χρήστη (report: Έσοδα/Έξοδα).
  static MovementSumOptions optionsFor(
    MovementSurface surface, {
    DateTime? now,
    DateTime? from,
    DateTime? to,
    Set<String> accountIds = const <String>{},
    Set<String> categoryIds = const <String>{},
    Set<String> subcategoryIds = const <String>{},
    Set<String> withoutSubcategoryCategoryIds = const <String>{},
    Set<String> orphanSubcategoryCategoryIds = const <String>{},
    Set<String> catalog = const <String>{},
    MovementKind? kind,
    bool includePendingScheduled = false,
  }) {
    final spec = surfaces[surface]!;
    final kinds = <MovementKind>{...spec.kinds};
    if (kind != null) kinds.add(kind);

    return MovementSumOptions(
      mode: spec.mode,
      futureMode: spec.futureMode,
      includeTransfers: spec.includeTransfers,
      includePendingScheduled: includePendingScheduled,
      now: now,
      from: from,
      to: to,
      accountIds: accountIds,
      categoryIds: categoryIds,
      subcategoryIds: subcategoryIds,
      withoutSubcategoryCategoryIds: withoutSubcategoryCategoryIds,
      orphanSubcategoryCategoryIds: orphanSubcategoryCategoryIds,
      kinds: kinds,
      allowedCategoryIds: spec.catalogRestricted ? catalog : null,
      categoryRequiredWithKind: spec.categoryRequiredWithKind,
      positiveOnly: spec.positiveOnly,
    );
  }

  // ============================================================
  // ΚΑΝΟΝΑΣ ΕΙΔΟΥΣ
  // ============================================================

  /// Είδος κίνησης: μεταφορά → doc type → πρόσημο ποσού.
  ///
  /// Εφαρμόζεται **ανά κίνηση**: καμία εξάρτηση από σειρά λίστας, κατηγορία
  /// ή ειδική μεταχείριση ορφανών.
  static MovementKind kindOf(Movement movement) {
    if (movement.transferGroupId != null) return MovementKind.transfer;
    switch (movement.rawType) {
      case 'income':
        return MovementKind.income;
      case 'expense':
        return MovementKind.expense;
      case 'transfer':
        return MovementKind.transfer;
    }
    return movement.amount >= 0 ? MovementKind.income : MovementKind.expense;
  }

  // ============================================================
  // ΕΝΤΑΞΗ
  // ============================================================

  /// Μετράει η [movement] στο σύνολο που ορίζει το [options];
  static bool counts(Movement movement, MovementSumOptions options) =>
      _counts(movement, options, options.now ?? DateTime.now());

  static bool _counts(
    Movement movement,
    MovementSumOptions options,
    DateTime now,
  ) {
    // E110: εκκρεμής προγραμματισμένη — δεν έχει εφαρμοστεί.
    if (!options.includePendingScheduled &&
        AccountBalanceRules.isPending(
          isScheduled: movement.isScheduled,
          isExecuted: movement.isExecuted,
        )) {
      return false;
    }

    final kind = kindOf(movement);

    if (!options.includeTransfers && kind == MovementKind.transfer) {
      return false;
    }

    final kindsActive = options.kinds.isNotEmpty;
    if (kindsActive && !options.kinds.contains(kind)) return false;

    final categoryId = movement.categoryId;
    if (kindsActive &&
        options.categoryRequiredWithKind &&
        (categoryId == null || categoryId.isEmpty)) {
      return false;
    }

    switch (options.futureMode) {
      case MovementFutureMode.include:
        break;
      case MovementFutureMode.excludeAfterNow:
        if (movement.date.isAfter(now)) return false;
        break;
      case MovementFutureMode.excludeAfterToday:
        if (!Stats3Policy.isOnOrBeforeToday(movement.date, now)) return false;
        break;
    }

    if (options.from != null && movement.date.isBefore(options.from!)) {
      return false;
    }
    if (options.to != null && movement.date.isAfter(options.to!)) {
      return false;
    }

    if (options.accountIds.isNotEmpty &&
        !options.accountIds.contains(movement.accountId)) {
      return false;
    }

    final allowed = options.allowedCategoryIds;
    if (allowed != null) {
      if (categoryId == null || categoryId.isEmpty) return false;
      if (!allowed.contains(categoryId)) return false;
    }

    if (options.categoryIds.isNotEmpty) {
      if (categoryId == null || !options.categoryIds.contains(categoryId)) {
        return false;
      }
    }

    final hasSubcategoryFilter =
        options.subcategoryIds.isNotEmpty ||
            options.withoutSubcategoryCategoryIds.isNotEmpty ||
            options.orphanSubcategoryCategoryIds.isNotEmpty;
    if (hasSubcategoryFilter) {
      final matches = SubcategoryPolicy.matchesSelection(
        subcategoryId: movement.subcategoryId,
        categoryId: categoryId,
        subcategoryIds: options.subcategoryIds,
        withoutSubcategoryCategoryIds:
            options.withoutSubcategoryCategoryIds,
        orphanSubcategoryCategoryIds: options.orphanSubcategoryCategoryIds,
      );
      if (!matches) return false;
    }

    if (options.positiveOnly && movement.amount <= 0) return false;

    return true;
  }

  /// Οι κινήσεις που μετράνε, διατηρώντας τη σειρά εισόδου.
  static List<T> filter<T extends Movement>(
    Iterable<T> movements,
    MovementSumOptions options,
  ) {
    final now = options.now ?? DateTime.now();
    return <T>[
      for (final m in movements)
        if (_counts(m, options, now)) m,
    ];
  }

  // ============================================================
  // ΑΘΡΟΙΣΜΑΤΑ
  // ============================================================

  static MovementTotal sum(
    Iterable<Movement> movements,
    MovementSumOptions options,
  ) {
    final now = options.now ?? DateTime.now();
    var netCents = 0;
    var grossCents = 0;
    var count = 0;
    final netByKind = <MovementKind, int>{};
    final grossByKind = <MovementKind, int>{};
    final countByKind = <MovementKind, int>{};

    for (final m in movements) {
      if (!_counts(m, options, now)) continue;

      final kind = kindOf(m);
      final cents = AccountBalanceRules.centsOf(m.amount);

      netCents += cents;
      grossCents += cents.abs();
      count++;

      netByKind[kind] = (netByKind[kind] ?? 0) + cents;
      grossByKind[kind] = (grossByKind[kind] ?? 0) + cents.abs();
      countByKind[kind] = (countByKind[kind] ?? 0) + 1;
    }

    return MovementTotal(
      mode: options.mode,
      netCents: netCents,
      grossCents: grossCents,
      count: count,
      netByKind: netByKind,
      grossByKind: grossByKind,
      countByKind: countByKind,
    );
  }

  /// Άθροισμα ποσών (για γραμμές αναφοράς) — cents, μία στρογγυλοποίηση.
  static double sumAmounts(Iterable<double> amounts) {
    var cents = 0;
    for (final amount in amounts) {
      cents += AccountBalanceRules.centsOf(amount);
    }
    return CurrencyFormatter.round(cents / 100);
  }

  /// Άθροισμα ανά κατηγορία (μόνο κατηγορίες με έστω μία κίνηση).
  ///
  /// Το `amount` κάθε τιμής ακολουθεί το mode της επιφάνειας.
  static Map<String, MovementTotal> byCategory(
    Iterable<Movement> movements,
    MovementSumOptions options,
  ) {
    final grouped = <String, List<Movement>>{};
    for (final m in filter(movements, options)) {
      final categoryId = m.categoryId;
      if (categoryId == null || categoryId.isEmpty) continue;
      grouped.putIfAbsent(categoryId, () => <Movement>[]).add(m);
    }
    return <String, MovementTotal>{
      for (final entry in grouped.entries)
        entry.key: sum(entry.value, options),
    };
  }

  /// Άθροισμα ανά υποκατηγορία (buckets «χωρίς»/«ορφανή», όπως στο graf_5).
  ///
  /// Αν δοθεί [knownSubcategoryIds], ό,τι δεν περιέχεται σε αυτό μπαίνει στο
  /// [orphanSubcategoryBucketId]. Χωρίς αυτό, το κλειδί είναι το πραγματικό id.
  static Map<String, MovementTotal> bySubcategory(
    Iterable<Movement> movements,
    MovementSumOptions options, {
    String? categoryId,
    Set<String>? knownSubcategoryIds,
  }) {
    final grouped = <String, List<Movement>>{};
    for (final m in filter(movements, options)) {
      if (categoryId != null && m.categoryId != categoryId) continue;

      final subcategoryId = m.subcategoryId;
      String bucketId;
      if (SubcategoryPolicy.isWithoutSubcategory(subcategoryId)) {
        bucketId = SubcategoryPolicy.withoutSubcategoryKey;
      } else if (knownSubcategoryIds != null &&
          !knownSubcategoryIds.contains(subcategoryId)) {
        bucketId = orphanSubcategoryBucketId;
      } else {
        bucketId = subcategoryId!;
      }

      grouped.putIfAbsent(bucketId, () => <Movement>[]).add(m);
    }
    return <String, MovementTotal>{
      for (final entry in grouped.entries)
        entry.key: sum(entry.value, options),
    };
  }

  /// Άθροισμα ανά μήνα του έτους (πάντα 12 κλειδιά, 1..12).
  static Map<int, MovementTotal> byMonthOfYear(
    Iterable<Movement> movements,
    MovementSumOptions options,
  ) {
    final grouped = <int, List<Movement>>{
      for (var month = 1; month <= 12; month++) month: <Movement>[],
    };
    for (final m in filter(movements, options)) {
      grouped[m.date.month]!.add(m);
    }
    return <int, MovementTotal>{
      for (final entry in grouped.entries) entry.key: sum(entry.value, options),
    };
  }

  /// Άθροισμα ανά ημερολογιακή ημέρα.
  static Map<DateTime, MovementTotal> byDay(
    Iterable<Movement> movements,
    MovementSumOptions options,
  ) {
    final grouped = <DateTime, List<Movement>>{};
    for (final m in filter(movements, options)) {
      final day = DateTime(m.date.year, m.date.month, m.date.day);
      grouped.putIfAbsent(day, () => <Movement>[]).add(m);
    }
    return <DateTime, MovementTotal>{
      for (final entry in grouped.entries) entry.key: sum(entry.value, options),
    };
  }
}
