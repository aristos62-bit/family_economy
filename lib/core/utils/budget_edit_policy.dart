// ============================================================
// FILE: budget_edit_policy.dart
// Path: lib/core/utils/budget_edit_policy.dart
// Ρόλος: E106 — καθαρός κανόνας για την επεξεργασία προϋπολογισμού.
// - Το prefill διαβάζει τις υπάρχουσες εγγραφές και δεν μηδενίζει ποσά.
// - Το πλάνο αποθήκευσης επαναχρησιμοποιεί uuid και κρατά ό,τι δεν
//   μπορεί να αναπαραστήσει η φόρμα.
// - Καμία εξάρτηση από Firebase, Flutter ή I/O.
// ============================================================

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
  });

  final List<BudgetEditRow> rows;
  final List<String> deleteUuids;
  final int removedCount;

  /// Κενή φόρμα = καμία αποθήκευση (η φόρμα δεν σβήνει προϋπολογισμό).
  bool get isBlocked => rows.isEmpty;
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

  /// Πλάνο αποθήκευσης:
  /// - γραμμές με τα ποσά της φόρμας (και το υπάρχον uuid όπου ταιριάζει),
  /// - soft-delete μόνο για εγγραφές που η φόρμα μπορεί να αναπαραστήσει,
  /// - `isBlocked` όταν δεν μένει κανένα ποσό.
  ///
  /// Εγγραφές που η φόρμα δεν δείχνει (`total`, ανενεργές, κατηγορίες ή
  /// υποκατηγορίες εκτός λίστας) δεν διαγράφονται ποτέ από εδώ.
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

    for (final budget in existingBudgets) {
      if (budget.deleted) continue;
      if (!budget.isActive ||
          !_editableTypes.contains(budget.budgetType) ||
          budget.categoryId == null) {
        preservedUuids.add(budget.uuid);
        continue;
      }

      final categoryId = budget.categoryId!;
      final visibleSubs = visibleSubcategories[categoryId];
      if (visibleSubs == null) {
        preservedUuids.add(budget.uuid);
        continue;
      }

      if (budget.isSubcategoryBudget) {
        final subcategoryId = budget.subcategoryId;
        if (subcategoryId == null || !visibleSubs.contains(subcategoryId)) {
          preservedUuids.add(budget.uuid);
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
    );
  }

  static String _key(String categoryId, String? subcategoryId) =>
      '$categoryId|${subcategoryId ?? ''}';

  static double _normalize(double value) {
    if (!value.isFinite) return 0;
    return (value * 100).roundToDouble() / 100;
  }
}
