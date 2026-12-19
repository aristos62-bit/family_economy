// ============================================================
// FILE: category_budget_usage.dart
// Path: lib/core/utils/category_budget_usage.dart
// Ρόλος: Πόσοι **ενεργοί** προϋπολογισμοί «δείχνουν» σε κατηγορία ή
// υποκατηγορία (E150).
// Καθαρό Dart, 0 I/O — ελέγξιμο χωρίς Firebase.
//
// Γιατί όχι `BudgetsProvider`: ο listener φιλτράρει μόνο ό,τι εμφανίζεται
// στην τρέχουσα περίοδο. Το gate της διαγραφής χρειάζεται **όλα** τα docs
// που είναι ενεργά (strict: `deleted == false && is_active == true`).
// Legacy docs χωρίς `is_active` ή ανενεργά budgets δεν μπλοκάρουν (L51).
// ============================================================

/// Αποτέλεσμα μέτρησης budgets για κατηγορία/υποκατηγορία.
class CategoryBudgetUsage {
  const CategoryBudgetUsage({required this.total});

  /// Μηδενική χρήση (και για ασφαλή default).
  static const CategoryBudgetUsage none = CategoryBudgetUsage(total: 0);

  /// Πλήθος ενεργών budgets που ταιριάζουν.
  final int total;

  bool get hasAny => total > 0;

  /// Μετρά docs της συλλογής `budgets` **ως raw maps**.
  ///
  /// Κανόνες:
  /// - strict gate: `deleted == false` **και** `is_active == true`
  ///   (λείπον/legacy ή ανενεργό → εκτός),
  /// - `category_id == categoryUuid` (trimmed),
  /// - αν δοθεί [subcategoryUuid], απαιτείται **και**
  ///   `subcategory_id == subcategoryUuid` — τα ids `sub-1…n` του onboarding
  ///   επαναλαμβάνονται ανά κατηγορία, άρα το `category_id` μόνο δεν αρκεί.
  static CategoryBudgetUsage count(
    Iterable<Map<String, dynamic>> budgetDocs,
    String categoryUuid, {
    String? subcategoryUuid,
  }) {
    final categoryId = categoryUuid.trim();
    if (categoryId.isEmpty) return none;

    final subcategoryId = subcategoryUuid?.trim();
    final hasSubcategory =
        subcategoryId != null && subcategoryId.isNotEmpty;

    var total = 0;
    for (final data in budgetDocs) {
      if (data['deleted'] != false) continue;
      if (data['is_active'] != true) continue;

      final docCategoryId = data['category_id'];
      if (docCategoryId is! String || docCategoryId.trim() != categoryId) {
        continue;
      }

      if (hasSubcategory) {
        final docSubcategoryId = data['subcategory_id'];
        if (docSubcategoryId is! String ||
            docSubcategoryId.trim() != subcategoryId) {
          continue;
        }
      }

      total++;
    }

    return CategoryBudgetUsage(total: total);
  }
}
