// ============================================================
// FILE: movement_sum_parity_test.dart
// Path: test/unit/core/utils/movement_sum_parity_test.dart
// Ρόλος: Γ2 — ισοδυναμία των παλιών αλγορίθμων με το MovementSumPolicy.
// Οι παλιοί αλγόριθμοι αντιγράφονται ΑΥΤΟΥΣΙΟΙ εδώ ως αναφορά (πριν
// αγγίξει ο κώδικας των σελίδων). Κάθε αναμενόμενη διαφορά δηλώνεται με όνομα.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/core/utils/stats3_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';

class ParityMovement implements Movement {
  ParityMovement({
    required this.id,
    required this.amount,
    required this.date,
    this.accountId = 'a1',
    this.categoryId,
    this.subcategoryId,
    this.transferGroupId,
    this.rawType,
    this.isScheduled = false,
    this.transactionType = 'expense',
  });

  @override
  final String id;
  @override
  final double amount;
  @override
  final DateTime date;
  @override
  final String accountId;
  @override
  final String? categoryId;
  @override
  final String? subcategoryId;
  @override
  final String? transferGroupId;
  @override
  final String? rawType;
  @override
  final bool isScheduled;
  @override
  bool get isExecuted => false;

  /// Παλιό μοντέλο: fallback 'expense' όταν λείπει το πεδίο.
  final String transactionType;

  bool get isTransfer => transferGroupId != null;

  bool get isPendingScheduled => isScheduled;

  bool get isExpenseMovement =>
      !isTransfer &&
      transactionType != 'transfer' &&
      transactionType != 'income';
}

double _round2(double v) => (v * 100).round() / 100;

// ------------------------------------------------------------
// ΠΑΛΙΟΙ ΑΛΓΟΡΙΘΜΟΙ (αναφορά — όπως ήταν στις σελίδες/providers)
// ------------------------------------------------------------

double oldTotalIncome(
  List<ParityMovement> txs,
  Map<String, String> categoryTypes,
) {
  final list = txs.where((t) {
    if (t.isTransfer) return false;
    if (t.isPendingScheduled) return false;
    final type = t.categoryId != null ? categoryTypes[t.categoryId] : null;
    return type == 'income';
  });
  return _round2(list.fold(0.0, (total, t) => total + t.amount));
}

double oldTotalExpense(
  List<ParityMovement> txs,
  Map<String, String> categoryTypes,
) {
  final list = txs.where((t) {
    if (t.isTransfer) return false;
    if (t.isPendingScheduled) return false;
    final type = t.categoryId != null ? categoryTypes[t.categoryId] : null;
    return type == 'expense';
  });
  return _round2(list.fold(0.0, (total, t) => total + t.amount.abs()));
}

List<ParityMovement> oldFiltered(
  List<ParityMovement> txs, {
  required DateTime now,
  DateTime? from,
  DateTime? to,
  Set<String> accountIds = const <String>{},
  Set<String> categoryIds = const <String>{},
  Set<String> subcategoryIds = const <String>{},
  Set<String> without = const <String>{},
  Set<String> orphan = const <String>{},
  String? movementType,
  required Map<String, String> categoryTypes,
  required Map<String, String> orphanCategoryTypes,
}) {
  return txs.where((t) {
    if (t.isTransfer) return false;
    if (t.isPendingScheduled) return false;
    if (t.date.isAfter(now)) return false;
    if (from != null && t.date.isBefore(from)) return false;
    if (to != null && t.date.isAfter(to)) return false;
    if (accountIds.isNotEmpty &&
        !accountIds.contains(t.accountId)) {
      return false;
    }

    final catId = t.categoryId;
    if (movementType != null) {
      if (catId == null) return false;
      final resolved = categoryTypes[catId] ?? orphanCategoryTypes[catId];
      if (resolved == null || resolved != movementType) return false;
    }
    if (categoryIds.isNotEmpty &&
        (catId == null || !categoryIds.contains(catId))) {
      return false;
    }
    final hasSubFilter = subcategoryIds.isNotEmpty ||
        without.isNotEmpty ||
        orphan.isNotEmpty;
    if (hasSubFilter &&
        !SubcategoryPolicy.matchesSelection(
          subcategoryId: t.subcategoryId,
          categoryId: catId,
          subcategoryIds: subcategoryIds,
          withoutSubcategoryCategoryIds: without,
          orphanSubcategoryCategoryIds: orphan,
        )) {
      return false;
    }
    return true;
  }).toList();
}

double oldStatsTotal(List<ParityMovement> rows) =>
    _round2(rows.fold(0.0, (sum, row) => sum + row.amount));

double oldStats2(
  List<ParityMovement> txs,
  Set<String> expenseCategoryIds,
) {
  final filtered = txs.where((t) {
    if (t.isTransfer) return false;
    if (t.categoryId == null) return false;
    if (!expenseCategoryIds.contains(t.categoryId)) return false;
    return t.amount < 0;
  });
  return _round2(filtered.fold(0.0, (sum, t) => sum + t.amount.abs()));
}

({double income, double expense}) oldStats3Month(
  List<ParityMovement> txs,
  Map<String, String> categoryTypes,
  int year,
  int month,
  DateTime now,
) {
  var income = 0.0;
  var expense = 0.0;
  for (final t in txs) {
    if (t.date.year != year || t.date.month != month) continue;
    if (!Stats3Policy.isOnOrBeforeToday(t.date, now)) continue;
    if (t.isTransfer) continue;
    final catId = t.categoryId;
    if (catId == null) continue;
    final type = categoryTypes[catId];
    if (type == 'income') {
      income += t.amount.abs();
    } else if (type == 'expense') {
      expense += t.amount.abs();
    }
  }
  return (income: _round2(income), expense: _round2(expense));
}

double oldBudgetSpent(
  List<ParityMovement> txs,
  bool Function(ParityMovement) matches,
) {
  var total = 0.0;
  for (final tx in txs) {
    if (!tx.isExpenseMovement) continue;
    if (!matches(tx)) continue;
    total += tx.amount.abs();
  }
  return _round2(total);
}

List<double> oldMonthlyTrend(
  List<ParityMovement> txs,
  int year,
  String? categoryId,
  String? subcategoryId,
) {
  final monthly = List<double>.filled(12, 0.0);
  if (categoryId != null) {
    for (final t in txs) {
      if (t.isTransfer) continue;
      if (t.isPendingScheduled) continue;
      if (t.date.year != year) continue;
      if (t.categoryId != categoryId) continue;
      if (subcategoryId != null && t.subcategoryId != subcategoryId) continue;
      monthly[t.date.month - 1] = monthly[t.date.month - 1] + t.amount.abs();
    }
  }
  return [for (final v in monthly) _round2(v)];
}

double oldGraf3Total(
  List<ParityMovement> txs,
  Map<String, String> categoryTypes,
) {
  final totals = <String, double>{};
  for (final t in txs) {
    if (t.isTransfer) continue;
    if (t.isPendingScheduled) continue;
    final categoryId = t.categoryId;
    if (categoryId == null || !categoryTypes.containsKey(categoryId)) continue;
    totals[categoryId] = (totals[categoryId] ?? 0.0) + t.amount.abs();
  }
  var total = 0.0;
  totals.forEach((_, v) {
    if (v > 0) total += v;
  });
  return _round2(total);
}

Map<String, double> oldGraf5Buckets(
  List<ParityMovement> txs,
  String selectedCategoryId,
  Map<String, double> subcategoryTotals,
) {
  for (final t in txs) {
    if (t.isTransfer) continue;
    if (t.categoryId != selectedCategoryId) continue;
    final bucket = SubcategoryPolicy.isWithoutSubcategory(t.subcategoryId)
        ? SubcategoryPolicy.withoutSubcategoryKey
        : t.subcategoryId!;
    final effective = subcategoryTotals.containsKey(bucket)
        ? bucket
        : MovementSumPolicy.orphanSubcategoryBucketId;
    subcategoryTotals[effective] =
        (subcategoryTotals[effective] ?? 0.0) + t.amount.abs();
  }
  return subcategoryTotals;
}

({double income, double expense}) oldCalendarDay(
  List<ParityMovement> txs,
  Map<String, String> categoryTypes,
  DateTime day,
) {
  var income = 0.0;
  var expense = 0.0;
  for (final tx in txs) {
    if (tx.isTransfer) continue;
    final type = tx.categoryId != null ? categoryTypes[tx.categoryId] : null;
    if (type != 'income' && type != 'expense') continue;
    if (tx.date.year != day.year ||
        tx.date.month != day.month ||
        tx.date.day != day.day) {
      continue;
    }
    if (type == 'income') {
      income += tx.amount.abs();
    } else {
      expense += tx.amount.abs();
    }
  }
  return (income: _round2(income), expense: _round2(expense));
}

double oldInputBudget(
  List<ParityMovement> txs, {
  String? accountId,
  required bool onlyIncome,
}) {
  var total = 0.0;
  for (final t in txs) {
    if (t.isTransfer) continue;
    if (t.isPendingScheduled) continue;
    if (accountId != null && t.accountId != accountId) continue;
    if (onlyIncome && t.amount <= 0) continue;
    total += t.amount;
  }
  return _round2(total);
}

// ------------------------------------------------------------
// SEED — μελλοντικές, εκκρεμείς, μεταφορές, ορφανή/κρυφή κατηγορία,
// ορφανή υποκατηγορία, λάθος πρόσημο, χωρίς τύπο, 3 δεκαδικά,
// τελευταία ημέρα προϋπολογισμού 23:59.
// ------------------------------------------------------------

final DateTime _now = DateTime(2026, 6, 15, 12);

final Map<String, String> _visibleTypes = {
  'catInc': 'income',
  'catExp': 'expense',
};

final List<ParityMovement> _seed = <ParityMovement>[
  // Κανονικές
  ParityMovement(
    id: 'i1',
    amount: 1000.00,
    date: DateTime(2026, 6, 1, 9),
    categoryId: 'catInc',
    subcategoryId: 'subInc',
    rawType: 'income',
    transactionType: 'income',
  ),
  ParityMovement(
    id: 'e1',
    amount: -200.00,
    date: DateTime(2026, 6, 2, 10),
    categoryId: 'catExp',
    subcategoryId: 'sub1',
    rawType: 'expense',
  ),
  // 3 δεκαδικά → έλεγχος στρογγυλοποίησης
  ParityMovement(
    id: 'e2',
    amount: -50.005,
    date: DateTime(2026, 6, 3, 10),
    categoryId: 'catExp',
    subcategoryId: 'sub1',
    rawType: 'expense',
  ),
  // Ορφανή (hidden) κατηγορία
  ParityMovement(
    id: 'o1',
    amount: -10.00,
    date: DateTime(2026, 6, 4, 10),
    categoryId: 'catGone',
    subcategoryId: 'sub1',
    rawType: 'expense',
  ),
  // Λάθος πρόσημο σε έξοδο (E127)
  ParityMovement(
    id: 'w2',
    amount: 12.00,
    date: DateTime(2026, 6, 5, 10),
    categoryId: 'catExp',
    subcategoryId: 'sub1',
    rawType: 'expense',
  ),
  // Τύπος doc ≠ τύπος κατηγορίας (E127)
  ParityMovement(
    id: 'w4',
    amount: -5.00,
    date: DateTime(2026, 6, 6, 10),
    categoryId: 'catInc',
    subcategoryId: 'subInc',
    rawType: 'expense',
    transactionType: 'expense',
  ),
  // Χωρίς transaction_type (πρόσημο)
  ParityMovement(
    id: 'n1',
    amount: 5.00,
    date: DateTime(2026, 6, 7, 10),
    categoryId: 'catInc',
    subcategoryId: 'subInc',
    transactionType: 'expense',
  ),
  // Μεταφορές
  ParityMovement(
    id: 't1',
    amount: -30.00,
    date: DateTime(2026, 6, 8, 10),
    transferGroupId: 'g1',
    rawType: 'transfer',
    transactionType: 'transfer',
  ),
  ParityMovement(
    id: 't2',
    amount: 30.00,
    date: DateTime(2026, 6, 8, 10),
    accountId: 'a2',
    transferGroupId: 'g1',
    rawType: 'transfer',
    transactionType: 'transfer',
  ),
  // Εκκρεμής προγραμματισμένη
  ParityMovement(
    id: 'p1',
    amount: 500.00,
    date: DateTime(2026, 6, 20),
    categoryId: 'catInc',
    subcategoryId: 'subInc',
    rawType: 'income',
    transactionType: 'income',
    isScheduled: true,
  ),
  // Μελλοντική άμεση
  ParityMovement(
    id: 'f1',
    amount: -70.00,
    date: DateTime(2026, 6, 18, 10),
    categoryId: 'catExp',
    subcategoryId: 'sub1',
    rawType: 'expense',
  ),
  // Χωρίς κατηγορία
  ParityMovement(
    id: 'c1',
    amount: -8.00,
    date: DateTime(2026, 6, 9, 10),
    rawType: 'expense',
  ),
  // Τελευταία ημέρα προϋπολογισμού 23:59
  ParityMovement(
    id: 'b1',
    amount: -3.33,
    date: DateTime(2026, 6, 30, 23, 59),
    categoryId: 'catExp',
    subcategoryId: 'sub1',
    rawType: 'expense',
  ),
  // Ορφανή υποκατηγορία
  ParityMovement(
    id: 'os1',
    amount: -2.50,
    date: DateTime(2026, 6, 10, 10),
    categoryId: 'catExp',
    subcategoryId: 'subGone',
    rawType: 'expense',
  ),
];

final Map<String, String> _orphanTypes = <String, String>{
  for (final t in _seed)
    if (t.categoryId != null &&
        !_visibleTypes.containsKey(t.categoryId) &&
        !t.isTransfer)
      t.categoryId!: t.amount >= 0 ? 'income' : 'expense',
};

void _expectCentsParity(
  double oldValue,
  MovementTotal neo, {
  required String reason,
  double extraTolerance = 0.0,
}) {
  final tolerance = 0.005 * neo.count + 0.001 + extraTolerance;
  expect(
    (oldValue - neo.amount).abs(),
    lessThanOrEqualTo(tolerance),
    reason: reason,
  );
}

void main() {
  group('graf_1 — getTotalIncome / getTotalExpense', () {
    test('ίδιο ποσό με ορατό κατάλογο', () {
      final catalog = _visibleTypes.keys.toSet();
      final income = MovementSumPolicy.sum(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.graf1Income,
          catalog: catalog,
        ),
      );
      final expense = MovementSumPolicy.sum(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.graf1Expense,
          catalog: catalog,
        ),
      );

      // Δηλωμένη διαφορά: w4 (catInc, doc type expense) — το παλιό το έβλεπε
      // έσοδο από την κατηγορία, το νέο έξοδο από το doc.
      _expectCentsParity(
        oldTotalIncome(_seed, _visibleTypes) + 5.0,
        income,
        reason: 'declared: graf1-doc-type-vs-category',
      );
      _expectCentsParity(
        oldTotalExpense(_seed, _visibleTypes) + 5.0,
        expense,
        reason: 'declared: graf1-doc-type-vs-category (expense)',
      );
      // Οι εκκρεμείς/μεταφορές/ορφανές μένουν έξω όπως πριν.
      expect(income.count, 2);
    });
  });

  group('stats_page / tag_stats — φιλτραρισμένο σύνολο', () {
    test('χωρίς φίλτρο είδους: ίδιο σύνολο (με πρόσημο)', () {
      final from = DateTime(2026, 6, 1);
      final to = DateTime(2026, 6, 30, 23, 59, 59);
      final oldRows = oldFiltered(
        _seed,
        now: _now,
        from: from,
        to: to,
        categoryTypes: _visibleTypes,
        orphanCategoryTypes: _orphanTypes,
      );
      final neo = MovementSumPolicy.sum(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.statsReport,
          now: _now,
          from: from,
          to: to,
        ),
      );

      _expectCentsParity(
        oldStatsTotal(oldRows),
        neo,
        reason: 'stats total',
      );
      expect(neo.count, oldRows.length);
    });

    test('φίλτρο είδους: ίδιο σύνολο (ορφανές από τύπο doc)', () {
      final from = DateTime(2026, 6, 1);
      final to = DateTime(2026, 6, 30, 23, 59, 59);
      final oldRows = oldFiltered(
        _seed,
        now: _now,
        from: from,
        to: to,
        movementType: 'expense',
        categoryTypes: _visibleTypes,
        orphanCategoryTypes: _orphanTypes,
      );
      final neo = MovementSumPolicy.sum(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.statsReport,
          now: _now,
          from: from,
          to: to,
          kind: MovementKind.expense,
        ),
      );

      // Δηλωμένη διαφορά: w4 (catInc, doc type expense) — το παλιό το έβλεπε
      // έσοδο από την κατηγορία, το νέο έξοδο από το doc.
      _expectCentsParity(
        oldStatsTotal(oldRows) - 5.0,
        neo,
        reason: 'declared: stats-doc-type-vs-category',
      );
    });

    test('φίλτρα λογαριασμού/κατηγορίας/υποκατηγορίας ίδια', () {
      final neo = MovementSumPolicy.sum(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.statsReport,
          now: _now,
          accountIds: {'a1'},
          categoryIds: {'catExp'},
          subcategoryIds: {'sub1'},
          withoutSubcategoryCategoryIds: {'catExp'},
        ),
      );
      final oldRows = oldFiltered(
        _seed,
        now: _now,
        accountIds: {'a1'},
        categoryIds: {'catExp'},
        subcategoryIds: {'sub1'},
        without: {'catExp'},
        categoryTypes: _visibleTypes,
        orphanCategoryTypes: _orphanTypes,
      );
      _expectCentsParity(
        oldStatsTotal(oldRows),
        neo,
        reason: 'stats subcategory filters',
      );
    });
  });

  group('stats2 — Μέσοι Όροι', () {
    test('ίδιο ποσό με κατηγορία εξόδου + είναι έξοδο', () {
      final neo = MovementSumPolicy.sum(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.stats2,
          now: _now,
          catalog: {'catExp'},
        ),
      );
      final old = oldStats2(_seed, {'catExp'});
      // Δηλωμένη διαφορά: το παλιό απαιτούσε amount < 0· w2 (+12, type expense,
      // catExp) έμπαινε εκτός, το νέο το μετράει ως έξοδο (E127, μόνο σε
      // ασυνεπή δεδομένα — βήμα 0: 0 τέτοια docs).
      expect(neo.amount - old, closeTo(12.0, 0.011),
          reason: 'declared: stats2-sign-guard');
      expect(neo.count - 1, greaterThan(0));
    });
  });

  group('stats3 — Σύνολα ανά Μήνα', () {
    test('κλειστοί μήνες ίδιοι (πλην τύπου doc ≠ κατηγορίας)', () {
      final neoMonths = MovementSumPolicy.byMonthOfYear(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.stats3,
          now: _now,
          catalog: _visibleTypes.keys.toSet(),
        ),
      );
      for (var month = 1; month <= 6; month++) {
        final old = oldStats3Month(
          _seed,
          _visibleTypes,
          2026,
          month,
          _now,
        );
        final neo = neoMonths[month]!;
        // Δηλωμένη διαφορά: w4 (catInc, type expense) — το παλιό το έβαζε
        // στα έσοδα, το νέο στα έξοδα.
        final expectedIncomeShift =
            (month == 6 && old.income > 0) ? 5.0 : 0.0;
        expect(
          neo.grossOf(MovementKind.income) + expectedIncomeShift,
          closeTo(old.income, 0.02),
          reason: 'stats3 income month=$month',
        );
        expect(
          neo.grossOf(MovementKind.expense) - expectedIncomeShift,
          closeTo(old.expense, 0.02),
          reason: 'stats3 expense month=$month',
        );
      }
    });
  });

  group('budgets — Spent από cache', () {
    test('ίδιο ποσό για έξοδα με matches (τελευταία ημέρα 23:59 μέσα)', () {
      bool matches(ParityMovement tx) {
        final startDate = DateTime(2026, 6, 1);
        final endExclusive = DateTime(2026, 7, 1);
        if (tx.date.isBefore(startDate)) return false;
        if (!tx.date.isBefore(endExclusive)) return false;
        if (tx.accountId != 'a1') return false;
        return tx.categoryId == 'catExp';
      }

      final old = oldBudgetSpent(_seed, matches);
      final neo = MovementSumPolicy.sum(
        _seed.where(matches),
        MovementSumPolicy.optionsFor(MovementSurface.budgets),
      );

      _expectCentsParity(old, neo, reason: 'budgets spent');
    });

    test('χωρίς τύπο + κατηγορία budget: δηλωμένη διαφορά', () {
      bool matches(ParityMovement tx) => tx.categoryId == 'catInc';
      final old = oldBudgetSpent(_seed, matches);
      final neo = MovementSumPolicy.sum(
        _seed.where(matches),
        MovementSumPolicy.optionsFor(MovementSurface.budgets),
      );
      // w4 (expense) 5 + n1 (default expense) 5 = 10 παλιό· νέο μόνο w4 = 5.
      expect(old, 10.0);
      expect(neo.amount, 5.0);
      expect(old - neo.amount, 5.0, reason: 'declared: budgets-missing-type');
    });
  });

  group('monthly_trend / graf_7', () {
    test('ίδια 12 σημεία', () {
      final old = oldMonthlyTrend(_seed, 2026, 'catExp', null);
      final neo = MovementSumPolicy.byMonthOfYear(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.monthlyTrend,
          from: DateTime(2026, 1, 1),
          to: DateTime(2026, 12, 31, 23, 59, 59),
          categoryIds: {'catExp'},
        ),
      );
      for (var i = 0; i < 12; i++) {
        final value = neo[i + 1]!.amount;
        expect(value, closeTo(old[i], 0.02), reason: 'month ${i + 1}');
      }
    });
  });

  group('graf_2 / graf_3 — πίτες κατηγοριών', () {
    test('graf_3: ίδιο σύνολο στις κατηγορίες εξόδων', () {
      const expenseTypes = {'catExp': 'expense'};
      final old = oldGraf3Total(_seed, expenseTypes);
      final neo = MovementSumPolicy.sum(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.graf3Categories,
          catalog: expenseTypes.keys.toSet(),
        ),
      );
      _expectCentsParity(old, neo, reason: 'graf3 total');
    });

    test('graf_2: δηλωμένη διαφορά doc-type-vs-category', () {
      const incomeTypes = {'catInc': 'income'};
      final old = oldGraf3Total(_seed, incomeTypes);
      final neo = MovementSumPolicy.sum(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.graf2Categories,
          catalog: incomeTypes.keys.toSet(),
        ),
      );
      // w4 (catInc, doc type expense) -5: το παλιό το έβαζε στα έσοδα.
      _expectCentsParity(
        old - 5.0,
        neo,
        reason: 'declared: graf2-doc-type-vs-category',
      );
    });
  });

  group('graf_5 — buckets υποκατηγοριών', () {
    test('ίδια buckets (χωρίς/ορφανή)', () {
      final known = {'sub1', 'subInc'};
      final old = oldGraf5Buckets(_seed, 'catExp', {
        SubcategoryPolicy.withoutSubcategoryKey: 0.0,
        'sub1': 0.0,
        'subInc': 0.0,
      });
      final neo = MovementSumPolicy.bySubcategory(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.graf5Subcategories,
          catalog: _visibleTypes.keys.toSet(),
        ),
        categoryId: 'catExp',
        knownSubcategoryIds: known,
      );

      for (final entry in old.entries) {
        final neoValue = neo[entry.key]?.amount ?? 0.0;
        expect(neoValue, closeTo(entry.value, 0.02), reason: entry.key);
      }
      expect(
        neo.keys.toSet().difference(old.keys.toSet()),
        isEmpty,
      );
    });
  });

  group('calendar — ημερήσια σύνολα', () {
    test('ίδια ημέρα (πλην τύπου doc ≠ κατηγορίας)', () {
      final neoDays = MovementSumPolicy.byDay(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.calendarMonth,
          catalog: _visibleTypes.keys.toSet(),
        ),
      );
      final day = DateTime(2026, 6, 2);
      final old = oldCalendarDay(_seed, _visibleTypes, day);
      final neo = neoDays[day]!;
      expect(neo.grossOf(MovementKind.expense), closeTo(old.expense, 0.01));

      final day6 = DateTime(2026, 6, 6);
      final old6 = oldCalendarDay(_seed, _visibleTypes, day6);
      final neo6 = neoDays[day6]!;
      expect(old6.income, 5.0);
      expect(neo6.grossOf(MovementKind.expense), 5.0);
      expect(
        neo6.grossOf(MovementKind.income),
        0.0,
        reason: 'declared: calendar-category-type-vs-doc',
      );
    });
  });

  group('graf_6 — λίστα λεπτομερειών', () {
    test('ίδιο σύνολο όταν δεν χτυπά το όριο 100', () {
      final options = MovementSumPolicy.optionsFor(
        MovementSurface.graf6List,
        now: _now,
      );
      final neo = MovementSumPolicy.filter(_seed, options);
      final old = _seed
          .where((t) => !t.isPendingScheduled && !t.date.isAfter(_now))
          .toList();
      expect(
        neo.map((m) => m.id).toSet(),
        old.map((m) => m.id).toSet(),
      );
      expect(neo.length, lessThan(100));
    });

    test('δηλωμένη διαφορά: φίλτρα πριν το όριο 100', () {
      final now = DateTime(2026, 6, 15, 12);
      final all = <ParityMovement>[
        // Η νεότερη κίνηση είναι εκκρεμής → πιάνει θέση στο limit 100.
        ParityMovement(
          id: 'pendingNewest',
          amount: -1,
          date: DateTime(2026, 6, 15, 11),
          categoryId: 'catExp',
          rawType: 'expense',
          isScheduled: true,
        ),
        for (var i = 0; i < 101; i++)
          ParityMovement(
            id: 'ok$i',
            amount: -1,
            date: DateTime(2026, 6, 14, 10).subtract(Duration(minutes: i)),
            categoryId: 'catExp',
            rawType: 'expense',
          ),
      ];
      // Παλιό: query limit 100 μετά η φίλτρα → χάνει μία πραγματική κίνηση.
      final oldQuery = all.take(100).where((t) => !t.isPendingScheduled).length;
      // Νέο: φίλτρα πρώτα, μετά όριο εμφάνισης.
      final neo = MovementSumPolicy.filter(
        all,
        MovementSumPolicy.optionsFor(
          MovementSurface.graf6List,
          now: now,
        ),
      ).take(100).length;
      expect(oldQuery, 99);
      expect(neo, 100, reason: 'declared: graf6-limit-order');
    });
  });

  group('input_budget — όριο προϋπολογισμού', () {
    test('ON (μόνο έσοδα) / OFF (καθαρό μη μεταφορών) ίδια', () {
      final on = MovementSumPolicy.sum(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.inputBudgetOn,
          accountIds: const <String>{'a1'},
        ),
      );
      final off = MovementSumPolicy.sum(
        _seed,
        MovementSumPolicy.optionsFor(
          MovementSurface.inputBudgetOff,
          accountIds: const <String>{'a1'},
        ),
      );
      expect(
        on.amount,
        closeTo(
          oldInputBudget(_seed, accountId: 'a1', onlyIncome: true),
          0.02,
        ),
      );
      expect(
        off.amount,
        closeTo(
          oldInputBudget(_seed, accountId: 'a1', onlyIncome: false),
          0.02,
        ),
      );
    });
  });
}
