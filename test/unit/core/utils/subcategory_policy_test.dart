import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';

bool _matches({
  String? subcategoryId,
  String? categoryId,
  Set<String> subcategoryIds = const <String>{},
  Set<String> withoutSubcategoryCategoryIds = const <String>{},
  Set<String> orphanSubcategoryCategoryIds = const <String>{},
}) {
  return SubcategoryPolicy.matchesSelection(
    subcategoryId: subcategoryId,
    categoryId: categoryId,
    subcategoryIds: subcategoryIds,
    withoutSubcategoryCategoryIds: withoutSubcategoryCategoryIds,
    orphanSubcategoryCategoryIds: orphanSubcategoryCategoryIds,
  );
}

bool _selectsWithout({
  required bool categorySelected,
  List<String> active = const <String>[],
  Map<String, bool> selected = const <String, bool>{},
}) {
  return SubcategoryPolicy.selectsWithoutSubcategory(
    categorySelected: categorySelected,
    activeSubcategoryIds: active,
    selectedBySubcategoryId: selected,
  );
}

bool _hasAnySelection({
  required bool categorySelected,
  List<String> active = const <String>[],
  Map<String, bool> selected = const <String, bool>{},
}) {
  return SubcategoryPolicy.hasAnySelection(
    categorySelected: categorySelected,
    activeSubcategoryIds: active,
    selectedBySubcategoryId: selected,
  );
}

void main() {
  group('SubcategoryPolicy.matchesSelection — AUD-059', () {
    test('both sets empty keeps every transaction', () {
      expect(_matches(subcategoryId: null, categoryId: 'c1'), isTrue);
      expect(_matches(subcategoryId: '', categoryId: 'c1'), isTrue);
      expect(_matches(subcategoryId: 's1', categoryId: 'c1'), isTrue);
    });

    test('real set only: matching id passes', () {
      expect(
        _matches(
          subcategoryId: 's1',
          categoryId: 'c1',
          subcategoryIds: {'s1'},
        ),
        isTrue,
      );
    });

    test('real set only: another id is rejected', () {
      expect(
        _matches(
          subcategoryId: 's2',
          categoryId: 'c1',
          subcategoryIds: {'s1'},
        ),
        isFalse,
      );
    });

    test('real set only: null subcategory is rejected', () {
      expect(
        _matches(
          subcategoryId: null,
          categoryId: 'c1',
          subcategoryIds: {'s1'},
        ),
        isFalse,
      );
    });

    test('real set only: empty subcategory is rejected', () {
      expect(
        _matches(
          subcategoryId: '',
          categoryId: 'c1',
          subcategoryIds: {'s1'},
        ),
        isFalse,
      );
    });

    test('without set only: null in selected category passes', () {
      expect(
        _matches(
          subcategoryId: null,
          categoryId: 'c1',
          withoutSubcategoryCategoryIds: {'c1'},
        ),
        isTrue,
      );
    });

    test('without set only: empty in selected category passes', () {
      expect(
        _matches(
          subcategoryId: '',
          categoryId: 'c1',
          withoutSubcategoryCategoryIds: {'c1'},
        ),
        isTrue,
      );
    });

    test('without set only: null or empty in another category is rejected', () {
      expect(
        _matches(
          subcategoryId: null,
          categoryId: 'c2',
          withoutSubcategoryCategoryIds: {'c1'},
        ),
        isFalse,
      );
      expect(
        _matches(
          subcategoryId: '',
          categoryId: 'c2',
          withoutSubcategoryCategoryIds: {'c1'},
        ),
        isFalse,
      );
    });

    test('without set only: real subcategory is rejected', () {
      expect(
        _matches(
          subcategoryId: 's1',
          categoryId: 'c1',
          withoutSubcategoryCategoryIds: {'c1'},
        ),
        isFalse,
      );
    });

    test('both sets: union of selected real and without entries', () {
      expect(
        _matches(
          subcategoryId: 's1',
          categoryId: 'c1',
          subcategoryIds: {'s1'},
          withoutSubcategoryCategoryIds: {'c2'},
        ),
        isTrue,
      );
      expect(
        _matches(
          subcategoryId: null,
          categoryId: 'c2',
          subcategoryIds: {'s1'},
          withoutSubcategoryCategoryIds: {'c2'},
        ),
        isTrue,
      );
      expect(
        _matches(
          subcategoryId: 's2',
          categoryId: 'c2',
          subcategoryIds: {'s1'},
          withoutSubcategoryCategoryIds: {'c2'},
        ),
        isFalse,
      );
      expect(
        _matches(
          subcategoryId: null,
          categoryId: 'c3',
          subcategoryIds: {'s1'},
          withoutSubcategoryCategoryIds: {'c2'},
        ),
        isFalse,
      );
    });

    test('active filter rejects without subcategory with null category', () {
      expect(
        _matches(
          subcategoryId: null,
          categoryId: null,
          withoutSubcategoryCategoryIds: {'c1'},
        ),
        isFalse,
      );
      expect(
        _matches(
          subcategoryId: '',
          categoryId: null,
          subcategoryIds: {'s1'},
        ),
        isFalse,
      );
    });
  });

  group('SubcategoryPolicy.matchesSelection — AUD-060 orphans', () {
    test('ορφανή υποκατηγορία σε πλήρως επιλεγμένη κατηγορία -> true', () {
      expect(
        _matches(
          subcategoryId: 'deleted-sub',
          categoryId: 'c1',
          subcategoryIds: {'s1'},
          orphanSubcategoryCategoryIds: {'c1'},
        ),
        isTrue,
      );
    });

    test('ορφανή υποκατηγορία σε άλλη κατηγορία -> false', () {
      expect(
        _matches(
          subcategoryId: 'deleted-sub',
          categoryId: 'c1',
          subcategoryIds: {'s1'},
          orphanSubcategoryCategoryIds: {'c2'},
        ),
        isFalse,
      );
    });

    test('μόνο orphan set κενό -> καμία αλλαγή συμπεριφοράς', () {
      expect(
        _matches(subcategoryId: 's1', categoryId: 'c1'),
        isTrue,
      );
    });
  });

  group('SubcategoryPolicy.selectsWithoutSubcategory — E114', () {
    test('unchecked category never selects without', () {
      expect(
        _selectsWithout(
          categorySelected: false,
          active: ['s1'],
          selected: {'s1': true},
        ),
        isFalse,
      );
    });

    test('checked category without active subcategories selects without', () {
      expect(_selectsWithout(categorySelected: true), isTrue);
    });

    test('checked category with all active subcategories selected', () {
      expect(
        _selectsWithout(
          categorySelected: true,
          active: ['s1', 's2'],
          selected: {'s1': true, 's2': true},
        ),
        isTrue,
      );
    });

    test('one unselected active subcategory excludes without', () {
      expect(
        _selectsWithout(
          categorySelected: true,
          active: ['s1', 's2'],
          selected: {'s1': true, 's2': false},
        ),
        isFalse,
      );
      expect(
        _selectsWithout(
          categorySelected: true,
          active: ['s1', 's2'],
          selected: {'s1': true},
        ),
        isFalse,
      );
    });

    test('stale selected ids outside the active list do not count', () {
      expect(
        _selectsWithout(
          categorySelected: true,
          active: ['s1'],
          selected: {'deleted-sub': true},
        ),
        isFalse,
      );
    });

    test('extra selected ids do not break all-active selection', () {
      expect(
        _selectsWithout(
          categorySelected: true,
          active: ['s1'],
          selected: {'s1': true, 'deleted-sub': true},
        ),
        isTrue,
      );
    });

    test('only literal true counts', () {
      expect(
        _selectsWithout(
          categorySelected: true,
          active: ['s1'],
          selected: {'s1': false},
        ),
        isFalse,
      );
    });
  });

  group('SubcategoryPolicy.hasAnySelection — E114', () {
    test('any selected subcategory counts', () {
      expect(
        _hasAnySelection(
          categorySelected: false,
          active: ['s1', 's2'],
          selected: {'s1': true},
        ),
        isTrue,
      );
    });

    test('no selection does not count', () {
      expect(_hasAnySelection(categorySelected: false), isFalse);
      expect(
        _hasAnySelection(
          categorySelected: false,
          active: ['s1'],
          selected: {'s1': false},
        ),
        isFalse,
      );
    });

    test('checked category without active subcategories counts', () {
      expect(_hasAnySelection(categorySelected: true), isTrue);
    });

    test('unchecked category without active subcategories does not count', () {
      expect(_hasAnySelection(categorySelected: false), isFalse);
    });

    test('checked category with active subs needs a selected sub', () {
      expect(
        _hasAnySelection(
          categorySelected: true,
          active: ['s1'],
          selected: <String, bool>{},
        ),
        isFalse,
      );
      expect(
        _hasAnySelection(
          categorySelected: true,
          active: ['s1'],
          selected: {'s1': true},
        ),
        isTrue,
      );
    });
  });

  group('SubcategoryPolicy default subcategory — AUD-061', () {
    test('default subcategory name is uniform', () {
      expect(
        SubcategoryPolicy.defaultSubcategoryName,
        'Χωρίς Υποκατηγορία',
      );
      expect(
        SubcategoryPolicy.defaultSubcategoryName,
        isNot('Χωρίς Κατηγορία'),
      );
    });

    test('default doc id does not collide with onboarding ids', () {
      expect(SubcategoryPolicy.defaultSubcategoryDocId, 'sub-default');
      expect(SubcategoryPolicy.defaultSubcategoryDocId, isNot('sub-1'));
    });

    test('default tile only after load and zero active subcategories', () {
      expect(
        SubcategoryPolicy.shouldOfferDefaultTile(
          loaded: false,
          activeCount: 0,
        ),
        isFalse,
      );
      expect(
        SubcategoryPolicy.shouldOfferDefaultTile(
          loaded: true,
          activeCount: 0,
        ),
        isTrue,
      );
      expect(
        SubcategoryPolicy.shouldOfferDefaultTile(
          loaded: true,
          activeCount: 1,
        ),
        isFalse,
      );
    });

    test('active default wins over deleted or hidden copies', () {
      expect(
        SubcategoryPolicy.planDefaultSubcategory(
          hasActive: true,
          hasDeleted: true,
          hasHidden: true,
          fixedIdOccupied: true,
        ),
        DefaultSubcategoryPlan.useActive,
      );
    });

    test('deleted default is restored before creating a new one', () {
      expect(
        SubcategoryPolicy.planDefaultSubcategory(
          hasActive: false,
          hasDeleted: true,
          hasHidden: true,
          fixedIdOccupied: false,
        ),
        DefaultSubcategoryPlan.restoreDeleted,
      );
    });

    test('hidden default forces a new auto-id default', () {
      expect(
        SubcategoryPolicy.planDefaultSubcategory(
          hasActive: false,
          hasDeleted: false,
          hasHidden: true,
          fixedIdOccupied: false,
        ),
        DefaultSubcategoryPlan.createAutoId,
      );
    });

    test('occupied fixed id forces a new auto-id default', () {
      expect(
        SubcategoryPolicy.planDefaultSubcategory(
          hasActive: false,
          hasDeleted: false,
          hasHidden: false,
          fixedIdOccupied: true,
        ),
        DefaultSubcategoryPlan.createAutoId,
      );
    });

    test('free fixed id is used when nothing exists', () {
      expect(
        SubcategoryPolicy.planDefaultSubcategory(
          hasActive: false,
          hasDeleted: false,
          hasHidden: false,
          fixedIdOccupied: false,
        ),
        DefaultSubcategoryPlan.createFixedId,
      );
    });
  });
}
