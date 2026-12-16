// ============================================================
// FILE: stats4_budget_page_test.dart
// Path: test/unit/presentation/screens/stats/stats4_budget_page_test.dart
// Ρόλος: E139 — αποθήκευση προϋπολογισμών από Stats4: όταν η έκβαση είναι
// queued (offline/timeout), το «αποθηκεύτηκε» μένει false και το optimistic
// αποτέλεσμα αντικαθίσταται στην επόμενη αποθήκευση χωρίς διπλότυπα.
// ============================================================

import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/session/session.dart';
import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/utils/stats4_policy.dart';
import 'package:family_economy/presentation/screens/stats/stats4_budget_page.dart';
import 'package:family_economy/providers/budgets_provider.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/providers/transactions_provider.dart';

class _FakeConnectivity extends ChangeNotifier implements ConnectivityService {
  @override
  bool get isOnline => false;

  @override
  bool get isOffline => true;

  @override
  bool get isInitialized => true;

  @override
  bool get isConfirmedOffline => true;

  @override
  void Function()? onConfirmedOnline;
}

class _FakeCategoriesProvider extends CategoriesProvider {
  _FakeCategoriesProvider({
    required this.categories,
    required this.subcategories,
  }) : super(userId: '');

  final List<CategoryModel> categories;
  final Map<String, List<SubcategoryModel>> subcategories;

  @override
  bool get isLoading => false;

  @override
  List<CategoryModel> get allCategories => categories;

  @override
  List<CategoryModel> getCategoriesByType(String type) =>
      categories.where((c) => c.type == type).toList();

  @override
  List<SubcategoryModel> getSubcategoriesForCategory(String categoryUuid) =>
      subcategories[categoryUuid] ?? const <SubcategoryModel>[];
}

class _FakeTransactionsProvider extends TransactionsProvider {
  _FakeTransactionsProvider(this.transactions) : super(userId: '');

  final List<TransactionModel> transactions;

  @override
  List<TransactionModel> getTransactionsForPeriod(
    String period, {
    bool includePendingScheduled = false,
  }) =>
      transactions;

  @override
  String? getErrorForPeriod(String period) => null;

  @override
  bool isPeriodReady(String period, DateTime start, DateTime end) => true;

  @override
  Future<void> loadPeriod(
    String period,
    DateTime startDate,
    DateTime endDate,
  ) async {}
}

CategoryModel _category({
  String uuid = 'c1',
  String name = 'Κατηγορία 1',
  String type = 'expense',
}) {
  return CategoryModel(
    uuid: uuid,
    userId: 'u1',
    name: name,
    type: type,
    isSystem: false,
    hidden: false,
    displayOrder: 1,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    deleted: false,
  );
}

SubcategoryModel _subcategory({
  String uuid = 's1',
  String categoryId = 'c1',
  String name = 'Υποκατηγορία 1',
}) {
  return SubcategoryModel(
    uuid: uuid,
    userId: 'u1',
    categoryId: categoryId,
    name: name,
    isSystem: false,
    hidden: false,
    displayOrder: 1,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    deleted: false,
  );
}

TransactionModel _expense({double amount = 30}) {
  final now = DateTime.now();
  final yesterday = now.subtract(const Duration(days: 1));
  return TransactionModel(
    id: 't1',
    userId: 'u1',
    accountId: 'a1',
    categoryId: 'c1',
    subcategoryId: 's1',
    amount: amount,
    date: DateTime(yesterday.year, yesterday.month, yesterday.day, 12),
    rawType: 'expense',
  );
}

class _FakeFirebaseAppPlatform extends FirebaseAppPlatform {
  _FakeFirebaseAppPlatform()
      : super(
          '[DEFAULT]',
          const FirebaseOptions(
            apiKey: 'test-api-key',
            appId: '1:1:android:1',
            messagingSenderId: '1',
            projectId: 'test-project',
          ),
        );
}

class _FakeFirebasePlatform extends FirebasePlatform {
  final _app = _FakeFirebaseAppPlatform();

  @override
  List<FirebaseAppPlatform> get apps => [_app];

  @override
  FirebaseAppPlatform app([String name = defaultFirebaseAppName]) => _app;

  @override
  Future<FirebaseAppPlatform> initializeApp({
    String? name,
    FirebaseOptions? options,
  }) async =>
      _app;
}

void main() {
  testWidgets(
    'E139: queued αποθήκευση → _budgetSaved=false και optimistic budgets '
    'χωρίς διπλότυπα στην επόμενη αποθήκευση',
    (tester) async {
      final previousFirebasePlatform = FirebasePlatform.instance;
      FirebasePlatform.instance = _FakeFirebasePlatform();
      addTearDown(() => FirebasePlatform.instance = previousFirebasePlatform);

      final db = FakeFirebaseFirestore();
      final budgetsProvider = BudgetsProvider(
        userId: 'u1',
        db: db,
        commitTimeout: const Duration(milliseconds: 20),
        commitBatch: (_) => Completer<void>().future,
      );
      addTearDown(budgetsProvider.dispose);

      final categoriesProvider = _FakeCategoriesProvider(
        categories: [_category()],
        subcategories: {
          'c1': [_subcategory()],
        },
      );
      addTearDown(categoriesProvider.dispose);

      final transactionsProvider = _FakeTransactionsProvider([_expense()]);
      addTearDown(transactionsProvider.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<BudgetsProvider>.value(
              value: budgetsProvider,
            ),
            ChangeNotifierProvider<CategoriesProvider>.value(
              value: categoriesProvider,
            ),
            ChangeNotifierProvider<TransactionsProvider>.value(
              value: transactionsProvider,
            ),
            ChangeNotifierProvider<ConnectivityService>(
              create: (_) => _FakeConnectivity(),
            ),
          ],
          child: const SessionScope(
            session: Session(userId: 'u1', defaultCurrency: 'EUR'),
            child: MaterialApp(
              home: Stats4BudgetPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(budgetsProvider.isLoading, isFalse);

      await tester.tap(find.text('Υπολόγισε Στόχο'));
      await tester.pumpAndSettle();
      expect(find.text('Δημιουργία Προϋπολογισμού'), findsOneWidget);
      expect(find.text('Αποθήκευση ως Προϋπολογισμός'), findsOneWidget);
      expect(find.textContaining('Κατηγορία 1'), findsWidgets);

      await tester.ensureVisible(find.text('Αποθήκευση ως Προϋπολογισμός'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Αποθήκευση ως Προϋπολογισμός'));
      await tester.pumpAndSettle();
      expect(find.text('Θα δημιουργηθούν:'), findsOneWidget);
      expect(find.text('1 προϋπολογισμοί κατηγοριών'), findsOneWidget);
      await tester.tap(find.text('Δημιουργία'));
      await tester.pumpAndSettle();
      expect(find.text('Δημιουργία'), findsNothing);
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpAndSettle();

      // Queued: δεν εμφανίζεται ψευδής επιτυχία.
      expect(find.text('Προϋπολογισμός Δημιουργήθηκε!'), findsNothing);
      expect(find.text('Αποθήκευση ως Προϋπολογισμός'), findsOneWidget);

      final optimistic = budgetsProvider.budgets;
      expect(optimistic, isNotEmpty);
      expect(
        optimistic.every((b) => b.name == Stats4Policy.budgetName),
        isTrue,
      );
      // E135: μόνο κατηγορία + υποκατηγορία, κανένα budget «total».
      expect(optimistic.any((b) => b.isTotalBudget), isFalse);
      expect(optimistic.where((b) => b.isCategoryBudget), hasLength(1));
      expect(optimistic.where((b) => b.isSubcategoryBudget), hasLength(1));

      final first = optimistic.first;
      final replaceable = Stats4Policy.replaceableUuids(
        existing: budgetsProvider.budgets,
        start: first.startDate,
        end: first.endDate,
      );
      expect(
        replaceable.toSet(),
        optimistic.map((b) => b.uuid).toSet(),
      );

      // Το optimistic state μένει (queued) και δεν έχει διπλότυπα.
      final stored = await db
          .collection('users')
          .doc('u1')
          .collection('budgets')
          .get();
      expect(stored.docs, isEmpty);
      expect(
        budgetsProvider.budgets.map((b) => b.uuid).toSet().length,
        budgetsProvider.budgets.length,
      );
    },
  );
}
