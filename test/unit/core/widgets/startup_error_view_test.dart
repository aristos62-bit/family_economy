import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/widgets/startup_error_view.dart';

void main() {
  group('StartupErrorView', () {
    testWidgets('εμφανίζει τίτλο, μήνυμα και κύρια ενέργεια', (
        tester,
        ) async {
      var taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StartupErrorView(
              title: 'Σφάλμα Αρχικοποίησης',
              message: 'Η εφαρμογή δεν μπόρεσε να συνδεθεί.',
              primaryLabel: 'Επανεκκίνηση',
              onPrimary: () => taps++,
            ),
          ),
        ),
      );

      expect(find.text('Σφάλμα Αρχικοποίησης'), findsOneWidget);
      expect(find.text('Η εφαρμογή δεν μπόρεσε να συνδεθεί.'), findsOneWidget);
      expect(find.text('Επανεκκίνηση'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);

      await tester.tap(find.text('Επανεκκίνηση'));
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('απενεργοποιεί την κύρια ενέργεια όταν primaryEnabled = false',
        (
        tester,
        ) async {
      var taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StartupErrorView(
              title: 'Τίτλος',
              message: 'Μήνυμα',
              primaryLabel: 'Νέα προσπάθεια…',
              primaryEnabled: false,
              onPrimary: () => taps++,
            ),
          ),
        ),
      );

      final button = tester.widget<ElevatedButton>(
        find.byWidgetPredicate((w) => w is ElevatedButton),
      );
      expect(button.onPressed, isNull);

      await tester.tap(find.text('Νέα προσπάθεια…'));
      await tester.pump();
      expect(taps, 0);
    });

    testWidgets('κρύβει τις λεπτομέρειες όταν είναι null ή κενές', (
        tester,
        ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StartupErrorView(
              title: 'Τίτλος',
              message: 'Μήνυμα',
              primaryLabel: 'Ξανά',
              onPrimary: () {},
            ),
          ),
        ),
      );

      expect(find.text('Σφάλμα: δοκιμή'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StartupErrorView(
              title: 'Τίτλος',
              message: 'Μήνυμα',
              details: '   ',
              primaryLabel: 'Ξανά',
              onPrimary: () {},
            ),
          ),
        ),
      );

      expect(find.text('   '), findsNothing);
    });

    testWidgets('εμφανίζει τις λεπτομέρειες όταν έχουν περιεχόμενο', (
        tester,
        ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StartupErrorView(
              title: 'Τίτλος',
              message: 'Μήνυμα',
              details: 'Σφάλμα: δοκιμή',
              primaryLabel: 'Ξανά',
              onPrimary: () {},
            ),
          ),
        ),
      );

      expect(find.text('Σφάλμα: δοκιμή'), findsOneWidget);
    });

    testWidgets('δείχνει δευτερεύουσα ενέργεια μόνο όταν δοθεί', (
        tester,
        ) async {
      var secondaryTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StartupErrorView(
              title: 'Τίτλος',
              message: 'Μήνυμα',
              primaryLabel: 'Ξανά',
              onPrimary: () {},
              secondaryLabel: 'Αποσύνδεση',
              onSecondary: () => secondaryTaps++,
            ),
          ),
        ),
      );

      expect(find.byType(OutlinedButton), findsOneWidget);
      expect(find.text('Αποσύνδεση'), findsOneWidget);

      await tester.tap(find.text('Αποσύνδεση'));
      await tester.pump();

      expect(secondaryTaps, 1);
    });

    testWidgets('δεν πετά overflow σε μικρή οθόνη με textScale 1.45', (
        tester,
        ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 480),
              textScaler: TextScaler.linear(1.45),
            ),
            child: Scaffold(
              body: StartupErrorView(
                title: 'Νεότερη έκδοση δεδομένων',
                message:
                'Τα δεδομένα σας ανήκουν σε νεότερη έκδοση της '
                    'εφαρμογής. Ενημερώστε την εφαρμογή και δοκιμάστε ξανά.',
                details:
                'Σφάλμα: unavailable — δοκιμή μεγάλου κειμένου '
                    'για έλεγχο overflow',
                primaryLabel: 'Δοκιμή',
                onPrimary: () {},
                secondaryLabel: 'Αποσύνδεση',
                onSecondary: () {},
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('E147: tokens ανά brightness — χωρίς λευκή κάρτα σε dark', (
      tester,
    ) async {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: StartupErrorView(
                title: 'Τίτλος',
                message: 'Μήνυμα',
                details: 'Λεπτομέρειες',
                primaryLabel: 'Ξανά',
                onPrimary: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final icon = tester.widget<Icon>(find.byIcon(Icons.error_outline));
        expect(icon.color, ColorsUI.getError(brightness));

        final title = tester.widget<Text>(find.text('Τίτλος'));
        expect(title.style?.color, ColorsUI.getTextPrimary(brightness));
        final message = tester.widget<Text>(find.text('Μήνυμα'));
        expect(message.style?.color, ColorsUI.getTextPrimary(brightness));

        final tinted = Color.alphaBlend(
          ColorsUI.getError(brightness).withValues(alpha: 0.15),
          ColorsUI.getBackground(brightness),
        );
        expect(
          ColorsUI.contrastRatio(ColorsUI.getTextPrimary(brightness), tinted),
          greaterThanOrEqualTo(ColorsUI.minContrastRatio),
        );

        final detailsContainer = tester
            .widgetList<Container>(
              find.ancestor(
                of: find.text('Λεπτομέρειες'),
                matching: find.byType(Container),
              ),
            )
            .firstWhere((c) {
              final d = c.decoration;
              return d is BoxDecoration && d.border != null;
            });
        final decoration = detailsContainer.decoration! as BoxDecoration;
        expect(decoration.color, ColorsUI.getSurface(brightness));
        expect(decoration.color, isNot(Colors.white));
        final border = decoration.border! as Border;
        expect(border.top.color, ColorsUI.getError(brightness));
        final detailsText = tester.widget<Text>(find.text('Λεπτομέρειες'));
        expect(detailsText.style?.color, ColorsUI.getTextPrimary(brightness));

        final button = tester.widget<ElevatedButton>(
          find.byWidgetPredicate((w) => w is ElevatedButton),
        );
        final bg = button.style!.backgroundColor!.resolve(<WidgetState>{});
        final fg = button.style!.foregroundColor!.resolve(<WidgetState>{});
        expect(bg, ColorsUI.getError(brightness));
        expect(fg, ColorsUI.getOnError(brightness));
        expect(
          ColorsUI.contrastRatio(fg!, bg!),
          greaterThanOrEqualTo(ColorsUI.minContrastRatio),
        );
      }
    });
  });
}