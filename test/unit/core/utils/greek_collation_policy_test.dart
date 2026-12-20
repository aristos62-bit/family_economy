// ============================================================
// FILE: greek_collation_policy_test.dart
// Path: test/unit/core/utils/greek_collation_policy_test.dart
// Ρόλος: Tests για την ενιαία ελληνική collation (E125).
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/greek_collation_policy.dart';

void main() {
  group('sortKey', () {
    test('trim + whitespace collapse (incl. NBSP) + lowercase', () {
      expect(
        GreekCollationPolicy.sortKey('  ΆΛΦΑ\u00a0\u00a0ΒΗΤΑ\tΓ  '),
        'αλφα βητα γ',
      );
    });

    test('strips tonos and dialytika', () {
      expect(GreekCollationPolicy.sortKey('άέήίόύώ'), 'αεηιουω');
      expect(GreekCollationPolicy.sortKey('ϊϋΐΰ'), 'ιυιυ');
    });

    test('final sigma equals sigma', () {
      expect(GreekCollationPolicy.sortKey('καφές'), 'καφεσ');
      expect(GreekCollationPolicy.sortKey('ΚΑΦΕΣ'), 'καφεσ');
      expect(GreekCollationPolicy.sortKey('ς'), 'σ');
    });

    test('removes combining marks (decomposed accents)', () {
      expect(GreekCollationPolicy.sortKey('α\u0301'), 'α');
      expect(GreekCollationPolicy.sortKey('Α\u0301'), 'α');
    });

    test('known limitation: polytonic is not decomposed', () {
      expect(GreekCollationPolicy.sortKey('ἀ'), 'ἀ');
    });

    test('E154: duplicate-name παραδείγματα ίδιο κλειδί', () {
      final key = GreekCollationPolicy.sortKey('Καφές');
      expect(key, GreekCollationPolicy.sortKey('ΚΑΦΕΣ'));
      expect(key, GreekCollationPolicy.sortKey(' καφές '));
      expect(key, GreekCollationPolicy.sortKey('Καφε\u0301ς'));
      expect(key, isNot(GreekCollationPolicy.sortKey('Καφέ')));
    });
  });

  group('compare', () {
    test('orders Greek alphabetically (accent-insensitive)', () {
      // Το raw compareTo βάζει το «ήλιος» (U+03AE) πριν το «ζέστη» (U+03B6).
      expect('ήλιος'.compareTo('ζέστη'), lessThan(0));
      expect(GreekCollationPolicy.compare('ήλιος', 'ζέστη'), greaterThan(0));
      expect(GreekCollationPolicy.compare('όρος', 'παράδεισος'), lessThan(0));
    });

    test('sorts full list in Greek order', () {
      final names = ['ώρα', 'νερό', 'έλατο', 'Ζέστη', 'όρος'];
      names.sort(GreekCollationPolicy.compare);
      expect(names, ['έλατο', 'Ζέστη', 'νερό', 'όρος', 'ώρα']);
    });

    test('raw tie-break for equal normalized keys', () {
      const a = 'Άλφα';
      const b = 'άλφα';
      expect(
        GreekCollationPolicy.sortKey(a),
        GreekCollationPolicy.sortKey(b),
      );
      expect(
        GreekCollationPolicy.compare(a, b),
        a.compareTo(b),
      );
      expect(
        GreekCollationPolicy.compare(b, a),
        b.compareTo(a),
      );
    });
  });
}
