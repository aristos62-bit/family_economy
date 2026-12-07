import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';

bool _matches({
  String? subcategoryId,
  String? categoryId,
  Set<String> subcategoryIds = const <String>{},
  Set<String> withoutSubcategoryCategoryIds = const <String>{},
}) {
  return SubcategoryPolicy.matchesSelection(
    subcategoryId: subcategoryId,
    categoryId: categoryId,
    subcategoryIds: subcategoryIds,
    withoutSubcategoryCategoryIds: withoutSubcategoryCategoryIds,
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
}
