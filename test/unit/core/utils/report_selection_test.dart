// ============================================================
// FILE: report_selection_test.dart
// Path: test/unit/core/utils/report_selection_test.dart
// Ρόλος: E148 — έλεγχος καθαρής επιλογής αναφοράς: sync/defaults, νέες
// υποκατηγορίες, E114/AUD-060, collapse πλήρους επιλογής, validation,
// deterministic signature/snapshot και σημειώσεις εξαιρέσεων.
// Καθαρό Dart — χωρίς Firebase.
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/report_selection.dart';

Map<String, List<String>> _subs() => {
      'c1': ['s1', 's2'],
      'c2': ['s3'],
    };

void main() {
  group('syncAccounts', () {
    test('νέοι λογαριασμοί defaultSelected=true και διαγραφή εκτός λίστας', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1', 'a2']);
      expect(sel.selectedAccounts, {'a1': true, 'a2': true});

      sel.setAccountSelection('a1', false);
      sel.syncAccounts(['a1', 'a2', 'a3']);
      expect(sel.selectedAccounts, {'a1': false, 'a2': true, 'a3': true});

      sel.syncAccounts(['a1', 'a3']);
      expect(sel.selectedAccounts, {'a1': false, 'a3': true});
    });

    test('defaultSelected=false για νέους όταν ζητηθεί ρητά', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1'], defaultSelected: false);
      expect(sel.selectedAccounts, {'a1': false});
    });
  });

  group('syncCategories / syncSubcategories', () {
    test('νέες κατηγορίες defaultSelected=true και καθαρισμός sub maps', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1']);
      sel.syncCategories(['c1', 'c2']);
      sel.syncSubcategories('c1', ['s1', 's2']);
      sel.setCategorySelection('c2', false, ['s3']);
      sel.setSubcategorySelection('c1', 's2', false);

      sel.syncCategories(['c3']);
      expect(sel.selectedCategories, {'c3': true});
      expect(sel.selectedSubcategories.containsKey('c1'), isFalse);
      expect(sel.selectedSubcategories.containsKey('c2'), isFalse);
    });

    test('followCategory: νέα υποκατηγορία ακολουθεί την κατηγορία', () {
      final sel = ReportSelection();
      sel.syncCategories(['c1']);
      sel.syncSubcategories('c1', ['s1', 's2']);
      sel.setSubcategorySelection('c1', 's2', false); // c1 παραμένει selected

      sel.syncSubcategories('c1', ['s1', 's2', 's3']);
      expect(sel.selectedSubcategories['c1'], {
        's1': true,
        's2': false,
        's3': true,
      });

      // Ξετσεκαρισμένη κατηγορία → νέα υποκατηγορία ξετσεκαρισμένη.
      sel.setCategorySelection('c1', false, ['s1', 's2', 's3']);
      sel.syncSubcategories('c1', ['s1', 's2', 's3', 's4']);
      expect(sel.selectedSubcategories['c1']!['s4'], isFalse);
    });

    test('followCategory: αφαίρεση ανενεργών υποκατηγοριών', () {
      final sel = ReportSelection();
      sel.syncCategories(['c1']);
      sel.syncSubcategories('c1', ['s1', 's2']);
      sel.setSubcategorySelection('c1', 's1', false);

      sel.syncSubcategories('c1', ['s2']);
      expect(sel.selectedSubcategories['c1'], {'s2': true});
    });

    test('wasFullySelected (AUD-060): νέα sub μόνο αν ήταν πλήρης επιλογή', () {
      final sel = ReportSelection();
      sel.syncCategories(['c1']);
      sel.syncSubcategories(
        'c1',
        ['s1', 's2'],
        newDefault: NewSubcategoryDefault.wasFullySelected,
      );
      expect(sel.selectedSubcategories['c1'], {'s1': true, 's2': true});

      // Πλήρης επιλογή → νέα υποκατηγορία επιλεγμένη.
      sel.syncSubcategories(
        'c1',
        ['s1', 's2', 's3'],
        newDefault: NewSubcategoryDefault.wasFullySelected,
      );
      expect(sel.selectedSubcategories['c1']!['s3'], isTrue);

      // Μερική επιλογή → νέα υποκατηγορία ξετσεκαρισμένη.
      sel.setSubcategorySelection('c1', 's2', false);
      sel.syncSubcategories(
        'c1',
        ['s1', 's2', 's3', 's4'],
        newDefault: NewSubcategoryDefault.wasFullySelected,
      );
      expect(sel.selectedSubcategories['c1'], {
        's1': true,
        's2': false,
        's3': true,
        's4': false,
      });
    });
  });

  group('toggles', () {
    test('setCategorySelection κάνει cascade σε όλες τις ενεργές subs', () {
      final sel = ReportSelection();
      sel.syncCategories(['c1']);
      sel.syncSubcategories('c1', ['s1', 's2']);
      sel.setCategorySelection('c1', false, ['s1', 's2']);
      expect(sel.selectedCategories['c1'], isFalse);
      expect(sel.selectedSubcategories['c1'], {'s1': false, 's2': false});

      sel.setCategorySelection('c1', true, ['s1', 's2']);
      expect(sel.selectedCategories['c1'], isTrue);
      expect(sel.selectedSubcategories['c1'], {'s1': true, 's2': true});
    });

    test('setSubcategorySelection: true ενεργοποιεί, τελευταίο false κλείνει', () {
      final sel = ReportSelection();
      sel.syncCategories(['c1']);
      sel.syncSubcategories('c1', ['s1', 's2']);
      sel.setCategorySelection('c1', false, ['s1', 's2']);

      sel.setSubcategorySelection('c1', 's1', true);
      expect(sel.selectedCategories['c1'], isTrue);
      expect(sel.selectedSubcategories['c1'], {'s1': true, 's2': false});

      sel.setSubcategorySelection('c1', 's1', false);
      expect(sel.selectedCategories['c1'], isFalse);
    });

    test('setSubcategorySelection false με άλλη επιλεγμένη κρατά κατηγορία', () {
      final sel = ReportSelection();
      sel.syncCategories(['c1']);
      sel.syncSubcategories('c1', ['s1', 's2']);
      sel.setSubcategorySelection('c1', 's2', false);
      expect(sel.selectedCategories['c1'], isTrue);
    });
  });

  group('validation', () {
    test('hasAnyAccountSelection απαιτεί ≥1 επιλεγμένο ορατό λογαριασμό', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1', 'a2']);
      expect(sel.hasAnyAccountSelection(visibleAccountIds: ['a1', 'a2']), isTrue);

      sel.setAccountSelection('a1', false);
      expect(sel.hasAnyAccountSelection(visibleAccountIds: ['a1', 'a2']), isTrue);
      sel.setAccountSelection('a2', false);
      expect(sel.hasAnyAccountSelection(visibleAccountIds: ['a1', 'a2']), isFalse);
      expect(sel.hasAnyAccountSelection(visibleAccountIds: ['a1']), isFalse);
    });

    test('hasAnyCategorySelection: κατηγορία/υποκατηγορία ή κατηγορία χωρίς subs', () {
      final sel = ReportSelection();
      sel.syncCategories(['c1', 'c2']);
      sel.syncSubcategories('c1', ['s1']);
      sel.syncSubcategories('c2', const []);
      const activeSubs = {
        'c1': ['s1'],
        'c2': <String>[],
      };

      expect(sel.hasAnyCategorySelection(
        visibleCategoryIds: ['c1', 'c2'],
        activeSubcategoryIdsByCategory: activeSubs,
      ), isTrue);

      sel.setSubcategorySelection('c1', 's1', false); // κλείνει και το c1
      expect(sel.hasAnyCategorySelection(
        visibleCategoryIds: ['c1'],
        activeSubcategoryIdsByCategory: activeSubs,
      ), isFalse);
      expect(sel.hasAnyCategorySelection(
        visibleCategoryIds: ['c1', 'c2'],
        activeSubcategoryIdsByCategory: activeSubs,
      ), isTrue); // c2 χωρίς subs με categorySelected=true
    });
  });

  group('filterSets', () {
    test('collapse πλήρους επιλογής: όλα τα σύνολα κενά', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1', 'a2']);
      sel.syncCategories(['c1', 'c2']);
      sel.syncSubcategories('c1', ['s1', 's2']);
      sel.syncSubcategories('c2', ['s3']);

      final sets = sel.filterSets(
        visibleAccountIds: ['a1', 'a2'],
        visibleCategoryIds: ['c1', 'c2'],
        activeSubcategoryIdsByCategory: _subs(),
      );
      expect(sets.accountIds, isEmpty);
      expect(sets.categoryIds, isEmpty);
      expect(sets.subcategoryIds, isEmpty);
      expect(sets.withoutSubcategoryCategoryIds, isEmpty);
      expect(sets.orphanSubcategoryCategoryIds, isEmpty);
    });

    test('collapseFullSelection=false κρατά ρητά όλα τα σύνολα', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1', 'a2']);
      sel.syncCategories(['c1', 'c2']);
      sel.syncSubcategories('c1', ['s1', 's2']);
      sel.syncSubcategories('c2', ['s3']);

      final sets = sel.filterSets(
        visibleAccountIds: ['a1', 'a2'],
        visibleCategoryIds: ['c1', 'c2'],
        activeSubcategoryIdsByCategory: _subs(),
        collapseFullSelection: false,
      );
      expect(sets.accountIds, {'a1', 'a2'});
      expect(sets.categoryIds, {'c1', 'c2'});
      expect(sets.subcategoryIds, {'s1', 's2', 's3'});
      expect(sets.withoutSubcategoryCategoryIds, {'c1', 'c2'});
      expect(sets.orphanSubcategoryCategoryIds, {'c1', 'c2'});
    });

    test('μερική επιλογή: E114/AUD-060 without/orphan μόνο πλήρεις', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1', 'a2']);
      sel.syncCategories(['c1', 'c2']);
      sel.syncSubcategories('c1', ['s1', 's2']);
      sel.syncSubcategories('c2', ['s3']);
      sel.setAccountSelection('a2', false);
      sel.setSubcategorySelection('c1', 's2', false);

      final sets = sel.filterSets(
        visibleAccountIds: ['a1', 'a2'],
        visibleCategoryIds: ['c1', 'c2'],
        activeSubcategoryIdsByCategory: _subs(),
      );
      expect(sets.accountIds, {'a1'});
      expect(sets.categoryIds, {'c1', 'c2'});
      expect(sets.subcategoryIds, {'s1', 's3'});
      expect(sets.withoutSubcategoryCategoryIds, {'c2'});
      expect(sets.orphanSubcategoryCategoryIds, {'c2'});
    });

    test('όλοι οι λογαριασμοί επιλεγμένοι → μόνο accountIds κενό', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1', 'a2']);
      sel.syncCategories(['c1']);
      sel.syncSubcategories('c1', ['s1', 's2']);
      sel.setCategorySelection('c1', false, ['s1', 's2']);
      sel.setSubcategorySelection('c1', 's1', true);

      final sets = sel.filterSets(
        visibleAccountIds: ['a1', 'a2'],
        visibleCategoryIds: ['c1'],
        activeSubcategoryIdsByCategory: {'c1': ['s1', 's2']},
      );
      expect(sets.accountIds, isEmpty);
      expect(sets.categoryIds, {'c1'});
      expect(sets.subcategoryIds, {'s1'});
      expect(sets.withoutSubcategoryCategoryIds, isEmpty);
      expect(sets.orphanSubcategoryCategoryIds, isEmpty);
    });

    test('κατηγορία χωρίς subs μετρά ως πλήρης (E114)', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1']);
      sel.syncCategories(['c1']);
      sel.syncSubcategories('c1', const []);
      sel.syncCategories(['c1']);

      final sets = sel.filterSets(
        visibleAccountIds: ['a1'],
        visibleCategoryIds: ['c1'],
        activeSubcategoryIdsByCategory: {'c1': const []},
        collapseFullSelection: false,
      );
      expect(sets.categoryIds, {'c1'});
      expect(sets.subcategoryIds, isEmpty);
      expect(sets.withoutSubcategoryCategoryIds, {'c1'});
      expect(sets.orphanSubcategoryCategoryIds, {'c1'});
    });
  });

  group('signature / snapshot', () {
    test('ίδια κατάσταση με διαφορετική σειρά → ίδιο signature', () {
      final a = ReportSelection(
        selectedAccounts: {'a1': true, 'a2': false},
        selectedCategories: {'c1': true, 'c2': false},
        selectedSubcategories: {
          'c1': {'s2': false, 's1': true},
        },
      );
      final b = ReportSelection(
        selectedAccounts: {'a2': false, 'a1': true},
        selectedCategories: {'c2': false, 'c1': true},
        selectedSubcategories: {
          'c1': {'s1': true, 's2': false},
        },
      );
      expect(a.signature(), b.signature());

      b.setSubcategorySelection('c1', 's2', true);
      expect(a.signature(), isNot(b.signature()));
    });

    test('copy είναι deep snapshot και ανεξάρτητο από αλλαγές', () {
      final live = ReportSelection();
      live.syncAccounts(['a1']);
      live.syncCategories(['c1']);
      live.syncSubcategories('c1', ['s1']);

      final snapshot = live.copy();
      live.setAccountSelection('a1', false);
      live.setSubcategorySelection('c1', 's1', false);
      live.setCategorySelection('c1', false, ['s1']);

      expect(snapshot.selectedAccounts, {'a1': true});
      expect(snapshot.selectedCategories, {'c1': true});
      expect(snapshot.selectedSubcategories['c1'], {'s1': true});
      expect(snapshot.signature(), isNot(live.signature()));
    });
  });

  group('exclusionLabels', () {
    test('σταθερή σειρά providers και παράλειψη subs ξετσεκαρισμένης κατηγορίας', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1', 'a2']);
      sel.syncCategories(['c1', 'c2']);
      sel.syncSubcategories('c1', ['s1']);
      sel.syncSubcategories('c2', ['s2', 's3']);
      sel.setAccountSelection('a2', false);
      sel.setCategorySelection('c1', false, ['s1']);
      sel.setSubcategorySelection('c2', 's2', false);

      final labels = sel.exclusionLabels(
        accounts: [
          (id: 'a1', name: 'Μετρητά'),
          (id: 'a2', name: 'Κάρτα'),
        ],
        categories: [
          (id: 'c1', name: 'Σπίτι'),
          (id: 'c2', name: 'Διασκέδαση'),
        ],
        subcategoriesByCategory: {
          'c1': [(id: 's1', name: 'Ενοίκιο')],
          'c2': [
            (id: 's2', name: 'Καφέ'),
            (id: 's3', name: 'Σινεμά'),
          ],
        },
      );

      expect(labels, [
        'Λογαριασμός: Κάρτα',
        'Κατηγορία: Σπίτι',
        'Διασκέδαση › Καφέ',
      ]);
    });

    test('πλήρης επιλογή → καμία σημείωση', () {
      final sel = ReportSelection();
      sel.syncAccounts(['a1']);
      sel.syncCategories(['c1']);
      sel.syncSubcategories('c1', ['s1']);

      expect(
        sel.exclusionLabels(
          accounts: [(id: 'a1', name: 'Μετρητά')],
          categories: [(id: 'c1', name: 'Σπίτι')],
          subcategoriesByCategory: {
            'c1': [(id: 's1', name: 'Ενοίκιο')],
          },
        ),
        isEmpty,
      );
    });
  });
}
