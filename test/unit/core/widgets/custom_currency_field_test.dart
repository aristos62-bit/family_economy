// ============================================================
// FILE: custom_currency_field_test.dart
// Path: test/unit/core/widgets/custom_currency_field_test.dart
// Ρόλος: Το πεδίο ποσού δεν αλλοιώνει την είσοδο (AUD-052).
// ============================================================

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/widgets/custom_currency_field.dart';

Future<void> _pumpField(
    WidgetTester tester, {
      required TextEditingController controller,
      required List<AmountParseResult> results,
    }) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: CustomCurrencyField(
          controller: controller,
          onResult: results.add,
        ),
      ),
    ),
  );
}

void main() {
  group('CustomCurrencyField — AUD-052', () {
    testWidgets('άκυρο κείμενο μένει ως έχει', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final results = <AmountParseResult>[];
      await _pumpField(tester, controller: controller, results: results);

      for (final text in const ['-250', '1 500', '1e3', '€ 12,50']) {
        await tester.enterText(find.byType(TextFormField), text);
        await tester.pump();

        expect(controller.text, text, reason: text);
        expect(results.last, isA<AmountInvalid>(), reason: text);
      }

      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('αρνητικό: μήνυμα στο blur, χωρίς αλλαγή κειμένου', (
        tester,
        ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final results = <AmountParseResult>[];
      await _pumpField(tester, controller: controller, results: results);

      await tester.enterText(find.byType(TextFormField), '-250');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      expect(controller.text, '-250');
      expect(find.text(MessagePolicy.numberNegative), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('έγκυρο ποσό μορφοποιείται στο blur', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final results = <AmountParseResult>[];
      await _pumpField(tester, controller: controller, results: results);

      await tester.enterText(find.byType(TextFormField), '1500');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      expect(controller.text, '1.500,00');
      expect((results.last as AmountValid).value, 1500);

      await tester.pump(const Duration(seconds: 1));
    });

    for (final brightness in Brightness.values) {
      testWidgets('AUD-053: αναδίπλωση και κόκκινο πλαίσιο — '
          '${brightness.name}', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: const Scaffold(body: CustomCurrencyField()),
          ),
        );

        await tester.enterText(find.byType(TextFormField), '1.5');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();

        final decoration = tester
            .widget<InputDecorator>(find.byType(InputDecorator))
            .decoration;

        expect(decoration.helperText, MessagePolicy.invalidNumberFormat);
        expect(decoration.helperMaxLines, 10);
        expect(
          (decoration.enabledBorder! as OutlineInputBorder).borderSide.color,
          ColorsUI.getError(brightness),
        );

        await tester.pump(const Duration(seconds: 1));
      });
    }
  });
}