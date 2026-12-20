// ============================================================
// FILE: stats_report_policy.dart
// Path: lib/core/utils/stats_report_policy.dart
// Ρόλος: Καθαρή πολιτική για την «Ανάλυση Εσόδων Εξόδων» (stats_page) και
// τα «Στατιστικά από Tags» (tag_stats_page).
// - Γραμμές αναφοράς, επιλογές ταξινόμησης/ομαδοποίησης.
// - Σύνολα, υποσύνολα, ταξινόμηση, ομαδοποίηση.
// - Κατηγορίες που επιλέγουν «χωρίς υποκατηγορία»/ορφανές (AUD-059/060, E114).
// - Τύπος κίνησης για ορφανές κατηγορίες (AUD-060).
// - E125: ελληνική collation στους sorters.
// - E126: grouping keys από IDs/ορφανά flags, όχι εμφανιζόμενα ονόματα.
// - E152: tag report rows με refs (όχι split σε string), tag sort/group εδώ.
// - E155/E156: ενιαία μορφοποίηση tagNames (`formatTagNames`, μία φορά ανά
//   γραμμή) για sort/ετικέτα/exports και στις δύο αναφορές.
// - E158: ετικέτα ομάδας υποκατηγορίας χωρίς κενά μέρη/βέλη.
// - Χωρίς Flutter/Firebase/intl: μόνο καθαρές συναρτήσεις.
// ============================================================

import 'package:family_economy/core/utils/greek_collation_policy.dart';
import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';

/// Μοναδικά tags με βάση το trimmed id (κρατά την πρώτη εμφάνιση).
List<StatsTagRef> _uniqueTagRefs(Iterable<StatsTagRef> tags) {
  final unique = <String, StatsTagRef>{};
  for (final tag in tags) {
    final id = tag.id.trim();
    if (id.isEmpty) continue;
    unique.putIfAbsent(id, () => tag);
  }
  return unique.values.toList(growable: false);
}

/// Μοναδικά tags ταξινομημένα με ελληνική collation (ίδια σειρά παντού:
/// sort, ετικέτα ομάδας, Excel/PDF).
List<StatsTagRef> _sortedUniqueTagRefs(Iterable<StatsTagRef> tags) {
  final unique = _uniqueTagRefs(tags);
  if (unique.isEmpty) return const <StatsTagRef>[];
  final decorated = [
    for (final tag in unique)
      (tag: tag, key: GreekCollationPolicy.sortKey(tag.name)),
  ];
  decorated.sort(
    (a, b) => GreekCollationPolicy.comparePrepared(
      a.key,
      a.tag.name,
      b.key,
      b.tag.name,
    ),
  );
  return [for (final item in decorated) item.tag];
}

/// Ετικέτα ομάδας υποκατηγορίας: χωρίς κενά μέρη/βέλη όταν λείπει η
/// κατηγορία ή η υποκατηγορία.
String _subcategoryGroupLabel(String categoryName, String subcategoryName) {
  if (categoryName.isEmpty) return subcategoryName;
  if (subcategoryName.isEmpty) return categoryName;
  return '$categoryName → $subcategoryName';
}

/// Γραμμή αναφοράς «Ανάλυση Εσόδων Εξόδων».
class StatsReportRow {
  final DateTime date;
  final String accountName;
  final String categoryName;
  final String subcategoryName;
  final double amount;
  final String? notes;
  final String tagNames;

  /// IDs για grouping (E126). Κενό/null = χωρίς αναφορά.
  final String? accountId;
  final String? categoryId;
  final String? subcategoryId;

  /// Ορφανές αναφορές (δεν υπάρχει ενεργή εγγραφή στον κατάλογο).
  final bool categoryOrphan;
  final bool subcategoryOrphan;

  StatsReportRow({
    required this.date,
    required this.accountName,
    required this.categoryName,
    required this.subcategoryName,
    required this.amount,
    this.notes,
    this.tagNames = '',
    this.accountId,
    this.categoryId,
    this.subcategoryId,
    this.categoryOrphan = false,
    this.subcategoryOrphan = false,
  });
}

enum StatsSortOption {
  dateDesc('Ημερομηνία (Νεότερη → Παλαιότερη)'),
  dateAsc('Ημερομηνία (Παλαιότερη → Νεότερη)'),
  amountDesc('Ποσό (Μεγαλύτερο → Μικρότερο)'),
  amountAsc('Ποσό (Μικρότερο → Μεγαλύτερο)'),
  category('Κατηγορία (Αλφαβητικά)'),
  account('Λογαριασμός (Αλφαβητικά)');

  final String label;
  const StatsSortOption(this.label);
}

enum StatsGroupOption {
  none('Χωρίς ομαδοποίηση'),
  category('Ανά Κατηγορία'),
  subcategory('Ανά Υποκατηγορία'),
  account('Ανά Λογαριασμό'),
  day('Ανά Ημέρα'),
  month('Ανά Μήνα');

  final String label;
  const StatsGroupOption(this.label);
}

/// Ομάδα αναφοράς: σταθερό κλειδί [key], εμφανιζόμενη [label] και [rows].
class StatsReportGroup<T> {
  final String key;
  final String label;
  final List<T> rows;

  const StatsReportGroup({
    required this.key,
    required this.label,
    required this.rows,
  });
}

class StatsReportPolicy {
  StatsReportPolicy._();

  /// Ετικέτα/κλειδί όταν δεν υπάρχει ομαδοποίηση.
  static const String allMovementsGroupLabel = 'Όλες οι Κινήσεις';

  /// Κοινό κλειδί ορφανών ομάδων (E126).
  static const String orphanGroupKey = '__orphan__';

  /// Κενό κλειδί (χωρίς υποκατηγορία / χωρίς κατηγορία / χωρίς tag).
  static const String noneGroupKey = SubcategoryPolicy.withoutSubcategoryKey;

  /// Ετικέτα ομάδας tag χωρίς tags.
  static const String noTagGroupLabel = 'Χωρίς Tag';

  /// Άθροισμα ποσών (με πρόσημο) — μέσω του SPoT.
  static double total(Iterable<StatsReportRow> rows) =>
      MovementSumPolicy.sumAmounts(rows.map((row) => row.amount));

  /// Ταξινόμηση in-place (E125: ελληνική collation με προϋπολογισμένα κλειδιά).
  static void sortRows(List<StatsReportRow> rows, StatsSortOption sortBy) {
    switch (sortBy) {
      case StatsSortOption.dateAsc:
        rows.sort((a, b) => a.date.compareTo(b.date));
        break;
      case StatsSortOption.dateDesc:
        rows.sort((a, b) => b.date.compareTo(a.date));
        break;
      case StatsSortOption.amountAsc:
        rows.sort((a, b) => a.amount.abs().compareTo(b.amount.abs()));
        break;
      case StatsSortOption.amountDesc:
        rows.sort((a, b) => b.amount.abs().compareTo(a.amount.abs()));
        break;
      case StatsSortOption.category:
        final decorated = [
          for (final row in rows)
            (
              row: row,
              categoryKey: GreekCollationPolicy.sortKey(row.categoryName),
              subcategoryKey: GreekCollationPolicy.sortKey(
                row.subcategoryName,
              ),
            ),
        ];
        decorated.sort((a, b) {
          final byCategory = GreekCollationPolicy.comparePrepared(
            a.categoryKey,
            a.row.categoryName,
            b.categoryKey,
            b.row.categoryName,
          );
          if (byCategory != 0) return byCategory;
          return GreekCollationPolicy.comparePrepared(
            a.subcategoryKey,
            a.row.subcategoryName,
            b.subcategoryKey,
            b.row.subcategoryName,
          );
        });
        for (var i = 0; i < rows.length; i++) {
          rows[i] = decorated[i].row;
        }
        break;
      case StatsSortOption.account:
        final decorated = [
          for (final row in rows)
            (
              row: row,
              key: GreekCollationPolicy.sortKey(row.accountName),
            ),
        ];
        decorated.sort(
          (a, b) => GreekCollationPolicy.comparePrepared(
            a.key,
            a.row.accountName,
            b.key,
            b.row.accountName,
          ),
        );
        for (var i = 0; i < rows.length; i++) {
          rows[i] = decorated[i].row;
        }
        break;
    }
  }

  static String _categoryKey(StatsReportRow row) {
    if (row.categoryOrphan) return orphanGroupKey;
    final id = row.categoryId?.trim();
    return (id == null || id.isEmpty) ? noneGroupKey : id;
  }

  static String _subcategoryKey(StatsReportRow row) {
    final categoryKey = _categoryKey(row);
    final String subKey;
    if (SubcategoryPolicy.isWithoutSubcategory(row.subcategoryId)) {
      subKey = noneGroupKey;
    } else if (row.subcategoryOrphan) {
      subKey = orphanGroupKey;
    } else {
      subKey = row.subcategoryId!.trim();
    }
    return '$categoryKey\u0000$subKey';
  }

  static String _accountKey(StatsReportRow row) {
    final id = row.accountId?.trim();
    return (id == null || id.isEmpty) ? orphanGroupKey : id;
  }

  /// Ομαδοποίηση σε σειρά πρώτης εμφάνισης. Οι ετικέτες ημέρας/μήνα
  /// έρχονται από τον καλούντα (intl/locale μένουν εκτός policy).
  /// Τα κλειδιά ομάδων είναι σταθερά IDs/flags — όχι εμφανιζόμενα ονόματα.
  static List<StatsReportGroup<StatsReportRow>> groupRows(
    List<StatsReportRow> rows,
    StatsGroupOption groupBy, {
    required String Function(DateTime) dayLabel,
    required String Function(DateTime) monthLabel,
  }) {
    if (groupBy == StatsGroupOption.none) {
      return [
        StatsReportGroup<StatsReportRow>(
          key: allMovementsGroupLabel,
          label: allMovementsGroupLabel,
          rows: rows,
        ),
      ];
    }

    final byKey = <String, StatsReportGroup<StatsReportRow>>{};
    for (final row in rows) {
      final String key;
      final String label;
      switch (groupBy) {
        case StatsGroupOption.category:
          key = _categoryKey(row);
          label = row.categoryName;
          break;
        case StatsGroupOption.subcategory:
          key = _subcategoryKey(row);
          label = _subcategoryGroupLabel(
            row.categoryName,
            row.subcategoryName,
          );
          break;
        case StatsGroupOption.account:
          key = _accountKey(row);
          label = row.accountName;
          break;
        case StatsGroupOption.day:
          label = dayLabel(row.date);
          key = label;
          break;
        case StatsGroupOption.month:
          label = monthLabel(row.date);
          key = label;
          break;
        case StatsGroupOption.none:
          key = allMovementsGroupLabel;
          label = allMovementsGroupLabel;
          break;
      }
      final group = byKey.putIfAbsent(
        key,
        () => StatsReportGroup<StatsReportRow>(
          key: key,
          label: label,
          rows: <StatsReportRow>[],
        ),
      );
      group.rows.add(row);
    }
    return byKey.values.toList(growable: false);
  }

  /// Υποσύνολα ανά ομάδα (κλειδί ομάδας → άθροισμα).
  static Map<String, double> subtotals(
    List<StatsReportGroup<StatsReportRow>> groups,
  ) {
    final result = <String, double>{};
    for (final group in groups) {
      result[group.key] = total(group.rows);
    }
    return result;
  }

  /// Κατηγορίες που συμμετέχουν στις κινήσεις «χωρίς υποκατηγορία»/ορφανές:
  /// τσεκαρισμένες και με όλες τις ενεργές υποκατηγορίες επιλεγμένες
  /// (E114: κατηγορία χωρίς ενεργές υποκατηγορίες μετράει ως πλήρης).
  static Set<String> categoryIdsSelectingWithoutSubcategory({
    required Iterable<String> visibleCategoryIds,
    required Map<String, bool> selectedCategories,
    required Map<String, List<String>> activeSubIdsByCategory,
    required Map<String, Map<String, bool>> selectedSubcategories,
  }) {
    final result = <String>{};
    for (final catId in visibleCategoryIds) {
      if (SubcategoryPolicy.selectsWithoutSubcategory(
        categorySelected: selectedCategories[catId] == true,
        activeSubcategoryIds: activeSubIdsByCategory[catId] ?? const <String>[],
        selectedBySubcategoryId:
            selectedSubcategories[catId] ?? const <String, bool>{},
      )) {
        result.add(catId);
      }
    }
    return result;
  }

  /// AUD-060: τύπος κίνησης ('income'|'expense') για κατηγορίες που δεν
  /// υπάρχουν πλέον στον κατάλογο, από το πρόσημο του ποσού.
  /// Οι μεταφορές και οι κινήσεις χωρίς κατηγορία παραλείπονται.
  static Map<String, String> orphanCategoryTypes({
    required Iterable<({String? categoryId, double amount, bool isTransfer})>
    transactions,
    required bool Function(String categoryId) categoryExists,
  }) {
    final result = <String, String>{};
    for (final t in transactions) {
      if (t.isTransfer) continue;
      final catId = t.categoryId;
      if (catId == null || catId.isEmpty) continue;
      if (categoryExists(catId)) continue;
      result.putIfAbsent(catId, () => t.amount >= 0 ? 'income' : 'expense');
    }
    return result;
  }
}

/// Αναφορά σε tag για chips/exports (E152 — χωρίς split σε string).
class StatsTagRef {
  final String id;
  final String name;
  final String color;

  const StatsTagRef({
    required this.id,
    required this.name,
    required this.color,
  });
}

/// Γραμμή αναφοράς «Στατιστικά από Tags».
class StatsTagReportRow {
  final DateTime date;
  final String accountName;
  final String categoryName;
  final String subcategoryName;
  final double amount;
  final String? notes;
  final List<StatsTagRef> tags;

  /// IDs για grouping (E126) και flags ορφανών.
  final String? accountId;
  final String? categoryId;
  final String? subcategoryId;
  final bool categoryOrphan;
  final bool subcategoryOrphan;

  StatsTagReportRow({
    required this.date,
    required this.accountName,
    required this.categoryName,
    required this.subcategoryName,
    required this.amount,
    this.notes,
    this.tags = const <StatsTagRef>[],
    this.accountId,
    this.categoryId,
    this.subcategoryId,
    this.categoryOrphan = false,
    this.subcategoryOrphan = false,
  });

  /// Κείμενο για Excel/PDF και sort (τα chips χρησιμοποιούν απευθείας το
  /// [tags]): μοναδικά tags ταξινομημένα με ελληνική collation — ίδια σειρά
  /// με την ετικέτα ομάδας. Υπολογίζεται μία φορά ανά γραμμή.
  late final String tagNames = StatsTagReportPolicy.formatTagNames(tags);
}

enum StatsTagSortOption {
  dateDesc('Ημερομηνία (Νεότερη → Παλαιότερη)'),
  dateAsc('Ημερομηνία (Παλαιότερη → Νεότερη)'),
  amountDesc('Ποσό (Μεγαλύτερο → Μικρότερο)'),
  amountAsc('Ποσό (Μικρότερο → Μεγαλύτερο)'),
  category('Κατηγορία (Αλφαβητικά)'),
  account('Λογαριασμός (Αλφαβητικά)'),
  tag('Tag (Αλφαβητικά)');

  final String label;
  const StatsTagSortOption(this.label);
}

enum StatsTagGroupOption {
  none('Χωρίς ομαδοποίηση'),
  tag('Ανά Tag'),
  category('Ανά Κατηγορία'),
  subcategory('Ανά Υποκατηγορία'),
  account('Ανά Λογαριασμό'),
  day('Ανά Ημέρα'),
  month('Ανά Μήνα');

  final String label;
  const StatsTagGroupOption(this.label);
}

class StatsTagReportPolicy {
  StatsTagReportPolicy._();

  /// Άθροισμα ποσών (με πρόσημο) — μέσω του SPoT.
  static double total(Iterable<StatsTagReportRow> rows) =>
      MovementSumPolicy.sumAmounts(rows.map((row) => row.amount));

  /// Ενιαία μορφοποίηση tag names (sort, ετικέτα ομάδας, Excel/PDF και
  /// `stats_page`): μοναδικά, ταξινομημένα με ελληνική collation.
  static String formatTagNames(Iterable<StatsTagRef> tags) =>
      _sortedUniqueTagRefs(tags).map((tag) => tag.name).join(', ');

  /// Ταξινόμηση in-place (ελληνική collation με προϋπολογισμένα κλειδιά).
  static void sortRows(List<StatsTagReportRow> rows, StatsTagSortOption sortBy) {
    switch (sortBy) {
      case StatsTagSortOption.dateAsc:
        rows.sort((a, b) => a.date.compareTo(b.date));
        break;
      case StatsTagSortOption.dateDesc:
        rows.sort((a, b) => b.date.compareTo(a.date));
        break;
      case StatsTagSortOption.amountAsc:
        rows.sort((a, b) => a.amount.abs().compareTo(b.amount.abs()));
        break;
      case StatsTagSortOption.amountDesc:
        rows.sort((a, b) => b.amount.abs().compareTo(a.amount.abs()));
        break;
      case StatsTagSortOption.category:
        final decorated = [
          for (final row in rows)
            (
              row: row,
              categoryKey: GreekCollationPolicy.sortKey(row.categoryName),
              subcategoryKey: GreekCollationPolicy.sortKey(
                row.subcategoryName,
              ),
            ),
        ];
        decorated.sort((a, b) {
          final byCategory = GreekCollationPolicy.comparePrepared(
            a.categoryKey,
            a.row.categoryName,
            b.categoryKey,
            b.row.categoryName,
          );
          if (byCategory != 0) return byCategory;
          return GreekCollationPolicy.comparePrepared(
            a.subcategoryKey,
            a.row.subcategoryName,
            b.subcategoryKey,
            b.row.subcategoryName,
          );
        });
        for (var i = 0; i < rows.length; i++) {
          rows[i] = decorated[i].row;
        }
        break;
      case StatsTagSortOption.account:
        final decorated = [
          for (final row in rows)
            (
              row: row,
              key: GreekCollationPolicy.sortKey(row.accountName),
            ),
        ];
        decorated.sort(
          (a, b) => GreekCollationPolicy.comparePrepared(
            a.key,
            a.row.accountName,
            b.key,
            b.row.accountName,
          ),
        );
        for (var i = 0; i < rows.length; i++) {
          rows[i] = decorated[i].row;
        }
        break;
      case StatsTagSortOption.tag:
        final decorated = <({StatsTagReportRow row, String names, String key})>[];
        for (final row in rows) {
          final names = row.tagNames;
          decorated.add((
            row: row,
            names: names,
            key: GreekCollationPolicy.sortKey(names),
          ));
        }
        decorated.sort(
          (a, b) => GreekCollationPolicy.comparePrepared(
            a.key,
            a.names,
            b.key,
            b.names,
          ),
        );
        for (var i = 0; i < rows.length; i++) {
          rows[i] = decorated[i].row;
        }
        break;
    }
  }

  static String _categoryKey(StatsTagReportRow row) {
    if (row.categoryOrphan) return StatsReportPolicy.orphanGroupKey;
    final id = row.categoryId?.trim();
    return (id == null || id.isEmpty)
        ? StatsReportPolicy.noneGroupKey
        : id;
  }

  static String _subcategoryKey(StatsTagReportRow row) {
    final categoryKey = _categoryKey(row);
    final String subKey;
    if (SubcategoryPolicy.isWithoutSubcategory(row.subcategoryId)) {
      subKey = StatsReportPolicy.noneGroupKey;
    } else if (row.subcategoryOrphan) {
      subKey = StatsReportPolicy.orphanGroupKey;
    } else {
      subKey = row.subcategoryId!.trim();
    }
    return '$categoryKey\u0000$subKey';
  }

  static String _accountKey(StatsTagReportRow row) {
    final id = row.accountId?.trim();
    return (id == null || id.isEmpty)
        ? StatsReportPolicy.orphanGroupKey
        : id;
  }

  static String _tagKey(StatsTagReportRow row) {
    final ids = _uniqueTagRefs(row.tags).map((tag) => tag.id.trim()).toList()
      ..sort();
    if (ids.isEmpty) return StatsReportPolicy.noneGroupKey;
    return ids.join('\u0000');
  }

  static String _tagLabel(StatsTagReportRow row) {
    final names = row.tagNames;
    return names.isEmpty ? StatsReportPolicy.noTagGroupLabel : names;
  }

  /// Ομαδοποίηση σε σειρά πρώτης εμφάνισης.
  /// Το «Ανά Tag» κλειδώνει με ταξινομημένα unique tag IDs (dedupe) —
  /// ομώνυμα tags με διαφορετικά IDs μένουν ξεχωριστές ομάδες.
  static List<StatsReportGroup<StatsTagReportRow>> groupRows(
    List<StatsTagReportRow> rows,
    StatsTagGroupOption groupBy, {
    required String Function(DateTime) dayLabel,
    required String Function(DateTime) monthLabel,
  }) {
    if (groupBy == StatsTagGroupOption.none) {
      return [
        StatsReportGroup<StatsTagReportRow>(
          key: StatsReportPolicy.allMovementsGroupLabel,
          label: StatsReportPolicy.allMovementsGroupLabel,
          rows: rows,
        ),
      ];
    }

    final byKey = <String, StatsReportGroup<StatsTagReportRow>>{};
    for (final row in rows) {
      final String key;
      final String label;
      switch (groupBy) {
        case StatsTagGroupOption.tag:
          key = _tagKey(row);
          label = _tagLabel(row);
          break;
        case StatsTagGroupOption.category:
          key = _categoryKey(row);
          label = row.categoryName;
          break;
        case StatsTagGroupOption.subcategory:
          key = _subcategoryKey(row);
          label = _subcategoryGroupLabel(
            row.categoryName,
            row.subcategoryName,
          );
          break;
        case StatsTagGroupOption.account:
          key = _accountKey(row);
          label = row.accountName;
          break;
        case StatsTagGroupOption.day:
          label = dayLabel(row.date);
          key = label;
          break;
        case StatsTagGroupOption.month:
          label = monthLabel(row.date);
          key = label;
          break;
        case StatsTagGroupOption.none:
          key = StatsReportPolicy.allMovementsGroupLabel;
          label = StatsReportPolicy.allMovementsGroupLabel;
          break;
      }
      final group = byKey.putIfAbsent(
        key,
        () => StatsReportGroup<StatsTagReportRow>(
          key: key,
          label: label,
          rows: <StatsTagReportRow>[],
        ),
      );
      group.rows.add(row);
    }
    return byKey.values.toList(growable: false);
  }

  /// Υποσύνολα ανά ομάδα (κλειδί ομάδας → άθροισμα).
  static Map<String, double> subtotals(
    List<StatsReportGroup<StatsTagReportRow>> groups,
  ) {
    final result = <String, double>{};
    for (final group in groups) {
      result[group.key] = total(group.rows);
    }
    return result;
  }
}
