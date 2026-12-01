import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/biometric_settings_policy.dart';

void main() {
  bool requiresAuth({
    bool fromEnabled = true,
    String fromMode = BiometricSettingsPolicy.modeAlways,
    bool toEnabled = true,
    String toMode = BiometricSettingsPolicy.modeAlways,
  }) => BiometricSettingsPolicy.requiresAuthentication(
    fromEnabled: fromEnabled,
    fromMode: fromMode,
    toEnabled: toEnabled,
    toMode: toMode,
  );

  group('BiometricSettingsPolicy.requiresAuthentication', () {
    test('απαιτεί επιβεβαίωση όταν απενεργοποιείς', () {
      expect(requiresAuth(toEnabled: false), isTrue);
    });

    test('απαιτεί επιβεβαίωση και από on_demand όταν απενεργοποιείς', () {
      expect(
        requiresAuth(
          fromMode: BiometricSettingsPolicy.modeOnDemand,
          toEnabled: false,
        ),
        isTrue,
      );
    });

    test('απαιτεί επιβεβαίωση για always → on_demand', () {
      expect(
        requiresAuth(toMode: BiometricSettingsPolicy.modeOnDemand),
        isTrue,
      );
    });

    test('δεν απαιτεί για on_demand → always (ενίσχυση)', () {
      expect(
        requiresAuth(
          fromMode: BiometricSettingsPolicy.modeOnDemand,
          toMode: BiometricSettingsPolicy.modeAlways,
        ),
        isFalse,
      );
    });

    test('δεν απαιτεί όταν δεν αλλάζει τίποτα', () {
      expect(requiresAuth(), isFalse);
      expect(
        requiresAuth(
          fromMode: BiometricSettingsPolicy.modeOnDemand,
          toMode: BiometricSettingsPolicy.modeOnDemand,
        ),
        isFalse,
      );
    });

    test('δεν απαιτεί για ενεργοποίηση (το switch ζητά ήδη)', () {
      expect(requiresAuth(fromEnabled: false), isFalse);
    });

    test('δεν απαιτεί αλλαγή mode όταν είναι ανενεργά', () {
      expect(
        requiresAuth(
          fromEnabled: false,
          toEnabled: false,
          toMode: BiometricSettingsPolicy.modeOnDemand,
        ),
        isFalse,
      );
    });

    test('άγνωστο mode δεν θεωρείται always', () {
      expect(
        requiresAuth(
          fromMode: 'never',
          toMode: BiometricSettingsPolicy.modeOnDemand,
        ),
        isFalse,
      );
    });
  });
}
