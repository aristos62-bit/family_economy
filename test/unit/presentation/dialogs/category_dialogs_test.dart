// ============================================================
// FILE: category_dialogs_test.dart
// Path: test/unit/presentation/dialogs/category_dialogs_test.dart
// Ρόλος: Widget tests των EditCategoryDialog και CategoryActionsDialog (E150):
// - inline validation / maxLength 200 σε UTF-16 code units (ίδιο με rules),
// - ελληνικό μήνυμα policy ανά απόφαση διαγραφής,
// - κρυφό κουμπί διαγραφής όταν δεν επιτρέπεται.
// ============================================================

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/category_lifecycle_policy.dart';
import 'package:family_economy/presentation/dialogs/category_actions_dialog.dart';
import 'package:family_economy/presentation/dialogs/edit_category_dialog.dart';

void main() {
  group('EditCategoryDialog — E150', () {
    Future<Map<String, dynamic>? Function()> openEditDialog(
      WidgetTester tester, {
      String currentName = '',
      int? currentIconIndex,
      bool isSubcategory = false,
    }) async {
      Map<String, dynamic>? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    result = await showDialog<Map<String, dynamic>>(
                      context: context,
                      builder: (_) => EditCategoryDialog(
                        currentName: currentName,
                        currentIconIndex: currentIconIndex,
                        type: 'expense',
                        isSubcategory: isSubcategory,
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return () => result;
    }

    Future<void> tapSave(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Αποθήκευση'));
      await tester.tap(find.text('Αποθήκευση'));
      await tester.pumpAndSettle();
    }

    testWidgets('κενό όνομα → inline σφάλμα και ο διάλογος μένει ανοιχτός', (
      tester,
    ) async {
      final result = await openEditDialog(tester);

      await tapSave(tester);

      expect(
        find.text(CategoryWriteRejection.emptyName.message),
        findsOneWidget,
      );
      expect(find.byType(EditCategoryDialog), findsOneWidget);
      expect(result(), isNull);
    });

    testWidgets('μόνο κενά → inline σφάλμα, μετά πληκτρολόγηση καθαρίζει', (
      tester,
    ) async {
      final result = await openEditDialog(tester);

      await tester.enterText(find.byType(TextField), '   ');
      await tapSave(tester);
      expect(
        find.text(CategoryWriteRejection.emptyName.message),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'Νέο');
      await tester.pump();
      expect(
        find.text(CategoryWriteRejection.emptyName.message),
        findsNothing,
      );
      expect(result(), isNull);
    });

    testWidgets('έγκυρο όνομα → trim και pop με name/icon_index', (tester) async {
      final result = await openEditDialog(tester, currentIconIndex: 3);

      await tester.enterText(find.byType(TextField), '  Σούπερ Μάρκετ  ');
      await tapSave(tester);

      expect(result(), isNotNull);
      expect(result()!['name'], 'Σούπερ Μάρκετ');
      expect(result()!['icon_index'], 3);
      expect(find.byType(EditCategoryDialog), findsNothing);
    });

    testWidgets('maxLength 200: 201 χαρακτήρες κόβονται στους 200', (
      tester,
    ) async {
      final result = await openEditDialog(tester);

      await tester.enterText(find.byType(TextField), 'α' * 201);
      await tester.pump();

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.maxLength, categoryMaxNameLength);
      expect(textField.controller!.text.length, 200);

      await tapSave(tester);
      expect(result(), isNotNull);
      expect((result()!['name'] as String).length, 200);
      expect(find.byType(EditCategoryDialog), findsNothing);
    });

    testWidgets('100 emoji (200 UTF-16 units) γίνονται δεκτά', (tester) async {
      final result = await openEditDialog(tester);
      final emoji = '😀' * 100;

      await tester.enterText(find.byType(TextField), emoji);
      await tester.pump();
      await tapSave(tester);

      expect(result(), isNotNull);
      final saved = result()!['name'] as String;
      expect(saved.length, 200);
      expect(find.byType(EditCategoryDialog), findsNothing);
    });

    testWidgets('101 emoji απορρίπτονται inline πριν το write (ίδιο με rules)', (
      tester,
    ) async {
      final result = await openEditDialog(tester);
      final emoji = '😀' * 101;

      await tester.enterText(find.byType(TextField), emoji);
      await tester.pump();
      await tapSave(tester);

      expect(result(), isNull);
      expect(
        find.text(
          'Το όνομα δεν μπορεί να υπερβαίνει τους '
          '$categoryMaxNameLength χαρακτήρες',
        ),
        findsOneWidget,
      );
      expect(find.byType(EditCategoryDialog), findsOneWidget);
    });

    testWidgets('Ακύρωση → null', (tester) async {
      final result = await openEditDialog(tester, currentName: 'Αρχικό');

      await tester.tap(find.text('Ακύρωση'));
      await tester.pumpAndSettle();

      expect(result(), isNull);
      expect(find.byType(EditCategoryDialog), findsNothing);
    });
  });

  group('CategoryActionsDialog — E150', () {
    Future<String? Function()> openActions(
      WidgetTester tester,
      CategoryDeleteDecision decision, {
      String title = 'Σπίτι',
    }) async {
      String? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    result = await showDialog<String>(
                      context: context,
                      builder: (_) => CategoryActionsDialog(
                        title: title,
                        deleteDecision: decision,
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return () => result;
    }

    testWidgets('allowed → εμφανίζει Διαγραφή και επιστρέφει delete', (
      tester,
    ) async {
      final result = await openActions(
        tester,
        CategoryDeleteDecision.allowed,
      );

      expect(find.text('Επεξεργασία'), findsOneWidget);
      expect(find.text('Διαγραφή'), findsOneWidget);
      expect(
        find.text(CategoryWriteRejection.blockedTransactions.message),
        findsNothing,
      );

      await tester.tap(find.text('Διαγραφή'));
      await tester.pumpAndSettle();

      expect(result(), 'delete');
      expect(find.byType(CategoryActionsDialog), findsNothing);
    });

    testWidgets('Επεξεργασία → edit και Ακύρωση → cancel', (tester) async {
      final editResult = await openActions(
        tester,
        CategoryDeleteDecision.allowed,
      );
      await tester.tap(find.text('Επεξεργασία'));
      await tester.pumpAndSettle();
      expect(editResult(), 'edit');

      final cancelResult = await openActions(
        tester,
        CategoryDeleteDecision.allowed,
      );
      await tester.tap(find.text('Ακύρωση'));
      await tester.pumpAndSettle();
      expect(cancelResult(), 'cancel');
    });

    testWidgets('blockedTransactions → χωρίς Διαγραφή + μήνυμα συναλλαγών', (
      tester,
    ) async {
      await openActions(tester, CategoryDeleteDecision.blockedTransactions);

      expect(find.text('Διαγραφή'), findsNothing);
      expect(find.text('Επεξεργασία'), findsOneWidget);
      expect(
        find.text(CategoryWriteRejection.blockedTransactions.message),
        findsOneWidget,
      );
    });

    testWidgets('blockedBudgets → μήνυμα προϋπολογισμών', (tester) async {
      await openActions(tester, CategoryDeleteDecision.blockedBudgets);

      expect(find.text('Διαγραφή'), findsNothing);
      expect(
        find.text(CategoryWriteRejection.blockedBudgets.message),
        findsOneWidget,
      );
    });

    testWidgets('unknown → μήνυμα αποτυχίας ελέγχου διαγραφής', (tester) async {
      await openActions(tester, CategoryDeleteDecision.unknown);

      expect(find.text('Διαγραφή'), findsNothing);
      expect(
        find.text(CategoryWriteRejection.checkUnknown.message),
        findsOneWidget,
      );
    });
  });
}
