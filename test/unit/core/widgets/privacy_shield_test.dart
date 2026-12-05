// ============================================================
// FILE: privacy_shield_test.dart
// Path: test/unit/core/widgets/privacy_shield_test.dart
// Ρόλος: Widget tests του καλύμματος ιδιωτικότητας (AUD-017).
// ============================================================

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/services/session_lock_service.dart';
import 'package:family_economy/core/widgets/privacy_shield.dart';

void main() {
  final service = SessionLockService.instance;

  setUp(() {
    service.detach();
    service.locked.value = false;
    service.obscured.value = false;
  });

  tearDown(() {
    service.detach();
    service.locked.value = false;
    service.obscured.value = false;
  });

  Widget buildApp({VoidCallback? onContentTap}) {
    return MaterialApp(
      home: PrivacyShield(
        child: Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: onContentTap,
              child: const Text('Περιεχόμενο'),
            ),
          ),
        ),
      ),
    );
  }

  group('PrivacyShield', () {
    testWidgets('ορατή: child αναλλοίωτο, χωρίς κάλυμμα', (tester) async {
      await tester.pumpWidget(buildApp());

      expect(find.text('Περιεχόμενο'), findsOneWidget);
      expect(find.text(PrivacyShield.title), findsNothing);
    });

    testWidgets('μη ορατή: κάλυμμα, χωρίς αλληλεπίδραση, χωρίς semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      service.obscured.value = true;

      await tester.pumpWidget(buildApp(onContentTap: () => taps++));
      await tester.pump();

      expect(find.text(PrivacyShield.title), findsOneWidget);
      expect(find.bySemanticsLabel('Περιεχόμενο'), findsNothing);

      await tester.tap(find.text('Περιεχόμενο'), warnIfMissed: false);
      await tester.pump();
      expect(taps, 0);

      handle.dispose();
    });

    testWidgets('επιστροφή: το κάλυμμα φεύγει', (tester) async {
      service.obscured.value = true;
      await tester.pumpWidget(buildApp());
      await tester.pump();
      expect(find.text(PrivacyShield.title), findsOneWidget);

      service.obscured.value = false;
      await tester.pump();
      expect(find.text(PrivacyShield.title), findsNothing);
      expect(find.text('Περιεχόμενο'), findsOneWidget);
    });
  });
}
