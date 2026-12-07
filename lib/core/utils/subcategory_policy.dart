// ============================================================
// FILE: subcategory_policy.dart
// Path: lib/core/utils/subcategory_policy.dart
// Ρόλος: Ένα σημείο αλήθειας για κινήσεις χωρίς υποκατηγορία (AUD-059).
// - Κλειδί, κείμενο και αναγνώριση κενού (null / '' / whitespace).
// - Κανόνας επιλογής για αναφορές, exports και γραφήματα.
// - Χωρίς Flutter/Firebase: μόνο καθαρές συναρτήσεις.
// ============================================================

/// Κανόνας για κινήσεις χωρίς υποκατηγορία («Παράλειψη»).
class SubcategoryPolicy {
  SubcategoryPolicy._();

  /// Εσωτερικό κλειδί για «χωρίς υποκατηγορία» — ίδια σύμβαση με το stats4.
  static const String withoutSubcategoryKey = '__none__';

  /// Κείμενο που εμφανίζεται σε οθόνες, Excel και PDF.
  static const String withoutSubcategoryLabel = 'Χωρίς υποκατηγορία';

  /// `true` για `null`, κενό ή μόνο whitespace.
  static bool isWithoutSubcategory(String? id) =>
      id == null || id.trim().isEmpty;

  /// Επιλογή υποκατηγοριών για αναφορές.
  ///
  /// - Και τα δύο σύνολα κενά → `true` (καμία αλλαγή συμπεριφοράς).
  /// - Κίνηση με πραγματική υποκατηγορία → `true` μόνο αν είναι επιλεγμένη.
  /// - Κίνηση χωρίς υποκατηγορία → `true` μόνο αν η κατηγορία της είναι στο
  ///   [withoutSubcategoryCategoryIds].
  static bool matchesSelection({
    required String? subcategoryId,
    required String? categoryId,
    required Set<String> subcategoryIds,
    required Set<String> withoutSubcategoryCategoryIds,
  }) {
    if (subcategoryIds.isEmpty && withoutSubcategoryCategoryIds.isEmpty) {
      return true;
    }

    if (isWithoutSubcategory(subcategoryId)) {
      return categoryId != null &&
          withoutSubcategoryCategoryIds.contains(categoryId);
    }

    return subcategoryIds.contains(subcategoryId);
  }
}
