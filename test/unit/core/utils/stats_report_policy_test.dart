// ============================================================
// FILE: stats_report_policy_test.dart
// Path: test/unit/core/utils/stats_report_policy_test.dart
// Ρόλος: Tests για την πολιτική της «Ανάλυσης Εσόδων Εξόδων» και των
// «Στατιστικών από Tags» (E125/E126/E152).
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/stats_report_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';
import 'package:family_economy/core/utils/transaction_reference_policy.dart';

StatsReportRow _row({
  DateTime? date,
  String? accountId = 'acc-a',
  String account = 'Α',
  String? categoryId = 'cat-k',
  String category = 'Κ',
  bool categoryOrphan = false,
  String? subId = 'sub-y',
  String sub = 'Υ',
  bool subcategoryOrphan = false,
  double amount = -10,
}) => StatsReportRow(
  date: date ?? DateTime(2026, 12, 1),
  accountId: accountId,
  accountName: account,
  categoryId: categoryId,
  categoryName: category,
  categoryOrphan: categoryOrphan,
  subcategoryId: subId,
  subcategoryName: sub,
  subcategoryOrphan: subcategoryOrphan,
  amount: amount,
);

StatsTagRef _tag(String id, String name, {String color = '#6750A4'}) =>
    StatsTagRef(id: id, name: name, color: color);

StatsTagReportRow _tagRow({
  DateTime? date,
  String? accountId = 'acc-a',
  String account = 'Α',
  String? categoryId = 'cat-k',
  String category = 'Κ',
  bool categoryOrphan = false,
  String? subId = 'sub-y',
  String sub = 'Υ',
  bool subcategoryOrphan = false,
  double amount = -10,
  List<StatsTagRef> tags = const <StatsTagRef>[],
}) => StatsTagReportRow(
  date: date ?? DateTime(2026, 12, 1),
  accountId: accountId,
  accountName: account,
  categoryId: categoryId,
  categoryName: category,
  categoryOrphan: categoryOrphan,
  subcategoryId: subId,
  subcategoryName: sub,
  subcategoryOrphan: subcategoryOrphan,
  amount: amount,
  tags: tags,
);

String _day(DateTime d) => '${d.day}/${d.month}/${d.year}';
String _month(DateTime d) => '${d.month}/${d.year}';

void main() {
  group('StatsReportPolicy total / subtotals', () {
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
      final groups = [
        StatsReportGroup<StatsReportRow>(
          key: 'a',
          label: 'A',
          rows: [_row(amount: -1), _row(amount: -2)],
        ),
        StatsReportGroup<StatsReportRow>(
          key: 'b',
          label: 'B',
          rows: [_row(amount: -4)],
        ),
      ];
      expect(StatsReportPolicy.subtotals(groups), {'a': -3.0, 'b': -4.0});
    });
  });

  group('StatsReportPolicy.sortRows', () {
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

    test('E125: category sort uses Greek collation (accents/final sigma)', () {
      final omega = _row(category: 'ώρα', sub: 'α');
      final elato = _row(category: 'έλατο', sub: 'α');
      final zesti = _row(category: 'Ζέστη', sub: 'α');
      final nero = _row(category: 'νερό', sub: 'α');

      final rows = [omega, nero, zesti, elato];
      StatsReportPolicy.sortRows(rows, StatsSortOption.category);
      expect(rows, [elato, zesti, nero, omega]);
    });

    test('category sort tie-breaks subcategory with collation', () {
      final omega = _row(category: 'Ίδιο', sub: 'ώρα');
      final oros = _row(category: 'Ίδιο', sub: 'όρος');
      final rows = [omega, oros];
      StatsReportPolicy.sortRows(rows, StatsSortOption.category);
      expect(rows, [oros, omega]);
    });

    test('account sorts by account name', () {
      final x = _row(account: 'X');
      final a = _row(account: 'A');

      final rows = [x, a];
      StatsReportPolicy.sortRows(rows, StatsSortOption.account);
      expect(rows, [a, x]);
    });

    test('E125: account sort uses Greek collation', () {
      final omega = _row(account: 'ώρα');
      final alfa = _row(account: 'άλφα');
      final rows = [omega, alfa];
      StatsReportPolicy.sortRows(rows, StatsSortOption.account);
      expect(rows, [alfa, omega]);
    });
  });

  group('StatsReportPolicy.groupRows', () {
    final rows = [
      _row(
        date: DateTime(2026, 12, 1),
        accountId: 'acc-bank',
        account: 'Τράπεζα',
        categoryId: 'cat-home',
        category: 'Σπίτι',
        subId: 'sub-power',
        sub: 'Ρεύμα',
      ),
      _row(
        date: DateTime(2026, 12, 1),
        accountId: 'acc-cash',
        account: 'Μετρητά',
        categoryId: 'cat-home',
        category: 'Σπίτι',
        subId: 'sub-water',
        sub: 'Νερό',
      ),
      _row(
        date: DateTime(2026, 11, 5),
        accountId: 'acc-bank',
        account: 'Τράπεζα',
        categoryId: 'cat-car',
        category: 'Αυτοκίνητο',
        subId: 'sub-fuel',
        sub: 'Καύσιμα',
      ),
    ];

    List<StatsReportGroup<StatsReportRow>> group(StatsGroupOption g) =>
        StatsReportPolicy.groupRows(
          rows,
          g,
          dayLabel: _day,
          monthLabel: _month,
        );

    test('none → single group with all rows', () {
      final g = group(StatsGroupOption.none);
      expect(g.length, 1);
      expect(g.single.key, StatsReportPolicy.allMovementsGroupLabel);
      expect(g.single.label, StatsReportPolicy.allMovementsGroupLabel);
      expect(g.single.rows, rows);
    });

    test('category groups by id, order = first appearance', () {
      final g = group(StatsGroupOption.category);
      expect(g.map((e) => e.key), ['cat-home', 'cat-car']);
      expect(g.map((e) => e.label), ['Σπίτι', 'Αυτοκίνητο']);
      expect(g.first.rows.length, 2);
    });

    test('subcategory key is composite and label keeps arrow', () {
      final g = group(StatsGroupOption.subcategory);
      expect(g.map((e) => e.key), [
        'cat-home\u0000sub-power',
        'cat-home\u0000sub-water',
        'cat-car\u0000sub-fuel',
      ]);
      expect(g.map((e) => e.label), [
        'Σπίτι → Ρεύμα',
        'Σπίτι → Νερό',
        'Αυτοκίνητο → Καύσιμα',
      ]);
    });

    test('account groups by accountId', () {
      final g = group(StatsGroupOption.account);
      expect(g.map((e) => e.key), ['acc-bank', 'acc-cash']);
      expect(g.first.rows.length, 2);
      expect(g.last.rows.length, 1);
    });

    test('day uses injected label', () {
      final g = group(StatsGroupOption.day);
      expect(g.map((e) => e.label), ['1/12/2026', '5/11/2026']);
      expect(g.first.rows.length, 2);
      expect(g.last.rows.length, 1);
    });

    test('month uses injected label', () {
      final g = group(StatsGroupOption.month);
      expect(g.map((e) => e.label), ['12/2026', '11/2026']);
      expect(g.first.rows.length, 2);
      expect(g.last.rows.length, 1);
    });

    test('E126: same-name categories with different ids stay separate', () {
      final r1 = _row(categoryId: 'c1', category: 'Όνομα');
      final r2 = _row(categoryId: 'c2', category: 'Όνομα');
      final g = StatsReportPolicy.groupRows(
        [r1, r2],
        StatsGroupOption.category,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(g.length, 2);
      expect(g.map((e) => e.key), ['c1', 'c2']);
      expect(g.map((e) => e.label), ['Όνομα', 'Όνομα']);
      expect(g[0].rows, [r1]);
      expect(g[1].rows, [r2]);
    });

    test('E126: same-name subcategories in different categories stay separate',
        () {
      final r1 = _row(
        categoryId: 'c1',
        category: 'Ίδια',
        subId: 's1',
        sub: 'Ίδια',
      );
      final r2 = _row(
        categoryId: 'c2',
        category: 'Ίδια',
        subId: 's1',
        sub: 'Ίδια',
      );
      final g = StatsReportPolicy.groupRows(
        [r1, r2],
        StatsGroupOption.subcategory,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(g.length, 2);
      expect(g.map((e) => e.key), ['c1\u0000s1', 'c2\u0000s1']);
      expect(g.map((e) => e.label), ['Ίδια → Ίδια', 'Ίδια → Ίδια']);
    });

    test('orphan categories share one __orphan__ group', () {
      final r1 = _row(
        categoryId: 'gone1',
        category: TransactionReferencePolicy.orphanCategoryLabel,
        categoryOrphan: true,
      );
      final r2 = _row(
        categoryId: 'gone2',
        category: TransactionReferencePolicy.orphanCategoryLabel,
        categoryOrphan: true,
      );
      final g = StatsReportPolicy.groupRows(
        [r1, r2],
        StatsGroupOption.category,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(g.length, 1);
      expect(g.single.key, StatsReportPolicy.orphanGroupKey);
      expect(g.single.label, TransactionReferencePolicy.orphanCategoryLabel);
      expect(g.single.rows.length, 2);
    });

    test('orphan subcategories share __orphan__ sub key', () {
      final r1 = _row(
        categoryId: 'c1',
        subId: 'gone1',
        sub: TransactionReferencePolicy.orphanSubcategoryLabel,
        subcategoryOrphan: true,
      );
      final r2 = _row(
        categoryId: 'c1',
        subId: 'gone2',
        sub: TransactionReferencePolicy.orphanSubcategoryLabel,
        subcategoryOrphan: true,
      );
      final g = StatsReportPolicy.groupRows(
        [r1, r2],
        StatsGroupOption.subcategory,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(g.length, 1);
      expect(g.single.key, 'c1\u0000__orphan__');
      expect(g.single.rows.length, 2);
    });

    test('missing category/subcategory/account use none/orphan keys', () {
      final noCat = _row(
        accountId: null,
        account: '',
        categoryId: null,
        category: '',
        subId: null,
        sub: '',
      );
      final catGroups = StatsReportPolicy.groupRows(
        [noCat],
        StatsGroupOption.category,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(catGroups.single.key, StatsReportPolicy.noneGroupKey);
      expect(catGroups.single.label, '');
      expect(StatsReportPolicy.noneGroupKey,
          SubcategoryPolicy.withoutSubcategoryKey);

      final subGroups = StatsReportPolicy.groupRows(
        [noCat],
        StatsGroupOption.subcategory,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(
        subGroups.single.key,
        '${StatsReportPolicy.noneGroupKey}\u0000'
        '${StatsReportPolicy.noneGroupKey}',
      );
      expect(subGroups.single.label, '');

      final accountGroups = StatsReportPolicy.groupRows(
        [noCat],
        StatsGroupOption.account,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(accountGroups.single.key, StatsReportPolicy.orphanGroupKey);
      expect(accountGroups.single.label, '');
    });

    test('subcategory group label omits empty category/subcategory parts', () {
      final noCategory = _row(
        categoryId: null,
        category: '',
        subId: null,
        sub: SubcategoryPolicy.withoutSubcategoryLabel,
      );
      final noCategoryGroups = StatsReportPolicy.groupRows(
        [noCategory],
        StatsGroupOption.subcategory,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(
        noCategoryGroups.single.label,
        SubcategoryPolicy.withoutSubcategoryLabel,
      );

      final noSubcategory = _row(
        categoryId: 'cat-k',
        category: 'Κ',
        subId: null,
        sub: '',
      );
      final noSubcategoryGroups = StatsReportPolicy.groupRows(
        [noSubcategory],
        StatsGroupOption.subcategory,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(noSubcategoryGroups.single.label, 'Κ');
    });

    test('E126: same-name accounts with different ids stay separate', () {
      final r1 = _row(accountId: 'a1', account: 'Ίδιος');
      final r2 = _row(accountId: 'a2', account: 'Ίδιος');
      final g = StatsReportPolicy.groupRows(
        [r1, r2],
        StatsGroupOption.account,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(g.length, 2);
      expect(g.map((e) => e.key), ['a1', 'a2']);
      expect(g.map((e) => e.label), ['Ίδιος', 'Ίδιος']);
    });
  });

  group('StatsTagReportPolicy', () {
    test('total sums signed amounts', () {
      expect(
        StatsTagReportPolicy.total([
          _tagRow(amount: -10),
          _tagRow(amount: 4),
        ]),
        -6.0,
      );
    });

    test('tagNames getter joins refs for exports', () {
      final row = _tagRow(tags: [_tag('t1', 'α, β'), _tag('t2', 'γ')]);
      expect(row.tagNames, 'α, β, γ');
      expect(row.tags.length, 2);
    });

    test('tagNames dedupes and sorts with Greek collation (same as label)',
        () {
      final row = _tagRow(
        tags: [
          _tag('t2', 'Βήτα'),
          _tag('t1', 'Άλφα'),
          _tag('t1', 'Άλφα'),
          _tag('t3', 'ώρα'),
        ],
      );
      expect(row.tagNames, 'Άλφα, Βήτα, ώρα');
      final groups = StatsTagReportPolicy.groupRows(
        [row],
        StatsTagGroupOption.tag,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(groups.single.label, row.tagNames);
    });

    test('formatTagNames dedupes and sorts refs (shared formatting)', () {
      final refs = [
        _tag('t2', 'Βήτα'),
        _tag('t1', 'Άλφα'),
        _tag('t1', 'Άλφα'),
        _tag('t3', 'ώρα'),
        _tag('  ', 'κενό'),
      ];
      expect(StatsTagReportPolicy.formatTagNames(refs), 'Άλφα, Βήτα, ώρα');
      expect(StatsTagReportPolicy.formatTagNames(const []), '');
    });

    test('sortRows: tag sorts with Greek collation', () {
      final omega = _tagRow(tags: [_tag('t1', 'ώρα')]);
      final elato = _tagRow(tags: [_tag('t2', 'έλατο')]);
      final rows = [omega, elato];
      StatsTagReportPolicy.sortRows(rows, StatsTagSortOption.tag);
      expect(rows, [elato, omega]);
    });

    test('sortRows: multi-tag row uses sorted tagNames (group order)', () {
      final multi = _tagRow(tags: [_tag('t2', 'Βήτα'), _tag('t1', 'Άλφα')]);
      final gamma = _tagRow(tags: [_tag('t3', 'Γάμα')]);
      final rows = [gamma, multi];
      StatsTagReportPolicy.sortRows(rows, StatsTagSortOption.tag);
      expect(rows, [multi, gamma]);
      expect(multi.tagNames, 'Άλφα, Βήτα');
    });

    test('sortRows: account/category use Greek collation', () {
      final omega = _tagRow(account: 'ώρα', category: 'ώρα', sub: 'α');
      final alfa = _tagRow(account: 'άλφα', category: 'άλφα', sub: 'α');
      final accountRows = [omega, alfa];
      StatsTagReportPolicy.sortRows(
        accountRows,
        StatsTagSortOption.account,
      );
      expect(accountRows, [alfa, omega]);

      final categoryRows = [omega, alfa];
      StatsTagReportPolicy.sortRows(
        categoryRows,
        StatsTagSortOption.category,
      );
      expect(categoryRows, [alfa, omega]);
    });

    test('sortRows: date and amount', () {
      final d1 = _tagRow(date: DateTime(2026, 12, 1), amount: -2);
      final d2 = _tagRow(date: DateTime(2026, 12, 3), amount: -50);
      final asc = [d2, d1];
      StatsTagReportPolicy.sortRows(asc, StatsTagSortOption.dateAsc);
      expect(asc, [d1, d2]);
      StatsTagReportPolicy.sortRows(asc, StatsTagSortOption.amountDesc);
      expect(asc, [d2, d1]);
    });

    test('none → single group with all rows', () {
      final rows = [_tagRow(), _tagRow()];
      final groups = StatsTagReportPolicy.groupRows(
        rows,
        StatsTagGroupOption.none,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(groups.length, 1);
      expect(groups.single.key, StatsReportPolicy.allMovementsGroupLabel);
      expect(groups.single.label, StatsReportPolicy.allMovementsGroupLabel);
      expect(groups.single.rows, rows);
    });

    test('E152: tag grouping by sorted unique tag IDs (dedupe)', () {
      final r1 = _tagRow(tags: [_tag('t2', 'Βήτα'), _tag('t1', 'Άλφα')]);
      final r2 = _tagRow(
        tags: [
          _tag('t1', 'Άλφα'),
          _tag('t2', 'Βήτα'),
          _tag('t1', 'Άλφα'),
        ],
      );
      final groups = StatsTagReportPolicy.groupRows(
        [r1, r2],
        StatsTagGroupOption.tag,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(groups.length, 1);
      expect(groups.single.key, 't1\u0000t2');
      expect(groups.single.label, 'Άλφα, Βήτα');
      expect(groups.single.rows.length, 2);
    });

    test('E126/E152: same-name tags with different ids stay separate', () {
      final r1 = _tagRow(tags: [_tag('t1', 'Ίδιο')]);
      final r2 = _tagRow(tags: [_tag('t2', 'Ίδιο')]);
      final groups = StatsTagReportPolicy.groupRows(
        [r1, r2],
        StatsTagGroupOption.tag,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(groups.length, 2);
      expect(groups.map((e) => e.key), ['t1', 't2']);
      expect(groups.map((e) => e.label), ['Ίδιο', 'Ίδιο']);
    });

    test('E152: comma in tag name does not merge with two separate tags', () {
      final r1 = _tagRow(tags: [_tag('t1', 'α, β')]);
      final r2 = _tagRow(tags: [_tag('t2', 'α'), _tag('t3', 'β')]);
      final groups = StatsTagReportPolicy.groupRows(
        [r1, r2],
        StatsTagGroupOption.tag,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(groups.length, 2);
      expect(groups[0].key, 't1');
      expect(groups[0].label, 'α, β');
      expect(groups[0].rows.single.tags.length, 1);
      expect(groups[1].key, 't2\u0000t3');
      expect(groups[1].label, 'α, β');
    });

    test('tag group without tags → __none__ / Χωρίς Tag', () {
      final r = _tagRow(tags: const []);
      final groups = StatsTagReportPolicy.groupRows(
        [r],
        StatsTagGroupOption.tag,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(groups.single.key, StatsReportPolicy.noneGroupKey);
      expect(groups.single.label, StatsReportPolicy.noTagGroupLabel);
    });

    test('category/subcategory/account groups mirror report policy', () {
      final r1 = _tagRow(
        accountId: 'a1',
        account: 'Τράπεζα',
        categoryId: 'c1',
        category: 'Σπίτι',
        subId: 's1',
        sub: 'Ρεύμα',
      );
      final r2 = _tagRow(
        accountId: 'a1',
        account: 'Τράπεζα',
        categoryId: 'c1',
        category: 'Σπίτι',
        subId: 's2',
        sub: 'Νερό',
      );
      final byCat = StatsTagReportPolicy.groupRows(
        [r1, r2],
        StatsTagGroupOption.category,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(byCat.length, 1);
      expect(byCat.single.key, 'c1');
      expect(byCat.single.label, 'Σπίτι');

      final bySub = StatsTagReportPolicy.groupRows(
        [r1, r2],
        StatsTagGroupOption.subcategory,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(bySub.map((e) => e.key), ['c1\u0000s1', 'c1\u0000s2']);
      expect(bySub.map((e) => e.label), ['Σπίτι → Ρεύμα', 'Σπίτι → Νερό']);

      final noCategorySub = _tagRow(
        categoryId: null,
        category: '',
        subId: null,
        sub: SubcategoryPolicy.withoutSubcategoryLabel,
      );
      final noCategoryGroups = StatsTagReportPolicy.groupRows(
        [noCategorySub],
        StatsTagGroupOption.subcategory,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(
        noCategoryGroups.single.label,
        SubcategoryPolicy.withoutSubcategoryLabel,
      );

      final byAcc = StatsTagReportPolicy.groupRows(
        [r1, r2],
        StatsTagGroupOption.account,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(byAcc.length, 1);
      expect(byAcc.single.key, 'a1');
      expect(byAcc.single.label, 'Τράπεζα');
    });

    test('day/month groups use injected labels', () {
      final r1 = _tagRow(date: DateTime(2026, 12, 1));
      final r2 = _tagRow(date: DateTime(2026, 11, 5));
      final byDay = StatsTagReportPolicy.groupRows(
        [r1, r2],
        StatsTagGroupOption.day,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(byDay.map((e) => e.label), ['1/12/2026', '5/11/2026']);
      final byMonth = StatsTagReportPolicy.groupRows(
        [r1, r2],
        StatsTagGroupOption.month,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(byMonth.map((e) => e.label), ['12/2026', '11/2026']);
    });

    test('subtotals per tag group', () {
      final r1 = _tagRow(tags: [_tag('t1', 'Άλφα')], amount: -2);
      final r2 = _tagRow(tags: [_tag('t1', 'Άλφα')], amount: -3);
      final r3 = _tagRow(tags: [_tag('t2', 'Βήτα')], amount: -4);
      final groups = StatsTagReportPolicy.groupRows(
        [r1, r2, r3],
        StatsTagGroupOption.tag,
        dayLabel: _day,
        monthLabel: _month,
      );
      expect(StatsTagReportPolicy.subtotals(groups), {
        't1': -5.0,
        't2': -4.0,
      });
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
