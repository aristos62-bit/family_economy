// ============================================================
// FILE: graf_6_page_test.dart
// Path: test/unit/presentation/screens/charts/graf_6_page_test.dart
// Ρόλος: E127 — η λίστα κινήσεων (graf_6) διαβάζει πλέον τον provider
// (ίδια πηγή με τα άλλα γραφήματα) και όχι δικό της query:
// - όριο εμφάνισης 100 με ένδειξη «Εμφανίζονται 100 από N»,
// - είδος από το doc (όχι από την κατηγορία),
// - κενή περίοδος → empty state,
// - F1: η σύνοψη/ανακοίνωση μετρά όλες τις κινήσεις, όχι τις 100,
// - F2: «Διαγραμμένη κατηγορία» ≠ «Χωρίς κατηγορία».
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/presentation/screens/charts/graf_6_page.dart';
import 'package:family_economy/providers/accounts_provider.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/providers/transactions_provider.dart';

const String _period = 'Μήνας';

TransactionModel _tx({
  required String id,
  required String notes,
  String? rawType,
  double amount = 10.0,
  String? categoryId = 'c1',
  String? transferGroupId,
  DateTime? date,
}) {
  return TransactionModel(
    id: id,
    userId: 'u1',
    accountId: 'a1',
    categoryId: categoryId,
    subcategoryId: null,
    transferGroupId: transferGroupId,
    amount: amount,
    date: date ?? DateTime.now().subtract(const Duration(minutes: 5)),
    rawType: rawType,
    notes: notes,
  );
}

Future<void> _pump(
  WidgetTester tester,
  List<TransactionModel> transactions,
) async {
  final transactionsProvider = TransactionsProvider(userId: '');
  transactionsProvider.seedPeriodCacheForTest(_period, transactions);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<TransactionsProvider>.value(
          value: transactionsProvider,
        ),
        ChangeNotifierProvider<AccountsProvider>(
          create: (_) => AccountsProvider(userId: ''),
        ),
        ChangeNotifierProvider<CategoriesProvider>(
          create: (_) => CategoriesProvider(userId: ''),
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Graf6Page(selectedPeriod: _period),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('όριο 100 κινήσεων με ένδειξη «Εμφανίζονται 100 από 120»', (
    tester,
  ) async {
    await _pump(tester, [
      for (var i = 0; i < 120; i++)
        _tx(
          id: 'tx$i',
          notes: 'κίνηση $i',
          rawType: i.isEven ? 'income' : 'expense',
          amount: i.isEven ? 10.0 : -10.0,
        ),
    ]);

    expect(find.text('Εμφανίζονται 100 από 120'), findsOneWidget);
  });

  testWidgets('το είδος κρίνεται από το doc, όχι από την κατηγορία', (
    tester,
  ) async {
    await _pump(tester, [
      _tx(
        id: 'income1',
        notes: 'ΕΣΟΔΟ-ΑΠΟ-DOC',
        rawType: 'income',
        amount: -7.0,
      ),
      _tx(
        id: 'expense1',
        notes: 'ΕΞΟΔΟ-ΑΠΟ-DOC',
        rawType: 'expense',
        amount: 12.0,
      ),
    ]);

    expect(find.text('ΕΣΟΔΟ-ΑΠΟ-DOC'), findsOneWidget);
    expect(find.text('ΕΞΟΔΟ-ΑΠΟ-DOC'), findsOneWidget);

    await tester.tap(find.text('Έσοδα'));
    await tester.pumpAndSettle();

    expect(find.text('ΕΣΟΔΟ-ΑΠΟ-DOC'), findsOneWidget);
    expect(find.text('ΕΞΟΔΟ-ΑΠΟ-DOC'), findsNothing);
  });

  testWidgets('κενή περίοδος → empty state', (tester) async {
    await _pump(tester, const <TransactionModel>[]);

    expect(find.text('Δεν βρέθηκαν κινήσεις'), findsOneWidget);
    expect(find.textContaining('Εμφανίζονται'), findsNothing);
  });

  testWidgets('F1: η σύνοψη μετρά όλες τις κινήσεις, όχι το όριο 100', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await _pump(tester, [
      for (var i = 0; i < 120; i++)
        _tx(
          id: 'tx$i',
          notes: 'κίνηση $i',
          rawType: i.isEven ? 'income' : 'expense',
          amount: i.isEven ? 10.0 : -10.0,
        ),
    ]);

    expect(
      find.bySemanticsLabel(RegExp(r'Σύνολο: 120 κινήσεις')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'Σύνολο: 100 κινήσεις')),
      findsNothing,
    );

    handle.dispose();
  });

  testWidgets('F2: διαγραμμένη κατηγορία ≠ κίνηση χωρίς κατηγορία', (
    tester,
  ) async {
    await _pump(tester, [
      _tx(
        id: 'orphan',
        notes: 'ΟΡΦΑΝΗ-ΚΑΤΗΓΟΡΙΑ',
        rawType: 'expense',
        amount: -10.0,
        categoryId: 'deleted-category',
      ),
      _tx(
        id: 'noCategory',
        notes: 'ΧΩΡΙΣ-ΚΑΤΗΓΟΡΙΑ',
        rawType: 'expense',
        amount: -5.0,
        categoryId: null,
      ),
    ]);

    expect(find.text('Διαγραμμένη κατηγορία'), findsOneWidget);
    expect(find.text('Χωρίς κατηγορία'), findsOneWidget);
  });
}
