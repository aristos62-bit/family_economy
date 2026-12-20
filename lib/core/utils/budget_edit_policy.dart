// ============================================================
// FILE: budget_edit_policy.dart
// Path: lib/core/utils/budget_edit_policy.dart
// Ρόλος: E106 — καθαρός κανόνας για την επεξεργασία προϋπολογισμού.
// - Το prefill διαβάζει τις υπάρχουσες εγγραφές και δεν μηδενίζει ποσά.
// - Το πλάνο αποθήκευσης επαναχρησιμοποιεί uuid και κρατά ό,τι δεν
//   μπορεί να αναπαραστήσει η φόρμα.
// - Καμία εξάρτηση από Firebase, Flutter ή I/O.
// ============================================================

import 'package:family_economy/core/utils/calendar_date_policy.dart';
import 'package:family_economy/models/budget_model.dart';

/// Ποσά που προκύπτουν από τις ήδη αποθηκευμένες εγγραφές μιας ομάδας.
class BudgetEditPrefill {
  const BudgetEditPrefill({
    required this.categoryAmounts,
    required this.subcategoryAmounts,
    required this.manualCategories,
  });

  final Map<String, double> categoryAmounts;
  final Map<String, double> subcategoryAmounts;

  /// Κατηγορίες με χειροκίνητο ποσό κατηγορίας (όχι άθροισμα υποκατηγοριών).
  final Set<String> manualCategories;
}

/// Μία γραμμή του πλάνου αποθήκευσης.
class BudgetEditRow {
  const BudgetEditRow({
    required this.categoryId,
    required this.subcategoryId,
    required this.amount,
    this.existing,
  });

  final String categoryId;
  final String? subcategoryId;
  final double amount;

  /// Η υπάρχουσα εγγραφή που επαναχρησιμοποιείται (null = νέα γραμμή).
  final BudgetModel? existing;

  String? get existingUuid => existing?.uuid;
}

/// Το πλάνο αποθήκευσης μιας ομάδας.
class BudgetEditPlan {
  const BudgetEditPlan({
    required this.rows,
    required this.deleteUuids,
    required this.removedCount,
    this.preserved = const <BudgetModel>[],
  });

  final List<BudgetEditRow> rows;
  final List<String> deleteUuids;
  final int removedCount;

  /// E136: ενεργές εγγραφές που η φόρμα δεν αναπαριστά (off-list
  /// κατηγορίες/υποκατηγορίες, ανενεργές), εκτός από legacy `total` (E135:
  /// δεν αγγίζεται). Δεν διαγράφονται· μεταφέρονται στη νέα ταυτότητα ομάδας
  /// με [BudgetEditPolicy.carryPreservedToGroup].
  final List<BudgetModel> preserved;

  /// Κενή φόρμα = καμία αποθήκευση (η φόρμα δεν σβήνει προϋπολογισμό).
  bool get isBlocked => rows.isEmpty;
}

/// E136: η ταυτότητα ομάδας που θα γραφτεί στα preserved μέλη.
class BudgetEditGroupIdentity {
  const BudgetEditGroupIdentity({
    required this.name,
    required this.accountId,
    required this.periodType,
    required this.startDate,
    required this.endDate,
  });

  final String? name;
  final String? accountId;
  final String periodType;
  final DateTime startDate;
  final DateTime endDate;

  /// Ίδια ταυτότητα; Οι ημερομηνίες συγκρίνονται ημερολογιακά (E140), ώστε
  /// διαφορά ώρας στην ίδια ημέρα να μην προκαλεί περιττή εγγραφή.
  bool matches(BudgetModel budget) {
    return (budget.name ?? '') == (name ?? '') &&
        budget.accountId == accountId &&
        budget.periodType == periodType &&
        CalendarDatePolicy.dateOnly(budget.startDate) ==
            CalendarDatePolicy.dateOnly(startDate) &&
        CalendarDatePolicy.dateOnly(budget.endDate) ==
            CalendarDatePolicy.dateOnly(endDate);
  }
}

/// Είσοδος κατηγορίας για το πλάνο (χωρίς εξάρτηση από `CategoryModel`).
class BudgetEditCategoryInput {
  const BudgetEditCategoryInput({
    required this.categoryId,
    required this.subcategoryIds,
  });

  final String categoryId;
  final List<String> subcategoryIds;
}

class BudgetEditPolicy {
  BudgetEditPolicy._();

  static const Set<String> _editableTypes = {'category', 'subcategory'};

  /// Prefill με κανόνες:
  /// (α) εγγραφή `subcategory` → ποσό στην υποκατηγορία,
  /// (β) εγγραφή `category` → ποσό στη κατηγορία (χειροκίνητο),
  /// (γ) αν υπάρχουν ποσά υποκατηγοριών, το ποσό κατηγορίας = άθροισμά τους,
  /// (δ) μηδενικά/αρνητικά δεν σβήνουν θετικό αποθηκευμένο ποσό.
  static BudgetEditPrefill buildPrefill({
    required List<BudgetModel> existingBudgets,
  }) {
    final categoryAmounts = <String, double>{};
    final subcategoryAmounts = <String, double>{};
    final manualCategories = <String>{};
    final subSumByCategory = <String, double>{};

    for (final budget in existingBudgets) {
      if (budget.deleted || !budget.isActive) continue;
      if (!_editableTypes.contains(budget.budgetType)) continue;

      final categoryId = budget.categoryId;
      if (categoryId == null) continue;

      final amount = _normalize(budget.amount);
      if (amount <= 0) continue;

      if (budget.isSubcategoryBudget) {
        final subcategoryId = budget.subcategoryId;
        if (subcategoryId == null) continue;
        subcategoryAmounts[subcategoryId] = amount;
        subSumByCategory[categoryId] = _normalize(
          (subSumByCategory[categoryId] ?? 0) + amount,
        );
      } else if (budget.isCategoryBudget) {
        categoryAmounts[categoryId] = amount;
        manualCategories.add(categoryId);
      }
    }

    // (γ) Το άθροισμα των υποκατηγοριών υπερισχύει του ποσού κατηγορίας.
    for (final entry in subSumByCategory.entries) {
      if (entry.value <= 0) continue;
      categoryAmounts[entry.key] = entry.value;
      manualCategories.remove(entry.key);
    }

    return BudgetEditPrefill(
      categoryAmounts: categoryAmounts,
      subcategoryAmounts: subcategoryAmounts,
      manualCategories: manualCategories,
    );
  }

  /// E151: σταθερό κλειδί ταυτότητας ομάδας προϋπολογισμών — μόνο IDs και
  /// κανονικοποιημένα πεδία, ποτέ εμφανιζόμενα ονόματα (π.χ. όνομα
  /// λογαριασμού ή fallback «Προϋπολογισμός»).
  ///
  /// Ίδια ταυτότητα: όνομα (`null`/κενό ίσο), `accountId` (`null` = όλοι) και
  /// ίδια ημερολογιακή ημέρα έναρξης/λήξης (`CalendarDatePolicy.dateOnly`,
  /// E140). Χρησιμοποιείται και από τη λίστα (`budget_page`) και από το
  /// [groupActionMembers], ώστε να μην υπάρχουν δύο κανόνες ομαδοποίησης.
  static String groupKey(BudgetModel budget) {
    final name = budget.name ?? '';
    final accountId = budget.accountId ?? '';
    final start = CalendarDatePolicy.dateOnly(budget.startDate);
    final end = CalendarDatePolicy.dateOnly(budget.endDate);
    return '$name\u0000$accountId\u0000'
        '${start.year}-${start.month}-${start.day}\u0000'
        '${end.year}-${end.month}-${end.day}';
  }

  /// Μέλη ίδιας ομάδας για ενέργειες της σελίδας Προϋπολογισμών
  /// (επεξεργασία/διαγραφή/μετακίνηση): ίδιο [groupKey] (E151: όνομα,
  /// λογαριασμός και ημερολογιακό εύρος — όχι εμφανιζόμενα ονόματα).
  ///
  /// E135: τα legacy `total` budgets δεν ανήκουν σε ενέργειες ομάδας και
  /// αντιμετωπίζονται μόνο με ρητό καθαρισμό.
  static List<BudgetModel> groupActionMembers({
    required Iterable<BudgetModel> budgets,
    required BudgetModel anchor,
  }) {
    final anchorKey = groupKey(anchor);
    return <BudgetModel>[
      for (final budget in budgets)
        if (!budget.deleted &&
            budget.isActive &&
            !budget.isTotalBudget &&
            groupKey(budget) == anchorKey)
          budget,
    ];
  }

  static List<BudgetModel> carryPreservedToGroup({
    required List<BudgetModel> preserved,
    required BudgetEditGroupIdentity identity,
    required DateTime updatedAt,
  }) {
    final carried = <BudgetModel>[];
    for (final budget in preserved) {
      if (budget.deleted || budget.uuid.isEmpty) continue;
      if (budget.isTotalBudget) continue; // E135: legacy total μένει άθικτο
      if (identity.matches(budget)) continue;
      // E149: αν η ομάδα αλλάζει ρητά λογαριασμό, το παλιό scope
      // λογαριασμών δεν ισχύει πια· αλλιώς διατηρείται μαζί με το scope
      // υποκατηγοριών.
      final accountChanged = budget.accountId != identity.accountId;
      carried.add(
        budget.withGroupIdentity(
          name: identity.name,
          accountId: identity.accountId,
          periodType: identity.periodType,
          startDate: identity.startDate,
          endDate: identity.endDate,
          updatedAt: updatedAt,
          clearAccountScope: accountChanged,
        ),
      );
    }
    return List.unmodifiable(carried);
  }

  /// Πλάνο αποθήκευσης:
  /// - γραμμές με τα ποσά της φόρμας (και το υπάρχον uuid όπου ταιριάζει),
  /// - soft-delete μόνο για εγγραφές που η φόρμα μπορεί να αναπαραστήσει,
  /// - `isBlocked` όταν δεν μένει κανένα ποσό.
  ///
  /// Εγγραφές που η φόρμα δεν δείχνει (off-list κατηγορίες/υποκατηγορίες,
  /// ανενεργές) δεν διαγράφονται ποτέ από εδώ· τα legacy `total` δεν μπαίνουν
  /// ούτε σε preserved/delete (E135: μένουν άθικτα μέχρι ρητό καθαρισμό).
  static BudgetEditPlan buildPlan({
    required List<BudgetEditCategoryInput> categories,
    required Map<String, double> categoryAmounts,
    required Map<String, double> subcategoryAmounts,
    required Map<String, bool> manualCategories,
    required List<BudgetModel> existingBudgets,
  }) {
    final visibleSubcategories = <String, Set<String>>{
      for (final category in categories)
        category.categoryId: category.subcategoryIds.toSet(),
    };

    final existingByKey = <String, BudgetModel>{};
    final preservedUuids = <String>{};
    final preserved = <BudgetModel>[];

    for (final budget in existingBudgets) {
      if (budget.deleted) continue;
      // E135: legacy total δεν αγγίζεται — ούτε preserved/carry ούτε delete.
      if (budget.isTotalBudget) continue;
      if (!budget.isActive ||
          !_editableTypes.contains(budget.budgetType) ||
          budget.categoryId == null) {
        preservedUuids.add(budget.uuid);
        preserved.add(budget);
        continue;
      }

      final categoryId = budget.categoryId!;
      final visibleSubs = visibleSubcategories[categoryId];
      if (visibleSubs == null) {
        preservedUuids.add(budget.uuid);
        preserved.add(budget);
        continue;
      }

      if (budget.isSubcategoryBudget) {
        final subcategoryId = budget.subcategoryId;
        if (subcategoryId == null || !visibleSubs.contains(subcategoryId)) {
          preservedUuids.add(budget.uuid);
          preserved.add(budget);
          continue;
        }
      }

      final key = _key(
        categoryId,
        budget.isSubcategoryBudget ? budget.subcategoryId : null,
      );
      existingByKey.putIfAbsent(key, () => budget);
    }

    final rows = <BudgetEditRow>[];
    final reusedUuids = <String>{};

    for (final category in categories) {
      final categoryId = category.categoryId;
      final manual = manualCategories[categoryId] ?? false;
      final categoryAmount = _normalize(categoryAmounts[categoryId] ?? 0);

      double subSum = 0;
      if (!manual) {
        for (final subcategoryId in category.subcategoryIds) {
          final amount = _normalize(subcategoryAmounts[subcategoryId] ?? 0);
          if (amount <= 0) continue;

          subSum = _normalize(subSum + amount);
          final row = BudgetEditRow(
            categoryId: categoryId,
            subcategoryId: subcategoryId,
            amount: amount,
            existing: existingByKey[_key(categoryId, subcategoryId)],
          );
          rows.add(row);
          final uuid = row.existingUuid;
          if (uuid != null) reusedUuids.add(uuid);
        }
      }

      final parentAmount = manual
          ? categoryAmount
          : (subSum > 0 ? subSum : categoryAmount);

      if (parentAmount <= 0) continue;

      final parent = BudgetEditRow(
        categoryId: categoryId,
        subcategoryId: null,
        amount: parentAmount,
        existing: existingByKey[_key(categoryId, null)],
      );
      rows.add(parent);
      final uuid = parent.existingUuid;
      if (uuid != null) reusedUuids.add(uuid);
    }

    final deleteUuids = <String>[];
    final seen = <String>{};
    for (final budget in existingBudgets) {
      if (budget.deleted || !budget.isActive) continue;
      if (!_editableTypes.contains(budget.budgetType)) continue;

      final categoryId = budget.categoryId;
      if (categoryId == null || !visibleSubcategories.containsKey(categoryId)) {
        continue;
      }
      if (preservedUuids.contains(budget.uuid)) continue;
      if (reusedUuids.contains(budget.uuid)) continue;
      if (budget.uuid.isEmpty) continue;
      if (seen.add(budget.uuid)) {
        deleteUuids.add(budget.uuid);
      }
    }

    return BudgetEditPlan(
      rows: List.unmodifiable(rows),
      deleteUuids: List.unmodifiable(deleteUuids),
      removedCount: deleteUuids.length,
      preserved: List.unmodifiable(preserved),
    );
  }

  /// E138: «χρησιμοποιημένο» ποσό φόρμας σε cents.
  ///
  /// Πηγή αλήθειας είναι μόνο τα ποσά κατηγοριών: το άθροισμα υποκατηγοριών
  /// γράφεται ήδη στο αντίστοιχο ποσό κατηγορίας, οπότε πρόσθεση και των δύο
  /// διπλομετρά κάθε κατηγορία με υποκατηγορίες.
  static int totalUsedCents({
    required Map<String, double> categoryAmounts,
    String? categoryFilter,
  }) {
    var cents = 0;
    for (final entry in categoryAmounts.entries) {
      if (categoryFilter != null && entry.key != categoryFilter) continue;
      final amount = entry.value;
      if (!amount.isFinite || amount <= 0) continue;
      cents += (amount * 100).round();
    }
    return cents;
  }

  /// E138: «χρησιμοποιημένο» ποσό φόρμας σε ευρώ.
  static double totalUsed({
    required Map<String, double> categoryAmounts,
    String? categoryFilter,
  }) {
    return totalUsedCents(
          categoryAmounts: categoryAmounts,
          categoryFilter: categoryFilter,
        ) /
        100.0;
  }

  static String _key(String categoryId, String? subcategoryId) =>
      '$categoryId|${subcategoryId ?? ''}';

  static double _normalize(double value) {
    if (!value.isFinite) return 0;
    return (value * 100).roundToDouble() / 100;
  }
}
