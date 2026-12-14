import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';

class _M implements Movement {
  _M({
    String? id,
    this.amount = 10.0,
    DateTime? date,
    this.accountId = 'a1',
    this.categoryId = 'c1',
    this.subcategoryId = 's1',
    this.transferGroupId,
    this.rawType,
    this.isScheduled = false,
    this.isExecuted = false,
  })  : id = id ?? 'tx',
        date = date ?? DateTime(2026, 5, 10);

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
  final bool isExecuted;
}

MovementSumOptions _opts({
  MovementFutureMode futureMode = MovementFutureMode.include,
  Set<String> kinds = const <String>{},
  DateTime? now,
  DateTime? from,
  DateTime? to,
  Set<String> accountIds = const <String>{},
  Set<String> categoryIds = const <String>{},
  Set<String> subcategoryIds = const <String>{},
  Set<String> without = const <String>{},
  Set<String> orphan = const <String>{},
  Set<String>? allowed,
  bool includeTransfers = false,
  bool includePendingScheduled = false,
  bool positiveOnly = false,
  MovementSumMode mode = MovementSumMode.net,
}) {
  final kindSet = <MovementKind>{};
  for (final raw in kinds) {
    switch (raw) {
      case 'income':
        kindSet.add(MovementKind.income);
        break;
      case 'expense':
        kindSet.add(MovementKind.expense);
        break;
      case 'transfer':
        kindSet.add(MovementKind.transfer);
        break;
    }
  }

  return MovementSumOptions(
    mode: mode,
    futureMode: futureMode,
    includeTransfers: includeTransfers,
    includePendingScheduled: includePendingScheduled,
    now: now,
    from: from,
    to: to,
    accountIds: accountIds,
    categoryIds: categoryIds,
    subcategoryIds: subcategoryIds,
    withoutSubcategoryCategoryIds: without,
    orphanSubcategoryCategoryIds: orphan,
    kinds: kindSet,
    allowedCategoryIds: allowed,
    positiveOnly: positiveOnly,
  );
}

void main() {
  group('kindOf — είδος ανά κίνηση', () {
    test('transfer_group_id κερδίζει τα πάντα', () {
      expect(
        MovementSumPolicy.kindOf(
          _M(transferGroupId: 'g1', rawType: 'income', amount: 5),
        ),
        MovementKind.transfer,
      );
    });

    test('transaction_type από το doc', () {
      expect(
        MovementSumPolicy.kindOf(_M(rawType: 'income', amount: -5)),
        MovementKind.income,
      );
      expect(
        MovementSumPolicy.kindOf(_M(rawType: 'expense', amount: 5)),
        MovementKind.expense,
      );
    });

    test('λείπει/άγνωστο → πρόσημο ποσού', () {
      expect(MovementSumPolicy.kindOf(_M(amount: 5)), MovementKind.income);
      expect(MovementSumPolicy.kindOf(_M(amount: -5)), MovementKind.expense);
      expect(
        MovementSumPolicy.kindOf(_M(rawType: 'weird', amount: -1)),
        MovementKind.expense,
      );
      expect(MovementSumPolicy.kindOf(_M(amount: 0)), MovementKind.income);
    });
  });

  group('counts — ένταξη', () {
    final now = DateTime(2026, 5, 10, 12);

    test('μεταφορές εκτός/εντός', () {
      final transfer = _M(transferGroupId: 'g1', amount: -5);
      expect(
        MovementSumPolicy.counts(transfer, _opts(now: now)),
        isFalse,
      );
      expect(
        MovementSumPolicy.counts(
          transfer,
          _opts(now: now, includeTransfers: true),
        ),
        isTrue,
      );
    });

    test('εκκρεμής προγραμματισμένη δεν μετράει· εκτελεσμένη μετράει', () {
      expect(
        MovementSumPolicy.counts(
          _M(isScheduled: true),
          _opts(now: now),
        ),
        isFalse,
      );
      expect(
        MovementSumPolicy.counts(
          _M(isScheduled: true, isExecuted: true),
          _opts(now: now),
        ),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(
          _M(isScheduled: true),
          _opts(now: now, includePendingScheduled: true),
        ),
        isTrue,
      );
    });

    test('futureMode include / excludeAfterNow / excludeAfterToday', () {
      final laterToday = _M(date: DateTime(2026, 5, 10, 23, 59, 59));
      final tomorrow = _M(date: DateTime(2026, 5, 11, 0, 0, 1));

      expect(
        MovementSumPolicy.counts(laterToday, _opts(now: now)),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(
          laterToday,
          _opts(now: now, futureMode: MovementFutureMode.excludeAfterNow),
        ),
        isFalse,
      );
      expect(
        MovementSumPolicy.counts(
          laterToday,
          _opts(now: now, futureMode: MovementFutureMode.excludeAfterToday),
        ),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(
          tomorrow,
          _opts(now: now, futureMode: MovementFutureMode.excludeAfterToday),
        ),
        isFalse,
      );
    });

    test('όρια ημέρας από/έως περιλαμβάνονται', () {
      final m = _M(date: DateTime(2026, 5, 10, 0, 0));
      expect(
        MovementSumPolicy.counts(
          m,
          _opts(now: now, from: DateTime(2026, 5, 10)),
        ),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(
          m,
          _opts(now: now, to: DateTime(2026, 5, 9, 23, 59, 59)),
        ),
        isFalse,
      );
    });

    test('είδος και υποχρεωτική κατηγορία όταν φιλτράρει είδος', () {
      final noCategory = _M(categoryId: null, rawType: 'expense');
      final base = MovementSumOptions(
        mode: MovementSumMode.net,
        now: now,
        kinds: const <MovementKind>{MovementKind.expense},
        categoryRequiredWithKind: true,
      );
      expect(MovementSumPolicy.counts(noCategory, base), isFalse);

      final withoutRequirement = MovementSumOptions(
        mode: MovementSumMode.net,
        now: now,
        kinds: const <MovementKind>{MovementKind.expense},
      );
      expect(MovementSumPolicy.counts(noCategory, withoutRequirement), isTrue);
    });

    test('λογαριασμοί, κατηγορίες, null/κενά σύνολα', () {
      final m = _M(accountId: 'a1', categoryId: 'c1');
      expect(
        MovementSumPolicy.counts(m, _opts(now: now, accountIds: {'a2'})),
        isFalse,
      );
      expect(
        MovementSumPolicy.counts(m, _opts(now: now, accountIds: {'a1'})),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(m, _opts(now: now, categoryIds: {'c2'})),
        isFalse,
      );
      // Κενό σύνολο = κανένας περιορισμός (όπως σήμερα στον provider).
      expect(
        MovementSumPolicy.counts(m, _opts(now: now, categoryIds: {})),
        isTrue,
      );
    });

    test('allowedCategoryIds: null = όλα, κενό = τίποτα', () {
      final m = _M(categoryId: 'c1');
      expect(
        MovementSumPolicy.counts(m, _opts(now: now, allowed: null)),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(m, _opts(now: now, allowed: <String>{})),
        isFalse,
      );
      expect(
        MovementSumPolicy.counts(m, _opts(now: now, allowed: {'c1'})),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(
          _M(categoryId: null),
          _opts(now: now, allowed: {'c1'}),
        ),
        isFalse,
      );
    });

    test('υποκατηγορίες: χωρίς / ορφανή / επιλεγμένη', () {
      final without = _M(categoryId: 'c1', subcategoryId: null);
      final orphan = _M(categoryId: 'c2', subcategoryId: 'gone');
      final normal = _M(categoryId: 'c3', subcategoryId: 's3');

      expect(
        MovementSumPolicy.counts(
          without,
          _opts(now: now, without: {'c1'}),
        ),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(
          orphan,
          _opts(now: now, orphan: {'c2'}),
        ),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(
          normal,
          _opts(now: now, subcategoryIds: {'s3'}),
        ),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(
          normal,
          _opts(now: now, subcategoryIds: {'other'}),
        ),
        isFalse,
      );
      // Κανένα φίλτρο υποκατηγορίας → όλα περνούν.
      expect(MovementSumPolicy.counts(without, _opts(now: now)), isTrue);
    });

    test('positiveOnly: μόνο θετικά ποσά', () {
      expect(
        MovementSumPolicy.counts(
          _M(amount: 5),
          _opts(now: now, positiveOnly: true),
        ),
        isTrue,
      );
      expect(
        MovementSumPolicy.counts(
          _M(amount: 0),
          _opts(now: now, positiveOnly: true),
        ),
        isFalse,
      );
      expect(
        MovementSumPolicy.counts(
          _M(amount: -5),
          _opts(now: now, positiveOnly: true),
        ),
        isFalse,
      );
    });
  });

  group('sum — cents, net/gross, byKind', () {
    test('καθαρό με πρόσημο και μικτό απόλυτο', () {
      final movements = <Movement>[
        _M(amount: 100.10, rawType: 'income'),
        _M(amount: -50.20, rawType: 'expense'),
        _M(amount: -0.30, rawType: 'expense'),
      ];

      final net = MovementSumPolicy.sum(
        movements,
        _opts(mode: MovementSumMode.net),
      );
      expect(net.netCents, 4960);
      expect(net.grossCents, 10010 + 5020 + 30);
      expect(net.amount, 49.60);
      expect(net.count, 3);
      expect(net.netOf(MovementKind.income), 100.10);
      expect(net.grossOf(MovementKind.expense), 50.50);
      expect(net.countOf(MovementKind.expense), 2);

      final gross = MovementSumPolicy.sum(
        movements,
        _opts(mode: MovementSumMode.gross),
      );
      expect(gross.amount, 150.60);
    });

    test('στρογγυλοποίηση ανά κίνηση σε cents (όχι float fold)', () {
      final movements = <Movement>[
        for (var i = 0; i < 100; i++) _M(amount: 1.004, rawType: 'income'),
      ];
      final sum = MovementSumPolicy.sum(
        movements,
        _opts(mode: MovementSumMode.net),
      );
      // 100 × 1.004 → 100 × 100 cents = 100,00 (όχι 100,40).
      expect(sum.amount, 100.00);
    });

    test('sumAmounts = cents με μία στρογγυλοποίηση', () {
      expect(
        MovementSumPolicy.sumAmounts(<double>[0.005, 0.005]),
        0.02,
      );
    });
  });

  group('ομαδοποιήσεις', () {
    final movements = <Movement>[
      _M(
        amount: -10,
        categoryId: 'c1',
        subcategoryId: 's1',
        date: DateTime(2026, 1, 5),
      ),
      _M(
        amount: -5,
        categoryId: 'c1',
        subcategoryId: null,
        date: DateTime(2026, 1, 6),
      ),
      _M(
        amount: -7,
        categoryId: 'c2',
        subcategoryId: 'gone',
        date: DateTime(2026, 2, 7),
      ),
    ];

    test('byCategory', () {
      final byCategory = MovementSumPolicy.byCategory(movements, _opts());
      expect(byCategory['c1']!.gross, 15.0);
      expect(byCategory['c2']!.gross, 7.0);
      expect(byCategory.containsKey(''), isFalse);
    });

    test('bySubcategory με buckets χωρίς/ορφανή', () {
      final c1 = MovementSumPolicy.bySubcategory(
        movements,
        _opts(),
        categoryId: 'c1',
        knownSubcategoryIds: {'s1'},
      );
      expect(
        c1[SubcategoryPolicy.withoutSubcategoryKey]!.gross,
        5.0,
      );
      expect(c1['s1']!.gross, 10.0);

      final c2 = MovementSumPolicy.bySubcategory(
        movements,
        _opts(),
        categoryId: 'c2',
        knownSubcategoryIds: {'s1'},
      );
      expect(
        c2[MovementSumPolicy.orphanSubcategoryBucketId]!.gross,
        7.0,
      );
    });

    test('byMonthOfYear πάντα 12 μήνες', () {
      final months = MovementSumPolicy.byMonthOfYear(movements, _opts());
      expect(months.length, 12);
      expect(months[1]!.gross, 15.0);
      expect(months[2]!.gross, 7.0);
      expect(months[3]!.count, 0);
    });

    test('byDay ανά ημερολογιακή ημέρα', () {
      final days = MovementSumPolicy.byDay(movements, _opts());
      expect(days[DateTime(2026, 1, 5)]!.gross, 10.0);
      expect(days[DateTime(2026, 2, 7)]!.gross, 7.0);
    });
  });

  group('μητρώο επιφανειών', () {
    test('graf_1: έσοδα καθαρά με πρόσημο, έξοδα μικτά', () {
      final movements = <Movement>[
        _M(amount: 100, rawType: 'income'),
        _M(amount: -40, rawType: 'expense'),
      ];
      final income = MovementSumPolicy.sum(
        movements,
        MovementSumPolicy.optionsFor(
          MovementSurface.graf1Income,
          catalog: {'c1'},
        ),
      );
      final expense = MovementSumPolicy.sum(
        movements,
        MovementSumPolicy.optionsFor(
          MovementSurface.graf1Expense,
          catalog: {'c1'},
        ),
      );
      expect(income.amount, 100.0);
      expect(expense.amount, 40.0);
    });

    test('graf_6: μεταφορές μέσα, μελλοντικές/εκκρεμείς έξω', () {
      final now = DateTime(2026, 5, 10, 12);
      final movements = <Movement>[
        _M(amount: -5, transferGroupId: 'g1', rawType: 'transfer'),
        _M(amount: 10, date: DateTime(2026, 5, 11)),
        _M(amount: 20, isScheduled: true),
        _M(amount: 30, accountId: 'a2'),
      ];
      final options = MovementSumPolicy.optionsFor(
        MovementSurface.graf6List,
        now: now,
      );
      final result = MovementSumPolicy.sum(movements, options);
      expect(result.count, 2);
      expect(result.gross, 35.0);
    });

    test('statsReport: φίλτρο είδους χωρίς κατηγορία αποκλείεται', () {
      final movements = <Movement>[
        _M(amount: -5, categoryId: null, rawType: 'expense'),
        _M(amount: -6, categoryId: 'c1', rawType: 'expense'),
      ];
      final withoutKind = MovementSumPolicy.sum(
        movements,
        MovementSumPolicy.optionsFor(MovementSurface.statsReport),
      );
      expect(withoutKind.count, 2);

      final withKind = MovementSumPolicy.sum(
        movements,
        MovementSumPolicy.optionsFor(
          MovementSurface.statsReport,
          kind: MovementKind.expense,
        ),
      );
      expect(withKind.count, 1);
    });

    test('catalogRestricted: κενός κατάλογος = τίποτα', () {
      final movements = <Movement>[_M(amount: -5, categoryId: 'c1')];
      final empty = MovementSumPolicy.sum(
        movements,
        MovementSumPolicy.optionsFor(MovementSurface.graf3Categories),
      );
      expect(empty.count, 0);

      final hit = MovementSumPolicy.sum(
        movements,
        MovementSumPolicy.optionsFor(
          MovementSurface.graf3Categories,
          catalog: {'c1'},
        ),
      );
      expect(hit.count, 1);
    });

    test('inputBudgetOn: μόνο θετικά· inputBudgetOff: καθαρό μη μεταφορών', () {
      final movements = <Movement>[
        _M(amount: 100, rawType: 'income'),
        _M(amount: -40, rawType: 'expense'),
        _M(amount: -5, transferGroupId: 'g1', rawType: 'transfer'),
      ];
      final on = MovementSumPolicy.sum(
        movements,
        MovementSumPolicy.optionsFor(MovementSurface.inputBudgetOn),
      );
      final off = MovementSumPolicy.sum(
        movements,
        MovementSumPolicy.optionsFor(MovementSurface.inputBudgetOff),
      );
      expect(on.amount, 100.0);
      expect(off.amount, 60.0);
    });
  });

  // AUD-059: η επιλογή υποκατηγορίας («όλες», «χωρίς», μείγμα) δεν επιτρέπεται
  // να αφήνει κινήσεις εκτός ή να «μπάζει» ξένες κατηγορίες. Η συμπεριφορά
  // μεταφέρθηκε εδώ από το παλιό getFilteredTransactionsForPeriod.
  group('AUD-059 — φίλτρα επιλογής υποκατηγορίας', () {
    List<_M> seed() => <_M>[
      _M(id: 's1', categoryId: 'c1', subcategoryId: 's1'),
      _M(id: 's2', categoryId: 'c2', subcategoryId: 's2'),
      _M(id: 'n1', categoryId: 'c1', subcategoryId: null),
      _M(id: 'e1', categoryId: 'c1', subcategoryId: ''),
      _M(id: 'n2', categoryId: 'c2', subcategoryId: null),
    ];

    List<String> ids(Iterable<_M> movements, MovementSumOptions options) =>
        MovementSumPolicy.filter(movements, options).map((m) => m.id).toList();

    test('χωρίς φίλτρα επιστρέφουν όλα', () {
      expect(ids(seed(), _opts()), ['s1', 's2', 'n1', 'e1', 'n2']);
    });

    test('«χωρίς υποκατηγορία» μόνο για την επιλεγμένη κατηγορία', () {
      expect(
        ids(seed(), _opts(without: {'c1'})),
        ['n1', 'e1'],
      );
    });

    test('πραγματική υποκατηγορία αποκλείει όσες δεν έχουν', () {
      expect(ids(seed(), _opts(subcategoryIds: {'s1'})), ['s1']);
    });

    test('και τα δύο σύνολα → ένωση', () {
      expect(
        ids(seed(), _opts(subcategoryIds: {'s1'}, without: {'c2'})),
        ['s1', 'n2'],
      );
    });

    test('κατηγορία εκτός categoryIds δεν διαρρέει', () {
      expect(
        ids(seed(), _opts(categoryIds: {'c1'}, without: {'c2'})),
        isEmpty,
      );
    });
  });
}
