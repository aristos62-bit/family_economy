import 'package:material_ui/material_ui.dart';

import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/widgets/custom_currency_field.dart';

/// AUD-034: ενιαία ανάγνωση τιμών πετρελαίου.
double? parseOilPrice(String text) =>
    validateAmountInput(text, AmountFieldPolicy.pricePerLiter).valueOrNull;

double? parseOilLiters(String text) =>
    validateAmountInput(text, AmountFieldPolicy.liters).valueOrNull;

double? parseOilDimension(String text) =>
    validateAmountInput(text, AmountFieldPolicy.dimension).valueOrNull;

Widget buildNumberField({
  required String label,
  required TextEditingController controller,
  required IconData icon,
  required VoidCallback onEditingComplete,
  AmountFieldPolicy policy = AmountFieldPolicy.dimension,
}) {
  return CustomCurrencyField(
    controller: controller,
    label: label,
    compact: true,
    policy: policy,
    showCurrency: false,
    prefixIcon: icon,
    textInputAction: TextInputAction.done,
    onEditingComplete: () {
      onEditingComplete();
      final value = controller.text;
      AccessibilityService.announceLiveRegion(
        '$label: ${value.isEmpty ? 'κενό' : value}',
      );
    },
  );
}
