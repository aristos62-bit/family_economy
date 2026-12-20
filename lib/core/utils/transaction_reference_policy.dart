// ============================================================
// FILE: transaction_reference_policy.dart
// Path: lib/core/utils/transaction_reference_policy.dart
// Ρόλος: Κανόνες για την ύπαρξη/ενεργότητα κατηγορίας και
// υποκατηγορίας σε κινήσεις (E120).
// - Χωρίς Flutter, Firebase, providers ή I/O: μόνο καθαρές αποφάσεις.
// - Η UI χρησιμοποιεί το αποτέλεσμα πριν την εγγραφή.
// - Ο reconciler χρησιμοποιεί τα ίδια labels/μηνύματα.
// ============================================================

import 'package:family_economy/core/utils/subcategory_policy.dart';

/// Αποτέλεσμα ελέγχου αναφοράς κατηγορίας/υποκατηγορίας.
enum TransactionReferenceStatus {
  ok,
  catalogNotLoaded,
  categoryMissing,
  categoryDeleted,
  categoryHidden,
  subcategoryMissing,
  subcategoryDeleted,
  subcategoryHidden,
}

/// Απόφαση για μία κίνηση με βάση τον τοπικό κατάλογο.
class TransactionReferenceCheck {
  const TransactionReferenceCheck(this.status);

  final TransactionReferenceStatus status;

  /// Ο κατάλογος δεν έχει φορτώσει ακόμη: η εγγραφή επιτρέπεται και η
  /// κίνηση σημαίνεται για επαλήθευση στον συγχρονισμό.
  bool get needsVerification =>
      status == TransactionReferenceStatus.catalogNotLoaded;

  bool get isAllowed => status == TransactionReferenceStatus.ok ||
      status == TransactionReferenceStatus.catalogNotLoaded;

  bool get isBlocked => !isAllowed;

  /// Μήνυμα προς τον χρήστη· κενό όταν η αναφορά είναι έγκυρη.
  String get userMessage {
    switch (status) {
      case TransactionReferenceStatus.ok:
      case TransactionReferenceStatus.catalogNotLoaded:
        return '';
      case TransactionReferenceStatus.categoryMissing:
        return 'Η κατηγορία δεν υπάρχει πλέον. Επιλέξτε ενεργή κατηγορία.';
      case TransactionReferenceStatus.categoryDeleted:
        return 'Η κατηγορία έχει διαγραφεί. Επιλέξτε ενεργή κατηγορία.';
      case TransactionReferenceStatus.categoryHidden:
        return 'Η κατηγορία δεν είναι διαθέσιμη. Επιλέξτε ενεργή κατηγορία.';
      case TransactionReferenceStatus.subcategoryMissing:
        return 'Η υποκατηγορία δεν υπάρχει πλέον. '
            'Επιλέξτε ενεργή υποκατηγορία.';
      case TransactionReferenceStatus.subcategoryDeleted:
        return 'Η υποκατηγορία έχει διαγραφεί. '
            'Επιλέξτε ενεργή υποκατηγορία.';
      case TransactionReferenceStatus.subcategoryHidden:
        return 'Η υποκατηγορία δεν είναι διαθέσιμη. '
            'Επιλέξτε ενεργή υποκατηγορία.';
    }
  }
}

/// Πεδία αναφοράς μιας γραμμής report (SPoT για stats_page/tag_stats_page).
class TransactionReportReferenceFields {
  const TransactionReportReferenceFields({
    required this.accountId,
    required this.accountName,
    required this.categoryId,
    required this.categoryName,
    required this.categoryOrphan,
    required this.subcategoryId,
    required this.subcategoryName,
    required this.subcategoryOrphan,
  });

  final String? accountId;
  final String accountName;
  final String? categoryId;
  final String categoryName;
  final bool categoryOrphan;
  final String? subcategoryId;
  final String subcategoryName;
  final bool subcategoryOrphan;
}

/// Κανόνες αναφορών κίνησης (E120).
class TransactionReferencePolicy {
  TransactionReferencePolicy._();

  /// Ετικέτα για κινήσεις των οποίων η υποκατηγορία δεν είναι πλέον
  /// ενεργή (AUD-060). Εμφανίζεται μόνο σε αναφορές/γραφήματα — καμία
  /// εγγραφή ή διόρθωση δεδομένων.
  static const String orphanSubcategoryLabel = 'Διαγραμμένη υποκατηγορία';

  /// Ετικέτα για κινήσεις των οποίων η κατηγορία δεν είναι πλέον ενεργή.
  static const String orphanCategoryLabel = 'Διαγραμμένη κατηγορία';

  /// Μήνυμα για κίνηση που θα επαληθευτεί στον συγχρονισμό.
  static const String verificationMessage =
      'Η κίνηση θα καταχωρηθεί και θα επαληθευτεί με τον επόμενο '
      'συγχρονισμό.';

  /// Κανονικοποίηση id: κενό/whitespace → `null`.
  static String? normalizeId(String? id) {
    final value = id?.trim() ?? '';
    return value.isEmpty ? null : value;
  }

  /// Ενιαία επίλυση αναφορών για γραμμές report (stats_page/tag_stats_page):
  /// normalized ids, ετικέτες ορφανών + flags. Τα lookups έρχονται από τους
  /// providers (καθαρή συνάρτηση, χωρίς provider deps).
  static TransactionReportReferenceFields resolveReportReferences({
    required String rawAccountId,
    required String? rawCategoryId,
    required String? rawSubcategoryId,
    required ({String id, String name})? Function(String accountId)
        accountLookup,
    required String? Function(String categoryId) categoryNameLookup,
    required ({String name, bool deleted, bool hidden})? Function(
      String categoryId,
      String subcategoryId,
    ) subcategoryLookup,
  }) {
    final account = accountLookup(rawAccountId);
    final catId = normalizeId(rawCategoryId);
    final categoryNameRaw =
        catId == null ? null : categoryNameLookup(catId);
    final categoryOrphan = catId != null && categoryNameRaw == null;
    final categoryName = catId == null
        ? ''
        : (categoryNameRaw ?? orphanCategoryLabel);

    final subId = normalizeId(rawSubcategoryId);
    var subName = '';
    var subcategoryOrphan = false;
    if (subId == null) {
      subName = SubcategoryPolicy.withoutSubcategoryLabel;
    } else if (catId != null) {
      final sub = subcategoryLookup(catId, subId);
      subcategoryOrphan = sub == null || sub.deleted || sub.hidden;
      subName = subcategoryOrphan ? orphanSubcategoryLabel : sub.name;
    } else {
      subcategoryOrphan = true;
    }

    return TransactionReportReferenceFields(
      accountId: account?.id,
      accountName: account?.name ?? '',
      categoryId: catId,
      categoryName: categoryName,
      categoryOrphan: categoryOrphan,
      subcategoryId: subId,
      subcategoryName: subName,
      subcategoryOrphan: subcategoryOrphan,
    );
  }

  /// Άλλαξε η αναφορά κατηγορίας/υποκατηγορίας;
  static bool referencesChanged({
    required String? oldCategoryId,
    required String? oldSubcategoryId,
    required String? newCategoryId,
    required String? newSubcategoryId,
  }) {
    return normalizeId(oldCategoryId) != normalizeId(newCategoryId) ||
        normalizeId(oldSubcategoryId) != normalizeId(newSubcategoryId);
  }

  /// Έλεγχος με βάση τα flags του τοπικού καταλόγου.
  ///
  /// - Κατάλογος όχι φορτωμένος → `catalogNotLoaded` (επιτρέπεται,
  ///   με επαλήθευση στον συγχρονισμό).
  /// - Κατηγορία που λείπει/διαγράφηκε/κρύφτηκε → μπλοκάρισμα.
  /// - Κίνηση χωρίς υποκατηγορία (legacy null) → αρκεί η κατηγορία.
  /// - Υποκατηγορίες όχι φορτωμένες → `catalogNotLoaded`.
  static TransactionReferenceCheck evaluate({
    required bool catalogLoaded,
    required bool categoryExists,
    required bool categoryDeleted,
    required bool categoryHidden,
    required bool subcategoriesLoaded,
    required bool hasSubcategory,
    required bool subcategoryExists,
    required bool subcategoryDeleted,
    required bool subcategoryHidden,
  }) {
    if (!catalogLoaded) {
      return const TransactionReferenceCheck(
        TransactionReferenceStatus.catalogNotLoaded,
      );
    }

    if (!categoryExists) {
      return const TransactionReferenceCheck(
        TransactionReferenceStatus.categoryMissing,
      );
    }
    if (categoryDeleted) {
      return const TransactionReferenceCheck(
        TransactionReferenceStatus.categoryDeleted,
      );
    }
    if (categoryHidden) {
      return const TransactionReferenceCheck(
        TransactionReferenceStatus.categoryHidden,
      );
    }

    if (!hasSubcategory) {
      return const TransactionReferenceCheck(TransactionReferenceStatus.ok);
    }

    if (!subcategoriesLoaded) {
      return const TransactionReferenceCheck(
        TransactionReferenceStatus.catalogNotLoaded,
      );
    }

    if (!subcategoryExists) {
      return const TransactionReferenceCheck(
        TransactionReferenceStatus.subcategoryMissing,
      );
    }
    if (subcategoryDeleted) {
      return const TransactionReferenceCheck(
        TransactionReferenceStatus.subcategoryDeleted,
      );
    }
    if (subcategoryHidden) {
      return const TransactionReferenceCheck(
        TransactionReferenceStatus.subcategoryHidden,
      );
    }

    return const TransactionReferenceCheck(TransactionReferenceStatus.ok);
  }

  /// Ο λόγος αποτυχίας προγραμματισμένης κίνησης αφορά αναφορά;
  static bool isReferenceFailureReason(String? reason) {
    final value = reason?.trim() ?? '';
    return value == categoryMissingReason ||
        value == categoryDeletedReason ||
        value == subcategoryMissingReason ||
        value == subcategoryDeletedReason;
  }

  // Σταθερά reasons — ίδια με τα πεδία του scheduled service.
  static const String categoryMissingReason = 'category_missing';
  static const String categoryDeletedReason = 'category_deleted';
  static const String subcategoryMissingReason = 'subcategory_missing';
  static const String subcategoryDeletedReason = 'subcategory_deleted';

  /// Μήνυμα αποτυχίας για τον λόγο που έδωσε ο server/reconciler.
  static String failureMessage(String? reason) {
    switch (reason?.trim() ?? '') {
      case categoryMissingReason:
        return 'Η κατηγορία δεν υπάρχει πλέον.';
      case categoryDeletedReason:
        return 'Η κατηγορία έχει διαγραφεί.';
      case subcategoryMissingReason:
        return 'Η υποκατηγορία δεν υπάρχει πλέον.';
      case subcategoryDeletedReason:
        return 'Η υποκατηγορία έχει διαγραφεί.';
      default:
        return 'Η κατηγορία ή η υποκατηγορία δεν υπάρχει πλέον.';
    }
  }
}
