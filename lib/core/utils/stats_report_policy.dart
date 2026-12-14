// ============================================================
// FILE: stats_report_policy.dart
// Path: lib/core/utils/stats_report_policy.dart
// Ρόλος: Καθαρή πολιτική για την «Ανάλυση Εσόδων Εξόδων» (stats_page).
// - Γραμμές αναφοράς, επιλογές ταξινόμησης/ομαδοποίησης.
// - Σύνολα, υποσύνολα, ταξινόμηση, ομαδοποίηση.
// - Κατηγορίες που επιλέγουν «χωρίς υποκατηγορία»/ορφανές (AUD-059/060, E114).
// - Τύπος κίνησης για ορφανές κατηγορίες (AUD-060).
// - Χωρίς Flutter/Firebase/intl: μόνο καθαρές συναρτήσεις.
// ============================================================

import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';

/// Γραμμή αναφοράς.
class StatsReportRow {
  final DateTime date;
  final String accountName;
  final String categoryName;
  final String subcategoryName;
  final double amount;
  final String? notes;
  final String tagNames;

  StatsReportRow({
    required this.date,
    required this.accountName,
    required this.categoryName,
    required this.subcategoryName,
    required this.amount,
    this.notes,
    this.tagNames = '',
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

class StatsReportPolicy {
  StatsReportPolicy._();

  /// Κλειδί ομάδας όταν δεν υπάρχει ομαδοποίηση.
  static const String allMovementsGroupLabel = 'Όλες οι Κινήσεις';

  /// Άθροισμα ποσών (με πρόσημο) — μέσω του SPoT.
  static double total(Iterable<StatsReportRow> rows) =>
      MovementSumPolicy.sumAmounts(rows.map((row) => row.amount));

  /// Ταξινόμηση in-place.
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
        rows.sort((a, b) {
          final catCompare = a.categoryName.compareTo(b.categoryName);
          if (catCompare != 0) return catCompare;
          return a.subcategoryName.compareTo(b.subcategoryName);
        });
        break;
      case StatsSortOption.account:
        rows.sort((a, b) => a.accountName.compareTo(b.accountName));
        break;
    }
  }

  /// Ομαδοποίηση. Οι ετικέτες ημέρας/μήνα έρχονται από τον καλούντα
  /// (intl/locale μένουν εκτός policy).
  static Map<String, List<StatsReportRow>> groupRows(
    List<StatsReportRow> rows,
    StatsGroupOption groupBy, {
    required String Function(DateTime) dayLabel,
    required String Function(DateTime) monthLabel,
  }) {
    if (groupBy == StatsGroupOption.none) {
      return {allMovementsGroupLabel: rows};
    }

    final grouped = <String, List<StatsReportRow>>{};
    for (final row in rows) {
      final String key;
      switch (groupBy) {
        case StatsGroupOption.category:
          key = row.categoryName;
          break;
        case StatsGroupOption.subcategory:
          key = '${row.categoryName} → ${row.subcategoryName}';
          break;
        case StatsGroupOption.account:
          key = row.accountName;
          break;
        case StatsGroupOption.day:
          key = dayLabel(row.date);
          break;
        case StatsGroupOption.month:
          key = monthLabel(row.date);
          break;
        case StatsGroupOption.none:
          key = allMovementsGroupLabel;
          break;
      }
      grouped.putIfAbsent(key, () => []).add(row);
    }
    return grouped;
  }

  /// Υποσύνολα ανά ομάδα.
  static Map<String, double> subtotals(
    Map<String, List<StatsReportRow>> grouped,
  ) {
    final result = <String, double>{};
    grouped.forEach((key, rows) {
      result[key] = total(rows);
    });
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
