// ============================================================
// FILE: categories_provider_test.dart
// Path: test/unit/providers/categories_provider_test.dart
// Ρόλος: Provider-level tests του CategoriesProvider (E150) με
// FakeFirebaseFirestore:
// - typed rejection vs πραγματική έκβαση εγγραφής,
// - validation ονόματος / διπλότυπα / επιτρεπτά πεδία / display order,
// - advisory έλεγχος διαγραφής με διπλό match (category_id + subcategory_id),
// - strict budget gate (deleted == false && is_active == true),
// - offline/timeout → unknown, re-check μέσα στη διαγραφή χωρίς write.
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/category_lifecycle_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/providers/categories_provider.dart';

void main() {
  const userId = 'u1';

  late FakeFirebaseFirestore db;
  final providers = <CategoriesProvider>[];

  setUp(() {
    db = FakeFirebaseFirestore();
  });

  tearDown(() {
    for (final provider in providers) {
      provider.dispose();
    }
    providers.clear();
  });

  CategoriesProvider createProvider({
    CategoryReadQuery? readQuery,
    Duration readTimeout = const Duration(seconds: 5),
  }) {
    final provider = CategoriesProvider(
      userId: userId,
      db: db,
      readQuery: readQuery,
      readTimeout: readTimeout,
    );
    providers.add(provider);
    return provider;
  }

  CollectionReference<Map<String, dynamic>> categoriesRef() => db
      .collection('users')
      .doc(userId)
      .collection('categories');

  CollectionReference<Map<String, dynamic>> subcategoriesRef(String catId) =>
      categoriesRef().doc(catId).collection('subcategories');

  CollectionReference<Map<String, dynamic>> transactionsRef() =>
      db.collection('users').doc(userId).collection('transactions');

  CollectionReference<Map<String, dynamic>> budgetsRef() =>
      db.collection('users').doc(userId).collection('budgets');

  Map<String, dynamic> categoryData({
    required String id,
    required String name,
    String type = 'expense',
    int displayOrder = 0,
    bool deleted = false,
    bool hidden = false,
    int? iconIndex,
  }) {
    return <String, dynamic>{
      'uuid': id,
      'user_id': userId,
      'name': name,
      'type': type,
      'icon_index': iconIndex,
      'color': null,
      'is_system': false,
      'hidden': hidden,
      'display_order': displayOrder,
      'created_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'updated_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'deleted': deleted,
    };
  }

  Map<String, dynamic> subcategoryData({
    required String id,
    required String categoryId,
    required String name,
    int displayOrder = 0,
    bool deleted = false,
    bool hidden = false,
    int? iconIndex,
  }) {
    return <String, dynamic>{
      'uuid': id,
      'user_id': userId,
      'category_id': categoryId,
      'name': name,
      'icon_index': iconIndex,
      'color': null,
      'is_system': false,
      'hidden': hidden,
      'display_order': displayOrder,
      'created_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'updated_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'deleted': deleted,
    };
  }

  Future<void> seedCategory({
    required String id,
    required String name,
    String type = 'expense',
    int displayOrder = 0,
    bool deleted = false,
    bool hidden = false,
  }) {
    return categoriesRef().doc(id).set(
      categoryData(
        id: id,
        name: name,
        type: type,
        displayOrder: displayOrder,
        deleted: deleted,
        hidden: hidden,
      ),
    );
  }

  Future<void> seedSubcategory({
    required String categoryId,
    required String id,
    required String name,
    int displayOrder = 0,
    bool deleted = false,
    bool hidden = false,
  }) {
    return subcategoriesRef(categoryId).doc(id).set(
      subcategoryData(
        id: id,
        categoryId: categoryId,
        name: name,
        displayOrder: displayOrder,
        deleted: deleted,
        hidden: hidden,
      ),
    );
  }

  Future<void> seedTransaction({
    required String id,
    required String categoryId,
    String? subcategoryId,
    bool deleted = false,
  }) {
    return transactionsRef().doc(id).set(<String, dynamic>{
      'category_id': categoryId,
      'subcategory_id': subcategoryId,
      'deleted': deleted,
    });
  }

  Future<void> seedBudget({
    required String id,
    required String categoryId,
    String? subcategoryId,
    bool deleted = false,
    bool? isActive = true,
  }) {
    final data = <String, dynamic>{
      'category_id': categoryId,
      'deleted': deleted,
    };
    if (subcategoryId != null) data['subcategory_id'] = subcategoryId;
    if (isActive != null) data['is_active'] = isActive;
    return budgetsRef().doc(id).set(data);
  }

  Future<void> waitForCondition(
    bool Function() condition, {
    String reason = 'condition timed out',
  }) async {
    for (var i = 0; i < 100 && !condition(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    expect(condition(), isTrue, reason: reason);
  }

  Future<CategoriesProvider> loadedProvider({
    Iterable<String> waitSubcategoriesFor = const <String>[],
    CategoryReadQuery? readQuery,
    Duration readTimeout = const Duration(seconds: 5),
  }) async {
    final provider = createProvider(
      readQuery: readQuery,
      readTimeout: readTimeout,
    );
    await provider.firstLoad.timeout(const Duration(seconds: 3));
    expect(provider.isLoading, isFalse);
    for (final categoryId in waitSubcategoriesFor) {
      await waitForCondition(
        () => provider.hasSubcategoriesLoadedFor(categoryId),
        reason: 'subcategories για $categoryId δεν φόρτωσαν',
      );
    }
    return provider;
  }

  group('createCategory — E150', () {
    test('δημιουργεί έγγραφο με trimmed όνομα, max+1 display_order και typed outcome', () async {
      await seedCategory(id: 'c1', name: 'Πρώτη', displayOrder: 0);
      await seedCategory(id: 'c2', name: 'Δεύτερη', displayOrder: 5);
      final provider = await loadedProvider();

      final result = await provider.createCategory(
        type: 'expense',
        name: '  Διασκέδαση  ',
        iconIndex: 3,
      );

      expect(result.rejection, isNull);
      expect(result.hasWrite, isTrue);
      expect(result.outcome, WriteOutcome.confirmed);
      expect(result.outcomeResult?.outcome, WriteOutcome.confirmed);

      final snapshot = await categoriesRef().get();
      final created = snapshot.docs
          .map((doc) => doc.data())
          .firstWhere((data) => data['name'] == 'Διασκέδαση');
      final createdId =
          snapshot.docs.firstWhere((doc) => doc.data()['name'] == 'Διασκέδαση').id;

      expect(created['uuid'], createdId);
      expect(created['user_id'], userId);
      expect(created['type'], 'expense');
      expect(created['icon_index'], 3);
      expect(created['color'], isNull);
      expect(created['is_system'], isFalse);
      expect(created['hidden'], isFalse);
      expect(created['display_order'], 6);
      expect(created['deleted'], isFalse);
      expect(created['created_at'], isA<Timestamp>());
      expect(created['updated_at'], isA<Timestamp>());
    });

    test('κενό όνομα → rejected emptyName χωρίς write', () async {
      final provider = await loadedProvider();

      for (final raw in <String>['', '   ', '\n\t']) {
        final result = await provider.createCategory(
          type: 'expense',
          name: raw,
        );
        expect(result.rejection, CategoryWriteRejection.emptyName);
        expect(result.rejection!.message, isNotEmpty);
        expect(result.hasWrite, isFalse);
        expect(result.outcome, isNull);
        expect(result.outcomeResult, isNull);
      }

      final snapshot = await categoriesRef().get();
      expect(snapshot.docs, isEmpty);
    });

    test('101 χαρακτήρες/emoji πάνω από UTF-16 units → rejected χωρίς write', () async {
      final provider = await loadedProvider();

      final tooLong = await provider.createCategory(
        type: 'expense',
        name: 'α' * 201,
      );
      expect(tooLong.rejection, CategoryWriteRejection.nameTooLong);

      final emoji101 = await provider.createCategory(
        type: 'expense',
        name: '😀' * 101,
      );
      expect(emoji101.rejection, CategoryWriteRejection.nameTooLong);
      expect(emoji101.hasWrite, isFalse);

      // 100 emoji = 200 UTF-16 units (όριο rules) → δεκτό.
      final emoji100 = await provider.createCategory(
        type: 'expense',
        name: '😀' * 100,
      );
      expect(emoji100.rejection, isNull);
      expect(emoji100.outcome, WriteOutcome.confirmed);

      final snapshot = await categoriesRef().get();
      expect(snapshot.docs, hasLength(1));
      expect((snapshot.docs.single.data()['name'] as String).length, 200);
    });

    test('διπλότυπο με κενά/case → rejected duplicateCategoryName χωρίς write', () async {
      await seedCategory(
        id: 'c1',
        name: 'Σούπερ   Μάρκετ',
        type: 'expense',
      );
      final provider = await loadedProvider();

      final duplicate = await provider.createCategory(
        type: 'expense',
        name: '  σούπερ μάρκετ  ',
      );
      expect(duplicate.rejection, CategoryWriteRejection.duplicateCategoryName);
      expect(duplicate.hasWrite, isFalse);

      final otherType = await provider.createCategory(
        type: 'income',
        name: 'Σούπερ Μάρκετ',
      );
      expect(otherType.rejection, isNull);
      expect(otherType.outcome, WriteOutcome.confirmed);

      final snapshot = await categoriesRef().get();
      expect(snapshot.docs, hasLength(2));
    });

    test('E154: διπλότυπο με τόνο/τελικό σίγμα → rejected duplicateCategoryName', () async {
      await seedCategory(id: 'c1', name: 'Καφές', type: 'expense');
      final provider = await loadedProvider();

      final duplicate = await provider.createCategory(
        type: 'expense',
        name: 'ΚΑΦΕΣ',
      );
      expect(duplicate.rejection, CategoryWriteRejection.duplicateCategoryName);
      expect(duplicate.hasWrite, isFalse);

      final otherType = await provider.createCategory(
        type: 'income',
        name: 'ΚΑΦΕΣ',
      );
      expect(otherType.rejection, isNull);
    });
  });

  group('createSubcategory — E150', () {
    test('display_order = max+1 από raw docs (μαζί με deleted) και σωστά πεδία', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedSubcategory(
        categoryId: 'c1',
        id: 's1',
        name: 'Υπο-1',
        displayOrder: 2,
      );
      await seedSubcategory(
        categoryId: 'c1',
        id: 's-old',
        name: 'Παλιά',
        displayOrder: 7,
        deleted: true,
      );
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      final result = await provider.createSubcategory(
        categoryUuid: 'c1',
        name: '  Νέα Υποκατηγορία  ',
        iconIndex: 1,
      );

      expect(result.rejection, isNull);
      expect(result.outcome, WriteOutcome.confirmed);

      final snapshot = await subcategoriesRef('c1').get();
      final createdDoc = snapshot.docs.firstWhere(
        (doc) => doc.data()['name'] == 'Νέα Υποκατηγορία',
      );
      final created = createdDoc.data();
      expect(created['uuid'], createdDoc.id);
      expect(created['user_id'], userId);
      expect(created['category_id'], 'c1');
      expect(created['icon_index'], 1);
      expect(created['color'], isNull);
      expect(created['is_system'], isFalse);
      expect(created['hidden'], isFalse);
      expect(created['display_order'], 8);
      expect(created['deleted'], isFalse);
    });

    test('διπλότυπο μόνο μέσα στην ίδια κατηγορία', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedCategory(id: 'c2', name: 'Αυτοκίνητο');
      await seedSubcategory(
        categoryId: 'c1',
        id: 's1',
        name: 'Καύσιμα',
      );
      final provider = await loadedProvider(
        waitSubcategoriesFor: ['c1', 'c2'],
      );

      final duplicate = await provider.createSubcategory(
        categoryUuid: 'c1',
        name: ' καύσιμα ',
      );
      expect(
        duplicate.rejection,
        CategoryWriteRejection.duplicateSubcategoryName,
      );
      expect(duplicate.hasWrite, isFalse);

      final inOtherCategory = await provider.createSubcategory(
        categoryUuid: 'c2',
        name: 'Καύσιμα',
      );
      expect(inOtherCategory.rejection, isNull);
      expect(inOtherCategory.outcome, WriteOutcome.confirmed);

      expect((await subcategoriesRef('c1').get()).docs, hasLength(1));
      expect((await subcategoriesRef('c2').get()).docs, hasLength(1));
    });

    test('E154: διπλότυπο υποκατηγορίας με τόνο → rejected', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedSubcategory(categoryId: 'c1', id: 's1', name: 'Καφές');
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      final duplicate = await provider.createSubcategory(
        categoryUuid: 'c1',
        name: 'ΚΑΦΕΣ',
      );
      expect(
        duplicate.rejection,
        CategoryWriteRejection.duplicateSubcategoryName,
      );
      expect(duplicate.hasWrite, isFalse);
    });

    test('κενό/υπερβολικά μεγάλο όνομα → typed rejection', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      expect(
        (await provider.createSubcategory(categoryUuid: 'c1', name: ' '))
            .rejection,
        CategoryWriteRejection.emptyName,
      );
      expect(
        (await provider.createSubcategory(
          categoryUuid: 'c1',
          name: 'α' * 201,
        )).rejection,
        CategoryWriteRejection.nameTooLong,
      );
      expect((await subcategoriesRef('c1').get()).docs, isEmpty);
    });

    test('κενό categoryUuid → checkUnknown χωρίς write', () async {
      final provider = await loadedProvider();

      final result = await provider.createSubcategory(
        categoryUuid: '  ',
        name: 'Χ',
      );
      expect(result.rejection, CategoryWriteRejection.checkUnknown);
      expect(result.hasWrite, isFalse);
    });
  });

  group('updateCategory / updateSubcategory — E150', () {
    test('updateCategory αλλάζει μόνο name, icon_index, updated_at', () async {
      await categoriesRef().doc('c1').set(<String, dynamic>{
        ...categoryData(id: 'c1', name: 'Αρχικό', displayOrder: 4),
        'extra_field': 'keep',
        'last_modified_device_id': 'device-1',
      });
      await seedCategory(id: 'c2', name: 'Άλλη');
      final provider = await loadedProvider();

      final result = await provider.updateCategory(
        categoryUuid: 'c1',
        name: '  Νέο Όνομα  ',
        iconIndex: 4,
      );
      expect(result.rejection, isNull);
      expect(result.outcome, WriteOutcome.confirmed);

      final doc = (await categoriesRef().doc('c1').get()).data()!;
      expect(doc['name'], 'Νέο Όνομα');
      expect(doc['icon_index'], 4);
      expect(doc['display_order'], 4);
      expect(doc['type'], 'expense');
      expect(doc['deleted'], isFalse);
      expect(doc['extra_field'], 'keep');
      expect(doc['last_modified_device_id'], 'device-1');
      expect(doc['updated_at'], isA<Timestamp>());

      final duplicate = await provider.updateCategory(
        categoryUuid: 'c1',
        name: ' άλλη ',
      );
      expect(
        duplicate.rejection,
        CategoryWriteRejection.duplicateCategoryName,
      );
      expect(duplicate.hasWrite, isFalse);
      expect(
        (await categoriesRef().doc('c1').get()).data()!['name'],
        'Νέο Όνομα',
      );

      // Ίδιο όνομα με τον εαυτό του → επιτρέπεται.
      final self = await provider.updateCategory(
        categoryUuid: 'c1',
        name: 'Νέο Όνομα',
        iconIndex: 5,
      );
      expect(self.rejection, isNull);
      expect(self.outcome, WriteOutcome.confirmed);

      final invalid = await provider.updateCategory(
        categoryUuid: 'c1',
        name: '   ',
      );
      expect(invalid.rejection, CategoryWriteRejection.emptyName);
    });

    test('updateSubcategory αλλάζει μόνο name, icon_index, updated_at', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await subcategoriesRef('c1').doc('s1').set(<String, dynamic>{
        ...subcategoryData(
          id: 's1',
          categoryId: 'c1',
          name: 'Αρχικό',
          displayOrder: 3,
        ),
        'extra_field': 'keep',
      });
      await seedSubcategory(
        categoryId: 'c1',
        id: 's2',
        name: 'Δεύτερο',
      );
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      final result = await provider.updateSubcategory(
        categoryUuid: 'c1',
        subcategoryUuid: 's1',
        name: '  Νέο  ',
        iconIndex: 2,
      );
      expect(result.rejection, isNull);
      expect(result.outcome, WriteOutcome.confirmed);

      final doc = (await subcategoriesRef('c1').doc('s1').get()).data()!;
      expect(doc['name'], 'Νέο');
      expect(doc['icon_index'], 2);
      expect(doc['display_order'], 3);
      expect(doc['category_id'], 'c1');
      expect(doc['deleted'], isFalse);
      expect(doc['extra_field'], 'keep');
      expect(doc['updated_at'], isA<Timestamp>());

      final duplicate = await provider.updateSubcategory(
        categoryUuid: 'c1',
        subcategoryUuid: 's1',
        name: 'δεύτερο',
      );
      expect(
        duplicate.rejection,
        CategoryWriteRejection.duplicateSubcategoryName,
      );
      expect(duplicate.hasWrite, isFalse);

      final self = await provider.updateSubcategory(
        categoryUuid: 'c1',
        subcategoryUuid: 's1',
        name: 'Νέο',
      );
      expect(self.rejection, isNull);
      expect(self.outcome, WriteOutcome.confirmed);
    });

    test('E166: edit εικονιδίου με αμετάβλητο όνομα επιτρέπεται παρά ζεύγος τόνων (κατηγορία)', () async {
      await seedCategory(id: 'c1', name: 'Καφές');
      await seedCategory(id: 'c2', name: 'Καφες');
      await seedCategory(id: 'c3', name: 'Τσάι');
      final provider = await loadedProvider();

      // Το όνομα δεν αλλάζει (ίδιο κλειδί με το existing) → παράλειψη duplicate check.
      final unchanged = await provider.updateCategory(
        categoryUuid: 'c1',
        name: 'Καφές',
        iconIndex: 7,
      );
      expect(unchanged.rejection, isNull);
      expect(unchanged.outcome, WriteOutcome.confirmed);
      final doc = (await categoriesRef().doc('c1').get()).data()!;
      expect(doc['name'], 'Καφές');
      expect(doc['icon_index'], 7);

      // Πραγματική μετονομασία σε άλλο υπάρχον όνομα → κανονικά rejected.
      final renamed = await provider.updateCategory(
        categoryUuid: 'c1',
        name: 'Τσάι',
        iconIndex: 7,
      );
      expect(
        renamed.rejection,
        CategoryWriteRejection.duplicateCategoryName,
      );
      expect(
        (await categoriesRef().doc('c1').get()).data()!['name'],
        'Καφές',
      );
    });

    test('E166: edit εικονιδίου με αμετάβλητο όνομα επιτρέπεται παρά ζεύγος τόνων (υποκατηγορία)', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedSubcategory(
        categoryId: 'c1',
        id: 's1',
        name: 'Καφές',
      );
      await seedSubcategory(categoryId: 'c1', id: 's2', name: 'Καφες');
      await seedSubcategory(categoryId: 'c1', id: 's3', name: 'Νερό');
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      final unchanged = await provider.updateSubcategory(
        categoryUuid: 'c1',
        subcategoryUuid: 's1',
        name: 'Καφές',
        iconIndex: 3,
      );
      expect(unchanged.rejection, isNull);
      expect(unchanged.outcome, WriteOutcome.confirmed);
      final doc = (await subcategoriesRef('c1').doc('s1').get()).data()!;
      expect(doc['name'], 'Καφές');
      expect(doc['icon_index'], 3);

      final renamed = await provider.updateSubcategory(
        categoryUuid: 'c1',
        subcategoryUuid: 's1',
        name: 'Νερό',
        iconIndex: 3,
      );
      expect(
        renamed.rejection,
        CategoryWriteRejection.duplicateSubcategoryName,
      );
      expect(
        (await subcategoriesRef('c1').doc('s1').get()).data()!['name'],
        'Καφές',
      );
    });
  });

  group('checkCanDelete — κατηγορία (E150)', () {
    test('χωρίς αναφορές → allowed', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      final provider = await loadedProvider();

      final decision = await provider.checkCanDelete(categoryUuid: 'c1');
      expect(decision.outcome, CategoryDeleteOutcome.allowed);
      expect(decision.canDelete, isTrue);
      expect(decision.rejection, isNull);
      expect(decision.message, isNull);
    });

    test('μη διαγραμμένη κίνηση (και υποκατηγορίας) μπλοκάρει', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedTransaction(
        id: 't1',
        categoryId: 'c1',
        subcategoryId: 'sub-1',
      );
      await seedTransaction(
        id: 't-del',
        categoryId: 'c1',
        deleted: true,
      );
      await seedTransaction(
        id: 't-other',
        categoryId: 'c2',
        deleted: false,
      );
      final provider = await loadedProvider();

      final decision = await provider.checkCanDelete(categoryUuid: 'c1');
      expect(decision.outcome, CategoryDeleteOutcome.blockedTransactions);
      expect(decision.canDelete, isFalse);
      expect(
        decision.rejection,
        CategoryWriteRejection.blockedTransactions,
      );
      expect(decision.message, contains('συναλλαγές'));
    });

    test('διαγραμμένες κινήσεις δεν μπλοκάρουν', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedTransaction(id: 't-del', categoryId: 'c1', deleted: true);
      await seedTransaction(
        id: 't-other',
        categoryId: 'c2',
        subcategoryId: 'sub-1',
        deleted: false,
      );
      final provider = await loadedProvider();

      final decision = await provider.checkCanDelete(categoryUuid: 'c1');
      expect(decision.outcome, CategoryDeleteOutcome.allowed);
    });

    test('ενεργό budget μπλοκάρει· legacy/inactive/deleted δεν μπλοκάρουν', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      final provider = await loadedProvider();

      await seedBudget(
        id: 'b-legacy',
        categoryId: 'c1',
        isActive: null,
      );
      await seedBudget(
        id: 'b-inactive',
        categoryId: 'c1',
        isActive: false,
      );
      await seedBudget(
        id: 'b-deleted',
        categoryId: 'c1',
        isActive: true,
        deleted: true,
      );
      final allowed = await provider.checkCanDelete(categoryUuid: 'c1');
      expect(allowed.outcome, CategoryDeleteOutcome.allowed);

      await seedBudget(
        id: 'b-active',
        categoryId: 'c1',
        subcategoryId: 'sub-1',
        isActive: true,
      );
      final blocked = await provider.checkCanDelete(categoryUuid: 'c1');
      expect(blocked.outcome, CategoryDeleteOutcome.blockedBudgets);
      expect(blocked.rejection, CategoryWriteRejection.blockedBudgets);
      expect(blocked.message, contains('προϋπολογισμούς'));
    });
  });

  group('checkCanDelete — υποκατηγορία με διπλό match (E150)', () {
    test('ίδιο sub-1 σε άλλη κατηγορία δεν μπλοκάρει (transactions)', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedCategory(id: 'c2', name: 'Αυτοκίνητο');
      await seedTransaction(
        id: 't-c2',
        categoryId: 'c2',
        subcategoryId: 'sub-1',
      );
      final provider = await loadedProvider();

      final c1Decision = await provider.checkCanDelete(
        categoryUuid: 'c1',
        subcategoryUuid: 'sub-1',
      );
      expect(c1Decision.outcome, CategoryDeleteOutcome.allowed);

      final c2Decision = await provider.checkCanDelete(
        categoryUuid: 'c2',
        subcategoryUuid: 'sub-1',
      );
      expect(
        c2Decision.outcome,
        CategoryDeleteOutcome.blockedTransactions,
      );
    });

    test('ίδιο sub-1 σε άλλη κατηγορία δεν μπλοκάρει (budgets)', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedCategory(id: 'c2', name: 'Αυτοκίνητο');
      await seedBudget(
        id: 'b-c2',
        categoryId: 'c2',
        subcategoryId: 'sub-1',
        isActive: true,
      );
      final provider = await loadedProvider();

      final c1Decision = await provider.checkCanDelete(
        categoryUuid: 'c1',
        subcategoryUuid: 'sub-1',
      );
      expect(c1Decision.outcome, CategoryDeleteOutcome.allowed);

      final c2Decision = await provider.checkCanDelete(
        categoryUuid: 'c2',
        subcategoryUuid: 'sub-1',
      );
      expect(c2Decision.outcome, CategoryDeleteOutcome.blockedBudgets);
    });

    test('ενεργό budget ίδιας υποκατηγορίας μπλοκάρει· inactive/deleted/legacy όχι', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      final provider = await loadedProvider();

      await seedBudget(
        id: 'b-inactive',
        categoryId: 'c1',
        subcategoryId: 'sub-1',
        isActive: false,
      );
      await seedBudget(
        id: 'b-legacy',
        categoryId: 'c1',
        subcategoryId: 'sub-1',
        isActive: null,
      );
      await seedBudget(
        id: 'b-deleted',
        categoryId: 'c1',
        subcategoryId: 'sub-1',
        isActive: true,
        deleted: true,
      );
      await seedBudget(
        id: 'b-other-sub',
        categoryId: 'c1',
        subcategoryId: 'sub-2',
        isActive: true,
      );
      await seedBudget(
        id: 'b-category-only',
        categoryId: 'c1',
        isActive: true,
      );

      final allowed = await provider.checkCanDelete(
        categoryUuid: 'c1',
        subcategoryUuid: 'sub-1',
      );
      expect(allowed.outcome, CategoryDeleteOutcome.allowed);

      await seedBudget(
        id: 'b-active',
        categoryId: 'c1',
        subcategoryId: 'sub-1',
        isActive: true,
      );
      final blocked = await provider.checkCanDelete(
        categoryUuid: 'c1',
        subcategoryUuid: 'sub-1',
      );
      expect(blocked.outcome, CategoryDeleteOutcome.blockedBudgets);
    });

    test('διαγραμμένη κίνηση ίδιου ζεύγους δεν μπλοκάρει', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedTransaction(
        id: 't-del',
        categoryId: 'c1',
        subcategoryId: 'sub-1',
        deleted: true,
      );
      final provider = await loadedProvider();

      final decision = await provider.checkCanDelete(
        categoryUuid: 'c1',
        subcategoryUuid: 'sub-1',
      );
      expect(decision.outcome, CategoryDeleteOutcome.allowed);
    });
  });

  group('offline/timeout → unknown (E150)', () {
    test('αποτυχία ανάγνωσης → unknown', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      final provider = await loadedProvider(
        readQuery: (_) => Future<QuerySnapshot<Map<String, dynamic>>>.error(
          Exception('offline'),
        ),
      );

      final decision = await provider.checkCanDelete(categoryUuid: 'c1');
      expect(decision.outcome, CategoryDeleteOutcome.unknown);
      expect(decision.canDelete, isFalse);
      expect(decision.rejection, CategoryWriteRejection.checkUnknown);
      expect(decision.message, contains('έλεγχος διαγραφής'));
    });

    test('timeout ανάγνωσης → unknown χωρίς αναμονή του future', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      final never = Completer<QuerySnapshot<Map<String, dynamic>>>();
      final provider = await loadedProvider(
        readQuery: (_) => never.future,
        readTimeout: const Duration(milliseconds: 30),
      );

      final decision = await provider.checkCanDelete(categoryUuid: 'c1');
      expect(decision.outcome, CategoryDeleteOutcome.unknown);
      expect(decision.canDelete, isFalse);
    });

    test('κενός userId → unknown', () async {
      final empty = CategoriesProvider(userId: '');
      providers.add(empty);

      final decision = await empty.checkCanDelete(categoryUuid: 'c1');
      expect(decision.outcome, CategoryDeleteOutcome.unknown);
    });
  });

  group('deleteCategory / deleteSubcategory — re-check μέσα στη διαγραφή (E150)', () {
    test('απόρριψη στο re-check δεν κάνει write (κατηγορία)', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedTransaction(id: 't1', categoryId: 'c1');
      final provider = await loadedProvider();

      final blocked = await provider.deleteCategory(categoryUuid: 'c1');
      expect(
        blocked.rejection,
        CategoryWriteRejection.blockedTransactions,
      );
      expect(blocked.hasWrite, isFalse);
      expect(
        (await categoriesRef().doc('c1').get()).data()!['deleted'],
        isFalse,
      );

      await transactionsRef().doc('t1').delete();
      await seedBudget(id: 'b1', categoryId: 'c1', isActive: true);
      final budgetBlocked = await provider.deleteCategory(categoryUuid: 'c1');
      expect(
        budgetBlocked.rejection,
        CategoryWriteRejection.blockedBudgets,
      );
      expect(
        (await categoriesRef().doc('c1').get()).data()!['deleted'],
        isFalse,
      );

      await budgetsRef().doc('b1').update({'is_active': false});
      final allowed = await provider.deleteCategory(categoryUuid: 'c1');
      expect(allowed.rejection, isNull);
      expect(allowed.outcome, WriteOutcome.confirmed);
      expect(
        (await categoriesRef().doc('c1').get()).data()!['deleted'],
        isTrue,
      );
    });

    test('απόρριψη στο re-check δεν κάνει write (υποκατηγορία)', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedSubcategory(
        categoryId: 'c1',
        id: 'sub-1',
        name: 'Καύσιμα',
      );
      await seedTransaction(
        id: 't1',
        categoryId: 'c1',
        subcategoryId: 'sub-1',
      );
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      final blocked = await provider.deleteSubcategory(
        categoryUuid: 'c1',
        subcategoryUuid: 'sub-1',
      );
      expect(
        blocked.rejection,
        CategoryWriteRejection.blockedTransactions,
      );
      expect(blocked.hasWrite, isFalse);
      expect(
        (await subcategoriesRef('c1').doc('sub-1').get())
            .data()!['deleted'],
        isFalse,
      );

      await transactionsRef().doc('t1').delete();
      await seedBudget(
        id: 'b1',
        categoryId: 'c1',
        subcategoryId: 'sub-1',
        isActive: true,
      );
      final budgetBlocked = await provider.deleteSubcategory(
        categoryUuid: 'c1',
        subcategoryUuid: 'sub-1',
      );
      expect(
        budgetBlocked.rejection,
        CategoryWriteRejection.blockedBudgets,
      );
      expect(
        (await subcategoriesRef('c1').doc('sub-1').get())
            .data()!['deleted'],
        isFalse,
      );

      await budgetsRef().doc('b1').update({'is_active': false});
      final allowed = await provider.deleteSubcategory(
        categoryUuid: 'c1',
        subcategoryUuid: 'sub-1',
      );
      expect(allowed.rejection, isNull);
      expect(allowed.outcome, WriteOutcome.confirmed);
      final doc = (await subcategoriesRef('c1').doc('sub-1').get()).data()!;
      expect(doc['deleted'], isTrue);
      expect(doc['name'], 'Καύσιμα');
    });

    test('ίδιο sub-1 σε άλλη κατηγορία δεν μπλοκάρει τη διαγραφή', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedCategory(id: 'c2', name: 'Αυτοκίνητο');
      await seedSubcategory(
        categoryId: 'c1',
        id: 'sub-1',
        name: 'Καύσιμα',
      );
      await seedTransaction(
        id: 't-c2',
        categoryId: 'c2',
        subcategoryId: 'sub-1',
      );
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      final result = await provider.deleteSubcategory(
        categoryUuid: 'c1',
        subcategoryUuid: 'sub-1',
      );
      expect(result.rejection, isNull);
      expect(result.outcome, WriteOutcome.confirmed);
      expect(
        (await subcategoriesRef('c1').doc('sub-1').get())
            .data()!['deleted'],
        isTrue,
      );
      expect(
        (await transactionsRef().doc('t-c2').get()).data()!['deleted'],
        isFalse,
      );
    });

    test('unknown κατά τον έλεγχο → καμία διαγραφή', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedSubcategory(
        categoryId: 'c1',
        id: 'sub-1',
        name: 'Καύσιμα',
      );
      final provider = await loadedProvider(
        waitSubcategoriesFor: ['c1'],
        readQuery: (_) => Future<QuerySnapshot<Map<String, dynamic>>>.error(
          Exception('offline'),
        ),
      );

      final cat = await provider.deleteCategory(categoryUuid: 'c1');
      expect(cat.rejection, CategoryWriteRejection.checkUnknown);
      expect(cat.hasWrite, isFalse);
      expect(
        (await categoriesRef().doc('c1').get()).data()!['deleted'],
        isFalse,
      );

      final sub = await provider.deleteSubcategory(
        categoryUuid: 'c1',
        subcategoryUuid: 'sub-1',
      );
      expect(sub.rejection, CategoryWriteRejection.checkUnknown);
      expect(sub.hasWrite, isFalse);
      expect(
        (await subcategoriesRef('c1').doc('sub-1').get())
            .data()!['deleted'],
        isFalse,
      );
    });

    test('κενά ids → checkUnknown χωρίς write', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      final provider = await loadedProvider();

      expect(
        (await provider.deleteCategory(categoryUuid: '  ')).rejection,
        CategoryWriteRejection.checkUnknown,
      );
      expect(
        (await provider.deleteSubcategory(
          categoryUuid: 'c1',
          subcategoryUuid: ' ',
        )).rejection,
        CategoryWriteRejection.checkUnknown,
      );
      expect(
        (await categoriesRef().doc('c1').get()).data()!['deleted'],
        isFalse,
      );
    });
  });

  group('ensureDefaultSubcategory — E150 normalization', () {
    test('ενεργή default με διαφορετικά κενά/case → existing χωρίς write', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedSubcategory(
        categoryId: 'c1',
        id: 's-existing',
        name: '  χωρίς   υποκατηγορία ',
      );
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      final result = await provider.ensureDefaultSubcategory(
        categoryUuid: 'c1',
        transactionType: 'expense',
      );
      expect(result.outcome, DefaultSubcategoryOutcome.existing);
      expect(result.model?.uuid, 's-existing');
      expect((await subcategoriesRef('c1').get()).docs, hasLength(1));
    });

    test('διαγραμμένη default με κανονικοποιημένο όνομα → restored', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedSubcategory(
        categoryId: 'c1',
        id: 's-deleted',
        name: ' ΧΩΡΊΣ  ΥΠΟΚΑΤΗΓΟΡΊΑ ',
        deleted: true,
      );
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      final result = await provider.ensureDefaultSubcategory(
        categoryUuid: 'c1',
        transactionType: 'expense',
      );
      expect(result.outcome, DefaultSubcategoryOutcome.restored);
      expect(result.model?.uuid, 's-deleted');
      expect(
        (await subcategoriesRef('c1').doc('s-deleted').get())
            .data()!['deleted'],
        isFalse,
      );
    });

    test('καμία default → δημιουργία στο σταθερό id', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      final result = await provider.ensureDefaultSubcategory(
        categoryUuid: 'c1',
        transactionType: 'income',
      );
      expect(result.outcome, DefaultSubcategoryOutcome.created);
      expect(result.model?.uuid, 'sub-default');
      expect(result.model?.displayOrder, 0);
      final docs = (await subcategoriesRef('c1').get()).docs;
      expect(docs, hasLength(1));
      expect(docs.single.data()['name'], 'Χωρίς Υποκατηγορία');
    });

    test('διαγραμμένη default χωρίς τόνους → restored με το δικό της όνομα', () async {
      await seedCategory(id: 'c1', name: 'Σπίτι');
      await seedSubcategory(
        categoryId: 'c1',
        id: 's-deleted',
        name: 'Χωρις Υποκατηγορια',
        deleted: true,
      );
      final provider = await loadedProvider(waitSubcategoriesFor: ['c1']);

      final result = await provider.ensureDefaultSubcategory(
        categoryUuid: 'c1',
        transactionType: 'expense',
      );
      expect(result.outcome, DefaultSubcategoryOutcome.restored);
      expect(result.model?.uuid, 's-deleted');
      expect(result.model?.name, 'Χωρις Υποκατηγορια');
      final doc = (await subcategoriesRef('c1').doc('s-deleted').get()).data()!;
      expect(doc['deleted'], isFalse);
      expect(doc['name'], 'Χωρις Υποκατηγορια');
    });
  });
}
