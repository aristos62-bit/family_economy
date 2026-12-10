// ============================================================
// FILE: stats_report_policy_test.dart
// Path: test/unit/core/utils/stats_report_policy_test.dart
// Ρόλος: Tests για την πολιτική της «Ανάλυσης Εσόδων Εξόδων».
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/stats_report_policy.dart';

StatsReportRow _row({
  DateTime? date,
  String account = 'Α',
  String category = 'Κ',
  String sub = 'Υ',
  double amount = -10,
}) => StatsReportRow(
  date: date ?? DateTime(2026, 12, 1),
  accountName: account,
  categoryName: category,
  subcategoryName: sub,
  amount: amount,
);

String _day(DateTime d) => '${d.day}/${d.month}/${d.year}';
String _month(DateTime d) => '${d.month}/${d.year}';

void main() {
  group('total / subtotals', () {
    test('empty list → 0', () {
      expect(StatsReportPolicy.total(const <StatsReportRow>[]), 0.0);
    });

    test('sums signed amounts', () {
      expect(
        StatsReportPolicy.total([_row(amount: -10), _row(amount: -5.5)]),
        -15.5,
      );
    });

    test('subtotals per group', () {
      final grouped = {
        'a': [_row(amount: -1), _row(amount: -2)],
        'b': [_row(amount: -4)],
      };
      expect(StatsReportPolicy.subtotals(grouped), {'a': -3.0, 'b': -4.0});
    });
  });

  group('sortRows', () {
    test('dateAsc / dateDesc', () {
      final r1 = _row(date: DateTime(2026, 12, 1));
      final r2 = _row(date: DateTime(2026, 12, 3));
      final r3 = _row(date: DateTime(2026, 12, 2));

      final asc = [r1, r2, r3];
      StatsReportPolicy.sortRows(asc, StatsSortOption.dateAsc);
      expect(asc, [r1, r3, r2]);

      final desc = [r1, r2, r3];
      StatsReportPolicy.sortRows(desc, StatsSortOption.dateDesc);
      expect(desc, [r2, r3, r1]);
    });

    test('amount sorts by absolute value', () {
      final small = _row(amount: -2);
      final big = _row(amount: -50);
      final mid = _row(amount: 10);

      final asc = [big, mid, small];
      StatsReportPolicy.sortRows(asc, StatsSortOption.amountAsc);
      expect(asc, [small, mid, big]);

      final desc = [small, mid, big];
      StatsReportPolicy.sortRows(desc, StatsSortOption.amountDesc);
      expect(desc, [big, mid, small]);
    });

    test('category sorts by category then subcategory', () {
      final a2 = _row(category: 'A', sub: 'Β');
      final a1 = _row(category: 'A', sub: 'Α');
      final b1 = _row(category: 'B', sub: 'Α');

      final rows = [b1, a2, a1];
      StatsReportPolicy.sortRows(rows, StatsSortOption.category);
      expect(rows, [a1, a2, b1]);
    });

    test('account sorts by account name', () {
      final x = _row(account: 'X');
      final a = _row(account: 'A');

      final rows = [x, a];
      StatsReportPolicy.sortRows(rows, StatsSortOption.account);
      expect(rows, [a, x]);
    });
  });

  group('groupRows', () {
    final rows = [
      _row(
        date: DateTime(2026, 12, 1),
        account: 'Τράπεζα',
        category: 'Σπίτι',
        sub: 'Ρεύμα',
      ),
      _row(
        date: DateTime(2026, 12, 1),
        account: 'Μετρητά',
        category: 'Σπίτι',
        sub: 'Νερό',
      ),
      _row(
        date: DateTime(2026, 11, 5),
        account: 'Τράπεζα',
        category: 'Αυτοκίνητο',
        sub: 'Καύσιμα',
      ),
    ];

    Map<String, List<StatsReportRow>> group(StatsGroupOption g) =>
        StatsReportPolicy.groupRows(
          rows,
          g,
          dayLabel: _day,
          monthLabel: _month,
        );

    test('none → single group with all rows', () {
      final g = group(StatsGroupOption.none);
      expect(g.keys, [StatsReportPolicy.allMovementsGroupLabel]);
      expect(g.values.single, rows);
    });

    test('category', () {
      final g = group(StatsGroupOption.category);
      expect(g.keys.toList(), ['Σπίτι', 'Αυτοκίνητο']);
      expect(g['Σπίτι']!.length, 2);
    });

    test('subcategory key includes category', () {
      final g = group(StatsGroupOption.subcategory);
      expect(g.keys, contains('Σπίτι → Ρεύμα'));
      expect(g.keys, contains('Αυτοκίνητο → Καύσιμα'));
      expect(g.length, 3);
    });

    test('account', () {
      final g = group(StatsGroupOption.account);
      expect(g['Τράπεζα']!.length, 2);
      expect(g['Μετρητά']!.length, 1);
    });

    test('day uses injected label', () {
      final g = group(StatsGroupOption.day);
      expect(g['1/12/2026']!.length, 2);
      expect(g['5/11/2026']!.length, 1);
    });

    test('month uses injected label', () {
      final g = group(StatsGroupOption.month);
      expect(g['12/2026']!.length, 2);
      expect(g['11/2026']!.length, 1);
    });
  });

  group('categoryIdsSelectingWithoutSubcategory', () {
    Set<String> run({
      required Map<String, bool> cats,
      required Map<String, List<String>> active,
      required Map<String, Map<String, bool>> subs,
    }) => StatsReportPolicy.categoryIdsSelectingWithoutSubcategory(
      visibleCategoryIds: ['c1', 'c2', 'c3'],
      selectedCategories: cats,
      activeSubIdsByCategory: active,
      selectedSubcategories: subs,
    );

    test('selected + all subs selected → included', () {
      final r = run(
        cats: {'c1': true},
        active: {
          'c1': ['s1', 's2'],
        },
        subs: {
          'c1': {'s1': true, 's2': true},
        },
      );
      expect(r, {'c1'});
    });

    test('selected but partially selected subs → excluded', () {
      final r = run(
        cats: {'c1': true},
        active: {
          'c1': ['s1', 's2'],
        },
        subs: {
          'c1': {'s1': true, 's2': false},
        },
      );
      expect(r, isEmpty);
    });

    test('unselected category → excluded', () {
      final r = run(
        cats: {'c1': false},
        active: {
          'c1': ['s1'],
        },
        subs: {
          'c1': {'s1': true},
        },
      );
      expect(r, isEmpty);
    });

    test('E114: selected category without active subs → included', () {
      final r = run(
        cats: {'c2': true},
        active: {'c2': <String>[]},
        subs: {'c2': <String, bool>{}},
      );
      expect(r, {'c2'});
    });

    test('missing maps for a category are treated as empty', () {
      final r = run(cats: {'c3': true}, active: {}, subs: {});
      expect(r, {'c3'});
    });
  });

  group('orphanCategoryTypes', () {
    bool exists(String id) => id == 'known';

    Map<String, String> run(
      List<({String? categoryId, double amount, bool isTransfer})> txs,
    ) => StatsReportPolicy.orphanCategoryTypes(
      transactions: txs,
      categoryExists: exists,
    );

    test('positive amount → income, negative → expense', () {
      final r = run([
        (categoryId: 'gone1', amount: 10, isTransfer: false),
        (categoryId: 'gone2', amount: -10, isTransfer: false),
      ]);
      expect(r, {'gone1': 'income', 'gone2': 'expense'});
    });

    test('zero amount counts as income (as before)', () {
      final r = run([(categoryId: 'gone', amount: 0, isTransfer: false)]);
      expect(r['gone'], 'income');
    });

    test('first transaction decides the type', () {
      final r = run([
        (categoryId: 'gone', amount: -5, isTransfer: false),
        (categoryId: 'gone', amount: 5, isTransfer: false),
      ]);
      expect(r['gone'], 'expense');
    });

    test('skips transfers, null/empty ids and existing categories', () {
      final r = run([
        (categoryId: 'gone', amount: -5, isTransfer: true),
        (categoryId: null, amount: -5, isTransfer: false),
        (categoryId: '', amount: -5, isTransfer: false),
        (categoryId: 'known', amount: -5, isTransfer: false),
      ]);
      expect(r, isEmpty);
    });
  });
}
