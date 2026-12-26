import 'package:material_ui/material_ui.dart';

import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/widgets/custom_currency_field.dart';

/// AUD-034: ενιαία ανάγνωση τιμών πετρελαίου.
double? parseOilPrice(String text) =>
    validateAmountInput(text, AmountFieldPolicy.pricePerLiter).valueOrNull;

double? parseOilLiters(String text) =>
    validateAmountInput(text, AmountFieldPolicy.liters).valueOrNull;

/// AUD-038: τριπλή κατάσταση διάστασης (κενό = έγκυρο μηδέν).
AmountParseResult validateOilDimension(String text) =>
    validateAmountInput(text, AmountFieldPolicy.dimension);

/// AUD-038: μήνυμα μόνο για [AmountInvalid]· `null` για έγκυρο/κενό.
String? oilDimensionError(AmountParseResult result) {
  if (result is! AmountInvalid) return null;
  return MessagePolicy.amountError(result, AmountFieldPolicy.dimension);
}

double? parseOilDimension(String text) =>
    validateOilDimension(text).valueOrNull;

Widget buildNumberField({
  required String label,
  required TextEditingController controller,
  required IconData icon,
  required VoidCallback onEditingComplete,
  AmountFieldPolicy policy = AmountFieldPolicy.dimension,
  String? externalErrorText,
  ValueChanged<AmountParseResult>? onResult,
  bool enabled = true,
}) {
  return CustomCurrencyField(
    controller: controller,
    label: label,
    compact: true,
    policy: policy,
    showCurrency: false,
    prefixIcon: icon,
    externalErrorText: externalErrorText,
    onResult: onResult,
    enabled: enabled,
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
