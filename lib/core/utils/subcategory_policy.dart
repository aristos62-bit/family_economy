// ============================================================
// FILE: subcategory_policy.dart
// Path: lib/core/utils/subcategory_policy.dart
// Ρόλος: Ένα σημείο αλήθειας για κινήσεις χωρίς υποκατηγορία (AUD-059)
// και για την πραγματική default υποκατηγορία (AUD-061).
// - Κλειδί, κείμενο και αναγνώριση κενού (null / '' / whitespace).
// - Κανόνας επιλογής για αναφορές, exports και γραφήματα.
// - Σταθερό id/όνομα και πλάνο δημιουργίας default υποκατηγορίας.
// - Χωρίς Flutter/Firebase: μόνο καθαρές συναρτήσεις.
// ============================================================

/// Πλάνο για την εξασφάλιση πραγματικής default υποκατηγορίας (AUD-061).
enum DefaultSubcategoryPlan {
  /// Υπάρχει ήδη ενεργή default με το αναμενόμενο όνομα.
  useActive,

  /// Υπάρχει διαγραμμένη default (όχι hidden) → μόνο un-delete.
  restoreDeleted,

  /// Δεν υπάρχει default και το σταθερό id είναι ελεύθερο.
  createFixedId,

  /// Το σταθερό id είναι κατειλημμένο ή υπάρχει hidden default → auto id.
  createAutoId,
}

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
    Set<String> orphanSubcategoryCategoryIds = const <String>{},
  }) {
    if (subcategoryIds.isEmpty &&
        withoutSubcategoryCategoryIds.isEmpty &&
        orphanSubcategoryCategoryIds.isEmpty) {
      return true;
    }

    if (isWithoutSubcategory(subcategoryId)) {
      return categoryId != null &&
          withoutSubcategoryCategoryIds.contains(categoryId);
    }

    if (subcategoryIds.contains(subcategoryId)) return true;

    // AUD-060: κινήσεις με υποκατηγορία που δεν υπάρχει πλέον στον κατάλογο
    // συμπεριλαμβάνονται όταν η κατηγορία έχει επιλεγεί πλήρως.
    return categoryId != null &&
        orphanSubcategoryCategoryIds.contains(categoryId);
  }

  // ============================================================
  // E114 — κινήσεις «χωρίς υποκατηγορία» στις αναφορές
  // ============================================================

  /// Η κατηγορία συμμετέχει στις κινήσεις «χωρίς υποκατηγορία».
  ///
  /// Ισχύει όταν η κατηγορία είναι τσεκαρισμένη **και** όλες οι ενεργές
  /// υποκατηγορίες της είναι επιλεγμένες. Κατηγορία χωρίς ενεργές
  /// υποκατηγορίες θεωρείται ότι τις έχει επιλέξει όλες (κενό σύνολο), ώστε
  /// παλιές κινήσεις με `subcategory_id == null` να μη χάνονται σιωπηλά.
  static bool selectsWithoutSubcategory({
    required bool categorySelected,
    required Iterable<String> activeSubcategoryIds,
    required Map<String, bool> selectedBySubcategoryId,
  }) {
    if (!categorySelected) return false;

    for (final id in activeSubcategoryIds) {
      if (selectedBySubcategoryId[id] != true) return false;
    }
    return true;
  }

  /// Υπάρχει έγκυρη επιλογή για το report.
  ///
  /// Μία πραγματική υποκατηγορία αρκεί· κατηγορία χωρίς ενεργές
  /// υποκατηγορίες μετράει όταν είναι τσεκαρισμένη.
  static bool hasAnySelection({
    required bool categorySelected,
    required Iterable<String> activeSubcategoryIds,
    required Map<String, bool> selectedBySubcategoryId,
  }) {
    if (selectedBySubcategoryId.values.any((v) => v == true)) return true;
    return activeSubcategoryIds.isEmpty && categorySelected;
  }

  // ============================================================
  // AUD-061 — πραγματική default υποκατηγορία
  // ============================================================

  /// Σταθερό doc id όταν είναι ελεύθερο. Δεν συγκρούεται με τα ids του
  /// onboarding (`sub-N`, `cat-type-N`) ούτε με Firestore auto-ids.
  static const String defaultSubcategoryDocId = 'sub-default';

  /// Κοινό όνομα default υποκατηγορίας για έσοδα και έξοδα.
  static const String defaultSubcategoryName = 'Χωρίς Υποκατηγορία';

  /// Το πλακίδιο default εμφανίζεται μόνο όταν η κατηγορία έχει φορτώσει
  /// και δεν έχει καμία ενεργή υποκατηγορία.
  static bool shouldOfferDefaultTile({
    required bool loaded,
    required int activeCount,
  }) => loaded && activeCount == 0;

  /// Απόφαση πριν από κάθε εγγραφή· τηρεί τους περιορισμούς των rules
  /// (καμία αλλαγή `hidden`, κανένα update σε υπάρχον doc με `created_at`).
  static DefaultSubcategoryPlan planDefaultSubcategory({
    required bool hasActive,
    required bool hasDeleted,
    required bool hasHidden,
    required bool fixedIdOccupied,
  }) {
    if (hasActive) return DefaultSubcategoryPlan.useActive;
    if (hasDeleted) return DefaultSubcategoryPlan.restoreDeleted;
    if (hasHidden || fixedIdOccupied) {
      return DefaultSubcategoryPlan.createAutoId;
    }
    return DefaultSubcategoryPlan.createFixedId;
  }
}
