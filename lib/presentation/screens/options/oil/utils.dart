import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/data/user_doc_policy.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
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

/// E174: κοινή εμφάνιση late σφάλματος εγγραφής αγοράς (add/edit/delete).
///
/// Χρησιμοποιεί τον τοπικό messenger (π.χ. modal sheet) όταν είναι mounted,
/// αλλιώς τον root messenger. Το [action] μπαίνει στο `MessagePolicy.fromError`.
void showLateWriteError({
  required BuildContext context,
  required Object error,
  required String action,
  ScaffoldMessengerState? localMessenger,
  BuildContext? rootContext,
  ScaffoldMessengerState? rootMessenger,
}) {
  final denied =
      error is FirebaseException &&
      UserDocPolicy.writeErrorKind(error.code) == WriteErrorKind.denied;
  final text = denied
      ? MessagePolicy.writeDenied
      : MessagePolicy.fromError(error, action: action);
  if (localMessenger != null &&
      localMessenger.mounted &&
      context.mounted) {
    AppMessenger.error(context, text, messenger: localMessenger);
  } else if (rootContext != null &&
      rootContext.mounted &&
      rootMessenger != null &&
      rootMessenger.mounted) {
    AppMessenger.error(rootContext, text, messenger: rootMessenger);
  }
}
