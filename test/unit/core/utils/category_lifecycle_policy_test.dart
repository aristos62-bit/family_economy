// ============================================================
// FILE: category_lifecycle_policy_test.dart
// Path: test/unit/core/utils/category_lifecycle_policy_test.dart
// Ρόλος: E150 — καθαροί κανόνες ονόματος, σειράς εμφάνισης και
// αποφάσεων διαγραφής κατηγοριών/υποκατηγοριών.
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/category_lifecycle_policy.dart';

void main() {
  group('CategoryNameValidation — E150', () {
    test('κενό ή μόνο κενά → empty με ελληνικό μήνυμα', () {
      for (final raw in <String?>[null, '', '   ', '\n\t']) {
        final validation = CategoryNameValidation.validate(raw);
        expect(validation.isValid, isFalse);
        expect(validation.error, CategoryNameError.empty);
        expect(validation.message, isNotEmpty);
        expect(validation.normalizedName, isEmpty);
      }
    });

    test('trim στο όνομα', () {
      final validation = CategoryNameValidation.validate('  Σούπερ Μάρκετ  ');
      expect(validation.isValid, isTrue);
      expect(validation.error, isNull);
      expect(validation.message, isNull);
      expect(validation.normalizedName, 'Σούπερ Μάρκετ');
    });

    test('ακριβώς 200 χαρακτήρες → έγκυρο', () {
      final validation = CategoryNameValidation.validate('α' * 200);
      expect(validation.isValid, isTrue);
      expect(validation.normalizedName.length, 200);
    });

    test('201 χαρακτήρες → tooLong', () {
      final validation = CategoryNameValidation.validate('α' * 201);
      expect(validation.isValid, isFalse);
      expect(validation.error, CategoryNameError.tooLong);
      expect(validation.message, contains('$categoryMaxNameLength'));
    });

    test('100 emoji = 200 UTF-16 units → έγκυρο (ίδιο με τα rules)', () {
      final emoji = '😀' * 100;
      expect(emoji.length, 200); // UTF-16 units
      final validation = CategoryNameValidation.validate(emoji);
      expect(validation.isValid, isTrue);
      expect(validation.normalizedName, emoji);
    });

    test('101 emoji = 202 UTF-16 units → tooLong (ίδιο με τα rules)', () {
      final validation = CategoryNameValidation.validate('😀' * 101);
      expect(validation.isValid, isFalse);
      expect(validation.error, CategoryNameError.tooLong);
    });

    test('200 emoji = 400 UTF-16 units → tooLong (πριν το server)', () {
      final validation = CategoryNameValidation.validate('😀' * 200);
      expect(validation.isValid, isFalse);
      expect(validation.error, CategoryNameError.tooLong);
      expect(validation.message, contains('$categoryMaxNameLength'));
    });

    test('trim πριν τον έλεγχο μήκους — 200 + κενά είναι έγκυρο', () {
      final validation = CategoryNameValidation.validate(
        '  ${'α' * 200}  ',
      );
      expect(validation.isValid, isTrue);
      expect(validation.normalizedName, 'α' * 200);
    });
  });

  group('CategoryLifecyclePolicy.nameKey — E150/E154', () {
    test('trim, σύμπτυξη κενών, lowercase και αφαίρεση τόνων', () {
      expect(
        CategoryLifecyclePolicy.nameKey('  Σούπερ   Μάρκετ  '),
        'σουπερ μαρκετ',
      );
      expect(
        CategoryLifecyclePolicy.nameKey('Σούπερ Μάρκετ'),
        CategoryLifecyclePolicy.nameKey(' σούπερ   μάρκετ '),
      );
    });

    test('ίδιο κλειδί για κενά/tabs/newlines', () {
      expect(
        CategoryLifecyclePolicy.nameKey('Χωρίς\n Υποκατηγορία'),
        CategoryLifecyclePolicy.nameKey('χωρίς υποκατηγορία'),
      );
    });

    test('ομογενοποίηση τελικού σίγμα (ΧΩΡΊΣ == χωρίς)', () {
      expect(
        CategoryLifecyclePolicy.nameKey('ΧΩΡΊΣ'),
        CategoryLifecyclePolicy.nameKey('χωρίς'),
      );
      expect(
        CategoryLifecyclePolicy.nameKey(' ΧΩΡΊΣ  ΥΠΟΚΑΤΗΓΟΡΊΑ '),
        CategoryLifecyclePolicy.nameKey('Χωρίς Υποκατηγορία'),
      );
    });

    test('E154: τόνοι/διαλυτικά/combining marks ίδιο κλειδί', () {
      expect(
        CategoryLifecyclePolicy.nameKey('Καφές'),
        CategoryLifecyclePolicy.nameKey('ΚΑΦΕΣ'),
      );
      expect(
        CategoryLifecyclePolicy.nameKey('Καφές'),
        CategoryLifecyclePolicy.nameKey('Καφε\u0301ς'),
      );
      expect(
        CategoryLifecyclePolicy.nameKey('Καφές'),
        isNot(CategoryLifecyclePolicy.nameKey('Καφέ')),
      );
      expect(
        CategoryLifecyclePolicy.nameKey('Μαΐου'),
        CategoryLifecyclePolicy.nameKey('μαιου'),
      );
    });
  });

  group('CategoryLifecyclePolicy.nextDisplayOrder — E150', () {
    test('κενή λίστα → 1', () {
      expect(CategoryLifecyclePolicy.nextDisplayOrder(const <int>[]), 1);
    });

    test('max + 1 από raw τιμές', () {
      expect(CategoryLifecyclePolicy.nextDisplayOrder([0, 3, 1]), 4);
      expect(CategoryLifecyclePolicy.nextDisplayOrder([0]), 1);
      expect(CategoryLifecyclePolicy.nextDisplayOrder([7, 2]), 8);
    });
  });

  group('CategoryWriteRejection — E150', () {
    test('κάθε rejection έχει μη κενό ελληνικό μήνυμα', () {
      for (final rejection in CategoryWriteRejection.values) {
        expect(rejection.message.trim(), isNotEmpty, reason: '$rejection');
      }
    });

    test('τα policy μηνύματα διαγραφής είναι σαφή', () {
      expect(
        CategoryWriteRejection.blockedTransactions.message,
        contains('συναλλαγές'),
      );
      expect(
        CategoryWriteRejection.blockedBudgets.message,
        contains('προϋπολογισμούς'),
      );
      expect(
        CategoryWriteRejection.checkUnknown.message,
        contains('έλεγχος διαγραφής'),
      );
    });
  });

  group('CategoryDeleteDecision — E150', () {
    test('allowed → canDelete true και κανένα rejection', () {
      expect(CategoryDeleteDecision.allowed.canDelete, isTrue);
      expect(CategoryDeleteDecision.allowed.rejection, isNull);
      expect(CategoryDeleteDecision.allowed.message, isNull);
    });

    test('blockedTransactions → typed rejection', () {
      expect(CategoryDeleteDecision.blockedTransactions.canDelete, isFalse);
      expect(
        CategoryDeleteDecision.blockedTransactions.rejection,
        CategoryWriteRejection.blockedTransactions,
      );
      expect(
        CategoryDeleteDecision.blockedTransactions.message,
        CategoryWriteRejection.blockedTransactions.message,
      );
    });

    test('blockedBudgets → typed rejection', () {
      expect(CategoryDeleteDecision.blockedBudgets.canDelete, isFalse);
      expect(
        CategoryDeleteDecision.blockedBudgets.rejection,
        CategoryWriteRejection.blockedBudgets,
      );
    });

    test('unknown → typed rejection checkUnknown', () {
      expect(CategoryDeleteDecision.unknown.canDelete, isFalse);
      expect(
        CategoryDeleteDecision.unknown.rejection,
        CategoryWriteRejection.checkUnknown,
      );
    });
  });
}
