// ============================================================
// FILE: category_lifecycle_policy.dart
// Path: lib/core/utils/category_lifecycle_policy.dart
// Ρόλος: Ένα σημείο αλήθειας για το όνομα και τον κύκλο ζωής
// κατηγοριών/υποκατηγοριών (E150).
// - Καθαρό Dart, 0 Flutter/Firebase: ελέγξιμο χωρίς emulator.
// - Το όνομα ελέγχεται σε UTF-16 code units (`.length`), όπως το `size()`
//   των Firestore rules: 100 emoji = 200 units δεκτά, 101 emoji = 202
//   απορρίπτονται (device test E150).
// - Οι απορρίψεις διαγραφής/εγγραφής είναι typed και δεν μετατρέπονται
//   ποτέ σε `WriteOutcome.failed` από την UI.
// ============================================================

/// Μέγιστο μήκος ονόματος — ίδιο όριο με τα `firestore.rules`
/// (`strMax(name, 200)`).
const int categoryMaxNameLength = 200;

/// Σφάλμα ονόματος κατηγορίας/υποκατηγορίας.
enum CategoryNameError {
  empty,
  tooLong,
}

/// Αποτέλεσμα ελέγχου ονόματος: κανονικοποιημένο όνομα + προαιρετικό σφάλμα.
class CategoryNameValidation {
  const CategoryNameValidation._({
    required this.normalizedName,
    this.error,
  });

  /// Το όνομα με αφαιρεμένα leading/trailing κενά.
  final String normalizedName;

  /// `null` όταν το όνομα είναι έγκυρο.
  final CategoryNameError? error;

  bool get isValid => error == null;

  /// Ελληνικό μήνυμα για inline εμφάνιση.
  String? get message => switch (error) {
    CategoryNameError.empty => 'Το όνομα δεν μπορεί να είναι κενό',
    CategoryNameError.tooLong =>
      'Το όνομα δεν μπορεί να υπερβαίνει τους '
          '$categoryMaxNameLength χαρακτήρες',
    null => null,
  };

  static CategoryNameValidation validate(String? raw) {
    final normalized = (raw ?? '').trim();
    if (normalized.isEmpty) {
      return const CategoryNameValidation._(
        normalizedName: '',
        error: CategoryNameError.empty,
      );
    }
    // Το `String.length` μετρά UTF-16 code units — ίδια μέτρηση με το
    // `size()` των Firestore rules (device test E150: 100 emoji OK, 101 όχι).
    if (normalized.length > categoryMaxNameLength) {
      return CategoryNameValidation._(
        normalizedName: normalized,
        error: CategoryNameError.tooLong,
      );
    }
    return CategoryNameValidation._(normalizedName: normalized);
  }
}

/// Απόρριψη εγγραφής/διαγραφής πριν ή αντί για πραγματικό write.
///
/// Η UI εμφανίζει πάντα το [message] και **δεν** καλεί
/// `AppMessenger.showWriteOutcome` όταν υπάρχει rejection.
enum CategoryWriteRejection {
  emptyName,
  nameTooLong,
  duplicateCategoryName,
  duplicateSubcategoryName,
  blockedTransactions,
  blockedBudgets,
  checkUnknown;

  String get message => switch (this) {
    CategoryWriteRejection.emptyName =>
      'Το όνομα δεν μπορεί να είναι κενό',
    CategoryWriteRejection.nameTooLong =>
      'Το όνομα δεν μπορεί να υπερβαίνει τους '
          '$categoryMaxNameLength χαρακτήρες',
    CategoryWriteRejection.duplicateCategoryName =>
      'Η κατηγορία υπάρχει ήδη',
    CategoryWriteRejection.duplicateSubcategoryName =>
      'Η υποκατηγορία υπάρχει ήδη σε αυτή την κατηγορία',
    CategoryWriteRejection.blockedTransactions =>
      'Δεν μπορεί να διαγραφεί - έχει συνδεδεμένες συναλλαγές',
    CategoryWriteRejection.blockedBudgets =>
      'Δεν μπορεί να διαγραφεί - έχει συνδεδεμένους προϋπολογισμούς',
    CategoryWriteRejection.checkUnknown =>
      'Δεν ήταν δυνατός ο έλεγχος διαγραφής. Δοκιμάστε ξανά.',
  };
}

/// Έκβαση του advisory ελέγχου πριν από διαγραφή (L51).
enum CategoryDeleteOutcome {
  allowed,
  blockedTransactions,
  blockedBudgets,
  unknown,
}

/// Απόφαση του `CategoriesProvider.checkCanDelete`.
class CategoryDeleteDecision {
  const CategoryDeleteDecision(this.outcome);

  static const CategoryDeleteDecision allowed = CategoryDeleteDecision(
    CategoryDeleteOutcome.allowed,
  );

  static const CategoryDeleteDecision blockedTransactions =
      CategoryDeleteDecision(CategoryDeleteOutcome.blockedTransactions);

  static const CategoryDeleteDecision blockedBudgets = CategoryDeleteDecision(
    CategoryDeleteOutcome.blockedBudgets,
  );

  static const CategoryDeleteDecision unknown = CategoryDeleteDecision(
    CategoryDeleteOutcome.unknown,
  );

  final CategoryDeleteOutcome outcome;

  bool get canDelete => outcome == CategoryDeleteOutcome.allowed;

  /// Μήνυμα policy για τον διάλογο ενεργειών και για την περίπτωση που ο
  /// επανέλεγχος μέσα στη διαγραφή απορρίψει την ενέργεια.
  String? get message => rejection?.message;

  CategoryWriteRejection? get rejection => switch (outcome) {
    CategoryDeleteOutcome.allowed => null,
    CategoryDeleteOutcome.blockedTransactions =>
      CategoryWriteRejection.blockedTransactions,
    CategoryDeleteOutcome.blockedBudgets =>
      CategoryWriteRejection.blockedBudgets,
    CategoryDeleteOutcome.unknown => CategoryWriteRejection.checkUnknown,
  };
}

/// Καθαροί κανόνες του κύκλου ζωής.
class CategoryLifecyclePolicy {
  CategoryLifecyclePolicy._();

  /// Μέγιστο μήκος ονόματος (UTF-16 code units, ίδιο με τα rules).
  static const int maxNameLength = categoryMaxNameLength;

  static final RegExp _whitespace = RegExp(r'\s+');

  /// Κλειδί σύγκρισης ονομάτων: trim, σύμπτυξη εσωτερικών κενών, lowercase,
  /// και ομογενοποίηση τελικού σίγμα (`ς` → `σ`) ώστε «ΧΩΡΙΣ»/«χωρίς» να
  /// συγκρίνονται ίσα (το `toLowerCase()` παράγει `σ`, όχι `ς`).
  ///
  /// Χρησιμοποιείται για τον έλεγχο διπλότυπων (L52) και για την εύρεση της
  /// default υποκατηγορίας, ώστε οι δύο ροές να έχουν την ίδια κανονικοποίηση.
  static String nameKey(String raw) {
    return raw
        .trim()
        .replaceAll(_whitespace, ' ')
        .toLowerCase()
        .replaceAll('ς', 'σ');
  }

  /// Επόμενη θέση εμφάνισης από **raw** docs: `max + 1`, κενό → `1`.
  static int nextDisplayOrder(Iterable<int> orders) {
    var max = 0;
    var hasAny = false;
    for (final order in orders) {
      hasAny = true;
      if (order > max) max = order;
    }
    return hasAny ? max + 1 : 1;
  }
}
