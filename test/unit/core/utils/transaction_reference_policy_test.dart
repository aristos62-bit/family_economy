// ============================================================
// FILE: transaction_reference_policy_test.dart
// Path: test/unit/core/utils/transaction_reference_policy_test.dart
// Ρόλος: Tests για τον έλεγχο αναφορών κίνησης (E120).
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/transaction_reference_policy.dart';

TransactionReferenceCheck _check({
  bool catalogLoaded = true,
  bool categoryExists = true,
  bool categoryDeleted = false,
  bool categoryHidden = false,
  bool subcategoriesLoaded = true,
  bool hasSubcategory = true,
  bool subcategoryExists = true,
  bool subcategoryDeleted = false,
  bool subcategoryHidden = false,
}) {
  return TransactionReferencePolicy.evaluate(
    catalogLoaded: catalogLoaded,
    categoryExists: categoryExists,
    categoryDeleted: categoryDeleted,
    categoryHidden: categoryHidden,
    subcategoriesLoaded: subcategoriesLoaded,
    hasSubcategory: hasSubcategory,
    subcategoryExists: subcategoryExists,
    subcategoryDeleted: subcategoryDeleted,
    subcategoryHidden: subcategoryHidden,
  );
}

void main() {
  group('TransactionReferencePolicy.evaluate', () {
    test('valid category + subcategory -> ok', () {
      final result = _check();
      expect(result.status, TransactionReferenceStatus.ok);
      expect(result.isAllowed, isTrue);
      expect(result.needsVerification, isFalse);
      expect(result.userMessage, isEmpty);
    });

    test('χωρίς υποκατηγορία αρκεί η έγκυρη κατηγορία', () {
      final result = _check(hasSubcategory: false);
      expect(result.status, TransactionReferenceStatus.ok);
      expect(result.isAllowed, isTrue);
    });

    test('κατάλογος όχι φορτωμένος -> επιτρέπεται με επαλήθευση', () {
      final result = _check(catalogLoaded: false);
      expect(result.status, TransactionReferenceStatus.catalogNotLoaded);
      expect(result.isAllowed, isTrue);
      expect(result.needsVerification, isTrue);
      expect(result.userMessage, isEmpty);
    });

    test('υποκατηγορίες όχι φορτωμένες -> επαλήθευση', () {
      final result = _check(subcategoriesLoaded: false);
      expect(result.status, TransactionReferenceStatus.catalogNotLoaded);
      expect(result.isAllowed, isTrue);
      expect(result.needsVerification, isTrue);
    });

    test('κατηγορία που λείπει -> μπλοκάρισμα', () {
      final result = _check(categoryExists: false);
      expect(result.status, TransactionReferenceStatus.categoryMissing);
      expect(result.isBlocked, isTrue);
      expect(result.userMessage, contains('δεν υπάρχει'));
    });

    test('διαγραμμένη κατηγορία -> μπλοκάρισμα', () {
      final result = _check(categoryDeleted: true);
      expect(result.status, TransactionReferenceStatus.categoryDeleted);
      expect(result.isBlocked, isTrue);
      expect(result.userMessage, contains('διαγραφεί'));
    });

    test('κρυφή κατηγορία -> μπλοκάρισμα', () {
      final result = _check(categoryHidden: true);
      expect(result.status, TransactionReferenceStatus.categoryHidden);
      expect(result.isBlocked, isTrue);
    });

    test('υποκατηγορία που λείπει -> μπλοκάρισμα', () {
      final result = _check(subcategoryExists: false);
      expect(result.status, TransactionReferenceStatus.subcategoryMissing);
      expect(result.isBlocked, isTrue);
    });

    test('διαγραμμένη υποκατηγορία -> μπλοκάρισμα', () {
      final result = _check(subcategoryDeleted: true);
      expect(result.status, TransactionReferenceStatus.subcategoryDeleted);
      expect(result.isBlocked, isTrue);
    });

    test('κρυφή υποκατηγορία -> μπλοκάρισμα', () {
      final result = _check(subcategoryHidden: true);
      expect(result.status, TransactionReferenceStatus.subcategoryHidden);
      expect(result.isBlocked, isTrue);
    });

    test('πρώτα ελέγχεται η κατηγορία', () {
      final result = _check(
        categoryDeleted: true,
        subcategoryExists: false,
      );
      expect(result.status, TransactionReferenceStatus.categoryDeleted);
    });
  });

  group('TransactionReferencePolicy ids', () {
    test('normalizeId: κενό/whitespace -> null', () {
      expect(TransactionReferencePolicy.normalizeId(null), isNull);
      expect(TransactionReferencePolicy.normalizeId(''), isNull);
      expect(TransactionReferencePolicy.normalizeId('   '), isNull);
      expect(TransactionReferencePolicy.normalizeId(' a '), 'a');
    });

    test('referencesChanged: ίδια ids -> false', () {
      expect(
        TransactionReferencePolicy.referencesChanged(
          oldCategoryId: 'c1',
          oldSubcategoryId: ' s1 ',
          newCategoryId: 'c1',
          newSubcategoryId: 's1',
        ),
        isFalse,
      );
    });

    test('referencesChanged: νέα υποκατηγορία -> true', () {
      expect(
        TransactionReferencePolicy.referencesChanged(
          oldCategoryId: 'c1',
          oldSubcategoryId: 's1',
          newCategoryId: 'c1',
          newSubcategoryId: 's2',
        ),
        isTrue,
      );
    });

    test('referencesChanged: null → κενό string -> false', () {
      expect(
        TransactionReferencePolicy.referencesChanged(
          oldCategoryId: null,
          oldSubcategoryId: '',
          newCategoryId: '  ',
          newSubcategoryId: null,
        ),
        isFalse,
      );
    });
  });

  group('TransactionReferencePolicy failures', () {
    test('αναγνωρίζει λόγους αναφοράς', () {
      expect(
        TransactionReferencePolicy.isReferenceFailureReason(
          TransactionReferencePolicy.categoryMissingReason,
        ),
        isTrue,
      );
      expect(
        TransactionReferencePolicy.isReferenceFailureReason(
          TransactionReferencePolicy.subcategoryDeletedReason,
        ),
        isTrue,
      );
      expect(
        TransactionReferencePolicy.isReferenceFailureReason(
          'insufficient_balance',
        ),
        isFalse,
      );
      expect(
        TransactionReferencePolicy.isReferenceFailureReason(null),
        isFalse,
      );
    });

    test('failureMessage ανά λόγο', () {
      expect(
        TransactionReferencePolicy.failureMessage(
          TransactionReferencePolicy.categoryMissingReason,
        ),
        contains('κατηγορία'),
      );
      expect(
        TransactionReferencePolicy.failureMessage(
          TransactionReferencePolicy.subcategoryDeletedReason,
        ),
        contains('υποκατηγορία'),
      );
      expect(
        TransactionReferencePolicy.failureMessage('other'),
        contains('δεν υπάρχει'),
      );
    });
  });
}
