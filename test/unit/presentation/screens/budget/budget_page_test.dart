// ============================================================
// FILE: budget_page_test.dart
// Path: test/unit/presentation/screens/budget/budget_page_test.dart
// Ρόλος: E135 — απόκρυψη legacy total budget από λίστα/άθροισμα, ρητός
// καθαρισμός με επιβεβαίωση και αποκλεισμός από ενέργειες ομάδας.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/session/session.dart';
import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/presentation/screens/budget/budget_page.dart';
import 'package:family_economy/providers/accounts_provider.dart';
import 'package:family_economy/providers/budgets_provider.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/providers/transactions_provider.dart';

class _FakeAccountsProvider extends AccountsProvider {
  _FakeAccountsProvider() : super(userId: '');

  @override
  AccountModel? getAccountByUuid(String uuid) => null;
}

class _FakeCategoriesProvider extends CategoriesProvider {
  _FakeCategoriesProvider(this.categories) : super(userId: '');

  final List<CategoryModel> categories;

  @override
  bool get isLoading => false;

  @override
  List<CategoryModel> get allCategories => categories;

  @override
  List<CategoryModel> getCategoriesByType(String type) =>
      categories.where((c) => c.type == type).toList();

  @override
  CategoryModel? getCategoryByUuid(String uuid) {
    for (final category in categories) {
      if (category.uuid == uuid) return category;
    }
    return null;
  }
}

class _FakeTransactionsProvider extends TransactionsProvider {
  _FakeTransactionsProvider(this.transactions) : super(userId: '');

  final List<TransactionModel> transactions;

  @override
  List<TransactionModel> getTransactionsForPeriod(
    String period, {
    bool includePendingScheduled = false,
  }) => transactions;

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

CategoryModel _category() {
  return CategoryModel(
    uuid: 'c1',
    userId: 'u1',
    name: 'Κατηγορία 1',
    type: 'expense',
    isSystem: false,
    hidden: false,
    displayOrder: 1,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    deleted: false,
  );
}

TransactionModel _expense({double amount = 25}) {
  return TransactionModel(
    id: 't1',
    userId: 'u1',
    accountId: 'a1',
    categoryId: 'c1',
    subcategoryId: 's1',
    amount: amount,
    date: DateTime(2026, 12, 10),
    rawType: 'expense',
    transactionType: 'expense',
  );
}

void main() {
  const userId = 'u1';
  late FakeFirebaseFirestore db;
  late BudgetsProvider budgetsProvider;
  late _FakeAccountsProvider accountsProvider;
  late _FakeCategoriesProvider categoriesProvider;
  late _FakeTransactionsProvider transactionsProvider;

  DocumentReference<Map<String, dynamic>> budgetRef(String uuid) => db
      .collection('users')
      .doc(userId)
      .collection('budgets')
      .doc(uuid);

  Future<void> seedBudget(
    String uuid, {
    required String budgetType,
    String? categoryId,
    String? subcategoryId,
    String? name = 'Ομάδα',
    String? accountId,
    Object? startDate = '2026-12-01',
    Object? endDate = '2026-12-31',
    double amount = 100,
    bool isActive = true,
    bool deleted = false,
  }) {
    return budgetRef(uuid).set(<String, dynamic>{
      'user_id': userId,
      'name': name,
      'budget_type': budgetType,
      'category_id': categoryId,
      'subcategory_id': subcategoryId,
      'account_id': accountId,
      'period_type': 'monthly',
      'start_date': startDate,
      'end_date': endDate,
      'amount': amount,
      'currency': 'EUR',
      'alert_threshold': 80,
      'allow_overspend': true,
      'is_active': isActive,
      'created_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'updated_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'last_modified_device_id': 'test',
      'deleted': deleted,
    });
  }

  Future<void> seedGroup() async {
    await seedBudget(
      'b-cat',
      budgetType: 'category',
      categoryId: 'c1',
      amount: 100,
    );
    await seedBudget(
      'b-sub',
      budgetType: 'subcategory',
      categoryId: 'c1',
      subcategoryId: 's1',
      amount: 60,
    );
    await seedBudget(
      'b-total',
      budgetType: 'total',
      amount: 500,
    );
    // Ανενεργό legacy total: δεν φορτώνεται/εμφανίζεται και δεν μετριέται.
    await seedBudget(
      'b-total-inactive',
      budgetType: 'total',
      amount: 900,
      isActive: false,
    );
  }

  Future<void> pumpBudgetPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    accountsProvider = _FakeAccountsProvider();
    categoriesProvider = _FakeCategoriesProvider([_category()]);
    transactionsProvider = _FakeTransactionsProvider([_expense()]);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<BudgetsProvider>.value(value: budgetsProvider),
          ChangeNotifierProvider<AccountsProvider>.value(
            value: accountsProvider,
          ),
          ChangeNotifierProvider<CategoriesProvider>.value(
            value: categoriesProvider,
          ),
          ChangeNotifierProvider<TransactionsProvider>.value(
            value: transactionsProvider,
          ),
        ],
        child: SessionScope(
          session: const Session(userId: userId, defaultCurrency: 'EUR'),
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(0.5),
              ),
              child: child!,
            ),
            home: const Scaffold(body: BudgetPage()),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
    expect(budgetsProvider.isLoading, isFalse);
  }

  Future<void> drainSnackBar(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  }

  setUp(() {
    db = FakeFirebaseFirestore();
  });

  tearDown(() {
    budgetsProvider.dispose();
    accountsProvider.dispose();
    categoriesProvider.dispose();
    transactionsProvider.dispose();
  });

  testWidgets(
    'E135: κρύβει legacy total από λίστα/Πορεία/Σύνολο και δείχνει πλήθος ενεργών',
    (tester) async {
      await seedGroup();
      budgetsProvider = BudgetsProvider(userId: userId, db: db);

      await pumpBudgetPage(tester);

      expect(find.text('Παλιοί προϋπολογισμοί συνόλου: 1'), findsOneWidget);
      expect(find.text('Καθαρισμός παλιών συνόλων'), findsOneWidget);
      expect(find.text('Κατηγορία 1'), findsOneWidget);

      final summaries = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .where((w) => (w.properties.label ?? '').startsWith('Πορεία: '))
          .toList();
      expect(summaries, hasLength(1));
      final label = summaries.single.properties.label!;
      expect(label, contains('Πορεία: ${CurrencyFormatter.format(25)}'));
      expect(label, contains('Σύνολο: ${CurrencyFormatter.format(100)}'));
      expect(label, isNot(contains(CurrencyFormatter.format(50))));
      expect(label, isNot(contains(CurrencyFormatter.format(600))));
    },
  );

  testWidgets('E135: ακύρωση δεν διαγράφει, επιβεβαίωση καθαρίζει μόνο total', (
    tester,
  ) async {
    await seedGroup();
    budgetsProvider = BudgetsProvider(userId: userId, db: db);
    await pumpBudgetPage(tester);

    await tester.tap(find.text('Καθαρισμός παλιών συνόλων'));
    await tester.pumpAndSettle();
    expect(
      find.text('Καθαρισμός παλιών προϋπολογισμών συνόλου'),
      findsOneWidget,
    );
    expect(find.textContaining('Θα διαγραφεί 1 παλιός'), findsOneWidget);

    await tester.tap(find.text('Άκυρο'));
    await tester.pumpAndSettle();
    expect(
      (await budgetRef('b-total').get()).data()!['deleted'],
      isFalse,
    );
    expect(find.text('Παλιοί προϋπολογισμοί συνόλου: 1'), findsOneWidget);

    await tester.tap(find.text('Καθαρισμός παλιών συνόλων'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Διαγραφή'));
    await tester.pumpAndSettle();

    expect((await budgetRef('b-total').get()).data()!['deleted'], isTrue);
    expect((await budgetRef('b-cat').get()).data()!['deleted'], isFalse);
    expect((await budgetRef('b-sub').get()).data()!['deleted'], isFalse);
    expect((await budgetRef('b-total-inactive').get()).data()!['deleted'], isFalse);
    expect(find.text('Παλιοί προϋπολογισμοί συνόλου: 1'), findsNothing);
    expect(find.text('Οι παλιοί προϋπολογισμοί συνόλου διαγράφηκαν'), findsOneWidget);

    await drainSnackBar(tester);
  });

  testWidgets('E135: διαγραφή ομάδας δεν αγγίζει legacy total', (tester) async {
    await seedGroup();
    budgetsProvider = BudgetsProvider(userId: userId, db: db);
    await pumpBudgetPage(tester);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Διαγραφή Προϋπολογισμού'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ναι'));
    await tester.pumpAndSettle();

    expect((await budgetRef('b-cat').get()).data()!['deleted'], isTrue);
    expect((await budgetRef('b-sub').get()).data()!['deleted'], isTrue);
    expect((await budgetRef('b-total').get()).data()!['deleted'], isFalse);
    expect(find.text('Παλιοί προϋπολογισμοί συνόλου: 1'), findsOneWidget);

    await drainSnackBar(tester);
  });

  testWidgets(
    'E151: ορφανός λογαριασμός, «Όλοι», ανώνυμο και επώνυμο «Προϋπολογισμός» σε ξεχωριστές ομάδες',
    (tester) async {
      await seedBudget(
        'b-orphan',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Ομάδα',
        accountId: 'ghost',
      );
      await seedBudget(
        'b-all',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Ομάδα',
        accountId: null,
      );
      await seedBudget(
        'b-unnamed',
        budgetType: 'category',
        categoryId: 'c1',
        name: null,
        accountId: null,
      );
      await seedBudget(
        'b-literal',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Προϋπολογισμός',
        accountId: null,
      );
      budgetsProvider = BudgetsProvider(userId: userId, db: db);

      await pumpBudgetPage(tester);

      expect(find.byIcon(Icons.more_vert), findsNWidgets(4));
      final summaries = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .where((w) => (w.properties.label ?? '').startsWith('Πορεία: '))
          .toList();
      expect(summaries, hasLength(4));
    },
  );

  testWidgets(
    'E151: ίδιο όνομα/λογαριασμός και ίδια ημερολογιακή ημέρα → μία ομάδα παρά διαφορετική ώρα',
    (tester) async {
      await seedBudget(
        'b-morning',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Ομάδα',
        accountId: null,
        startDate: Timestamp.fromDate(DateTime(2026, 12, 1, 8)),
        endDate: Timestamp.fromDate(DateTime(2026, 12, 31, 9)),
        amount: 100,
      );
      await seedBudget(
        'b-night',
        budgetType: 'category',
        categoryId: 'c1',
        name: 'Ομάδα',
        accountId: null,
        startDate: Timestamp.fromDate(DateTime(2026, 12, 1, 22)),
        endDate: Timestamp.fromDate(DateTime(2026, 12, 31, 23)),
        amount: 50,
      );
      budgetsProvider = BudgetsProvider(userId: userId, db: db);

      await pumpBudgetPage(tester);

      expect(find.byIcon(Icons.more_vert), findsOneWidget);
      final summaries = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .where((w) => (w.properties.label ?? '').startsWith('Πορεία: '))
          .toList();
      expect(summaries, hasLength(1));
      expect(
        summaries.single.properties.label,
        contains('Σύνολο: ${CurrencyFormatter.format(150)}'),
      );
    },
  );
}
