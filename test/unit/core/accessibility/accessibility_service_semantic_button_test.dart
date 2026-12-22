// ============================================================
// FILE: accessibility_service_semantic_button_test.dart
// Path: test/unit/core/accessibility/accessibility_service_semantic_button_test.dart
// Ρόλος: Widget tests του SPoT helper AccessibilityService.semanticButton (E160).
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:family_economy/core/accessibility/accessibility_service.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('AccessibilityService.semanticButton (E160)', () {
    testWidgets('ένα node με label, ρόλο κουμπιού, enabled και tap action', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;

      await tester.pumpWidget(
        _wrap(
          AccessibilityService.semanticButton(
            label: 'Διαγραφή κίνησης Σούπερ Μάρκετ',
            hint: 'Πατήστε για διαγραφή',
            onPressed: () => taps++,
            child: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => taps++,
            ),
          ),
        ),
      );

      final finder = find.bySemanticsLabel('Διαγραφή κίνησης Σούπερ Μάρκετ');
      expect(finder, findsOneWidget);

      final node = tester.semantics.find(finder);
      expect(
        node,
        isSemantics(
          label: 'Διαγραφή κίνησης Σούπερ Μάρκετ',
          hint: 'Πατήστε για διαγραφή',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      // TalkBack double-tap → semantic tap action → ίδιο callback.
      tester.semantics.tap(
        find.semantics.byLabel('Διαγραφή κίνησης Σούπερ Μάρκετ'),
      );
      await tester.pump();
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('το εσωτερικό κείμενο δεν δημιουργεί δεύτερο node', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;

      await tester.pumpWidget(
        _wrap(
          AccessibilityService.semanticButton(
            label: 'Ακύρωση διαγραφής',
            onPressed: () => taps++,
            child: TextButton(
              onPressed: () => taps++,
              child: const Text('Ακύρωση'),
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Ακύρωση διαγραφής'), findsOneWidget);
      // Με excludeSemantics το ορατό κείμενο του κουμπιού δεν βγάζει
      // ξεχωριστό node με label «Ακύρωση».
      expect(find.bySemanticsLabel('Ακύρωση'), findsNothing);

      final node = tester.semantics.find(
        find.bySemanticsLabel('Ακύρωση διαγραφής'),
      );
      expect(
        node,
        isSemantics(
          label: 'Ακύρωση διαγραφής',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      // Το semantic tap καλεί μία φορά το callback.
      tester.semantics.tap(find.semantics.byLabel('Ακύρωση διαγραφής'));
      await tester.pump();
      expect(taps, 1);

      // Το κανονικό pointer tap στο εσωτερικό κουμπί δουλεύει επίσης
      // (μία φορά, χωρίς διπλό event).
      await tester.tap(find.byType(TextButton));
      await tester.pump();
      expect(taps, 2);
      handle.dispose();
    });

    testWidgets('disabled: enabled=false και χωρίς tap action', (tester) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _wrap(
          AccessibilityService.semanticButton(
            label: 'Διαγραφή κίνησης Σούπερ Μάρκετ',
            onPressed: null,
            child: const IconButton(
              icon: Icon(Icons.delete_outline),
              onPressed: null,
            ),
          ),
        ),
      );

      final node = tester.semantics.find(
        find.bySemanticsLabel('Διαγραφή κίνησης Σούπερ Μάρκετ'),
      );
      expect(
        node,
        isSemantics(
          label: 'Διαγραφή κίνησης Σούπερ Μάρκετ',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      handle.dispose();
    });

    testWidgets(
      'semanticIconButton: παίρνει onPressed/enabled από το IconButton',
      (tester) async {
        final handle = tester.ensureSemantics();
        var taps = 0;

        await tester.pumpWidget(
          _wrap(
            AccessibilityService.semanticIconButton(
              label: 'Επεξεργασία κίνησης Σούπερ Μάρκετ',
              button: IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => taps++,
              ),
            ),
          ),
        );

        final finder = find.bySemanticsLabel(
          'Επεξεργασία κίνησης Σούπερ Μάρκετ',
        );
        expect(finder, findsOneWidget);
        final node = tester.semantics.find(finder);
        expect(
          node,
          isSemantics(
            label: 'Επεξεργασία κίνησης Σούπερ Μάρκετ',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );

        tester.semantics.tap(
          find.semantics.byLabel('Επεξεργασία κίνησης Σούπερ Μάρκετ'),
        );
        await tester.pump();
        expect(taps, 1);
        handle.dispose();
      },
    );

    testWidgets('semanticIconButton: disabled IconButton → disabled node', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _wrap(
          AccessibilityService.semanticIconButton(
            label: 'Διαγραφή κίνησης Σούπερ Μάρκετ',
            button: const IconButton(
              icon: Icon(Icons.delete_outline),
              onPressed: null,
            ),
          ),
        ),
      );

      final node = tester.semantics.find(
        find.bySemanticsLabel('Διαγραφή κίνησης Σούπερ Μάρκετ'),
      );
      expect(
        node,
        isSemantics(
          label: 'Διαγραφή κίνησης Σούπερ Μάρκετ',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      handle.dispose();
    });

    testWidgets(
      'semanticMaterialButton: παίρνει onPressed/enabled από το ButtonStyleButton',
      (tester) async {
        final handle = tester.ensureSemantics();
        var taps = 0;

        await tester.pumpWidget(
          _wrap(
            AccessibilityService.semanticMaterialButton(
              label: 'Αποθήκευση κίνησης',
              button: ElevatedButton.icon(
                onPressed: () => taps++,
                icon: const Icon(Icons.save),
                label: const Text('Αποθήκευση'),
              ),
            ),
          ),
        );

        final finder = find.bySemanticsLabel('Αποθήκευση κίνησης');
        expect(finder, findsOneWidget);
        expect(find.bySemanticsLabel('Αποθήκευση'), findsNothing);

        final node = tester.semantics.find(finder);
        expect(
          node,
          isSemantics(
            label: 'Αποθήκευση κίνησης',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );

        tester.semantics.tap(find.semantics.byLabel('Αποθήκευση κίνησης'));
        await tester.pump();
        expect(taps, 1);
        handle.dispose();
      },
    );

    testWidgets(
      'semanticMaterialButton: disabled ButtonStyleButton → disabled node',
      (tester) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          _wrap(
            AccessibilityService.semanticMaterialButton(
              label: 'Αποθήκευση κίνησης',
              button: ElevatedButton(
                onPressed: null,
                child: const Text('Αποθήκευση'),
              ),
            ),
          ),
        );

        final node = tester.semantics.find(
          find.bySemanticsLabel('Αποθήκευση κίνησης'),
        );
        expect(
          node,
          isSemantics(
            label: 'Αποθήκευση κίνησης',
            isButton: true,
            hasEnabledState: true,
            isEnabled: false,
            hasTapAction: false,
          ),
        );
        handle.dispose();
      },
    );
  });
}
