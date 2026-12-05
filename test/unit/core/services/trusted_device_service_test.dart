// ============================================================
// FILE: trusted_device_service_test.dart
// Path: test/unit/core/services/trusted_device_service_test.dart
// Ρόλος: Tests μνήμης συσκευής για το βιομετρικό fallback (AUD-009).
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_economy/core/services/trusted_device_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  TrustedDeviceService buildService({
    TrustedDevicePrefsLoader? prefsLoader,
  }) => TrustedDeviceService(
    prefsLoader: prefsLoader ?? SharedPreferences.getInstance,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('TrustedDeviceService', () {
    test('χωρίς σημάδι → όχι έμπιστη', () async {
      expect(await buildService().isTrusted('user-1'), isFalse);
    });

    test('markTrusted → isTrusted και τιμή ISO-8601 UTC', () async {
      final service = buildService();
      await service.markTrusted('user-1');

      expect(await service.isTrusted('user-1'), isTrue);

      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(TrustedDeviceService.keyFor('user-1'));
      expect(value, isNotNull);
      final parsed = DateTime.tryParse(value!);
      expect(parsed, isNotNull);
      expect(parsed!.isUtc, isTrue);
    });

    test('το σημάδι είναι ανά χρήστη', () async {
      final service = buildService();
      await service.markTrusted('user-1');

      expect(await service.isTrusted('user-1'), isTrue);
      expect(await service.isTrusted('user-2'), isFalse);
    });

    test('clear αφαιρεί μόνο το σημάδι του χρήστη', () async {
      final service = buildService();
      await service.markTrusted('user-1');
      await service.markTrusted('user-2');

      await service.clear('user-1');

      expect(await service.isTrusted('user-1'), isFalse);
      expect(await service.isTrusted('user-2'), isTrue);
    });

    test('κενό uid → false χωρίς ενέργεια', () async {
      final service = buildService();
      await service.markTrusted('  ');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
      expect(await service.isTrusted(''), isFalse);
    });

    test('αποτυχία prefs δεν πετάει', () async {
      final service = buildService(
        prefsLoader: () async => throw StateError('prefs'),
      );

      await expectLater(service.markTrusted('user-1'), completes);
      await expectLater(service.clear('user-1'), completes);
      expect(await service.isTrusted('user-1'), isFalse);
    });

    test('υπέρβαση 2s → false (fail-closed)', () async {
      final service = buildService(
        prefsLoader: () => Future<SharedPreferences>.delayed(
          const Duration(seconds: 3),
          SharedPreferences.getInstance,
        ),
      );

      expect(await service.isTrusted('user-1'), isFalse);
    });
  });
}
