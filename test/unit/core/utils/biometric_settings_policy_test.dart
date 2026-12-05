import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/biometric_settings_policy.dart';

void main() {
  bool requiresAuth({
    bool fromEnabled = true,
    bool toEnabled = true,
  }) => BiometricSettingsPolicy.requiresAuthentication(
    fromEnabled: fromEnabled,
    toEnabled: toEnabled,
  );

  group('BiometricSettingsPolicy.requiresAuthentication', () {
    test('απαιτεί επιβεβαίωση όταν απενεργοποιείς', () {
      expect(requiresAuth(toEnabled: false), isTrue);
    });

    test('δεν απαιτεί όταν δεν αλλάζει τίποτα', () {
      expect(requiresAuth(), isFalse);
    });

    test('δεν απαιτεί για ενεργοποίηση (το switch ζητά ήδη)', () {
      expect(requiresAuth(fromEnabled: false), isFalse);
    });

    test('δεν απαιτεί όταν ήταν και παραμένει ανενεργό', () {
      expect(requiresAuth(fromEnabled: false, toEnabled: false), isFalse);
    });
  });
}
