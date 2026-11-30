import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/services/session_lock_service.dart';
import 'package:family_economy/core/utils/app_lock_policy.dart';
import 'package:family_economy/core/widgets/lock_gate.dart';

void main() {
  final service = SessionLockService.instance;

  setUp(() {
    service.onSignOutRequested = null;
    service.setAuthenticatorForTest(null);
    service.detach();
    service.locked.value = false;
  });

  tearDown(() {
    service.onSignOutRequested = null;
    service.setAuthenticatorForTest(null);
    service.detach();
    service.locked.value = false;
  });

  Widget buildApp({int Function()? onContentTap}) {
    return MaterialApp(
      builder: (context, child) =>
          LockGate(child: child ?? const SizedBox.shrink()),
      home: Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: onContentTap,
            child: const Text('Περιεχόμενο'),
          ),
        ),
      ),
    );
  }

  group('LockGate', () {
    testWidgets('ξεκλείδωτο: δείχνει το περιεχόμενο χωρίς κλειδωμένη οθόνη', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());

      expect(find.text('Περιεχόμενο'), findsOneWidget);
      expect(find.text(AppLockPolicy.title), findsNothing);
      expect(find.text(AppLockPolicy.unlockLabel), findsNothing);
    });

    testWidgets('κλειδωμένο: δείχνει τίτλο, μήνυμα και ενέργειες', (
      tester,
    ) async {
      service.locked.value = true;
      await tester.pumpWidget(buildApp());

      expect(find.text(AppLockPolicy.title), findsOneWidget);
      expect(find.text(AppLockPolicy.message), findsOneWidget);
      expect(find.text(AppLockPolicy.unlockLabel), findsOneWidget);
      expect(find.text(AppLockPolicy.signOutLabel), findsOneWidget);
    });

    testWidgets('κλειδωμένο: το περιεχόμενο δεν πατιέται', (tester) async {
      var taps = 0;
      service.locked.value = true;
      await tester.pumpWidget(buildApp(onContentTap: () => taps++));

      await tester.tap(find.text('Περιεχόμενο'), warnIfMissed: false);
      await tester.pump();

      expect(taps, 0);
      expect(
        find.byWidgetPredicate((w) => w is IgnorePointer && w.ignoring),
        findsOneWidget,
      );
      expect(find.byType(ExcludeSemantics), findsWidgets);
    });

    testWidgets('επιτυχές ξεκλείδωμα αφαιρεί την κλειδωμένη οθόνη', (
      tester,
    ) async {
      service.setAuthenticatorForTest(
        ({required String reason}) async => true,
      );
      service.locked.value = true;
      await tester.pumpWidget(buildApp());

      await tester.tap(find.text(AppLockPolicy.unlockLabel));
      await tester.pumpAndSettle();

      expect(service.locked.value, isFalse);
      expect(find.text(AppLockPolicy.title), findsNothing);
      expect(find.text('Περιεχόμενο'), findsOneWidget);
    });

    testWidgets('αποτυχημένο ξεκλείδωμα κρατά lock και δείχνει μήνυμα', (
      tester,
    ) async {
      service.setAuthenticatorForTest(
        ({required String reason}) async => false,
      );
      service.locked.value = true;
      await tester.pumpWidget(buildApp());

      await tester.tap(find.text(AppLockPolicy.unlockLabel));
      await tester.pumpAndSettle();

      expect(service.locked.value, isTrue);
      expect(find.text(AppLockPolicy.failureMessage), findsOneWidget);
      expect(find.text(AppLockPolicy.title), findsOneWidget);
    });

    testWidgets('«Αποσύνδεση» καλεί το callback του composition root', (
      tester,
    ) async {
      var called = 0;
      service.onSignOutRequested = () async => called++;
      service.locked.value = true;
      await tester.pumpWidget(buildApp());

      await tester.tap(find.text(AppLockPolicy.signOutLabel));
      await tester.pumpAndSettle();

      expect(called, 1);
    });

    testWidgets('χωρίς overflow σε μικρή οθόνη με text scale 1.45', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.45;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      service.locked.value = true;
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(AppLockPolicy.title), findsOneWidget);
    });
  });
}
