// ============================================================
// FILE: offline_appbar_chip_test.dart
// Path: test/unit/core/widgets/offline_appbar_chip_test.dart
// Ρόλος: E147 — offline chip με tokens + contrast (light/dark).
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/widgets/offline_appbar_chip.dart';

class _FakeConnectivity extends ChangeNotifier implements ConnectivityService {
  _FakeConnectivity({required this.isInitialized, required this.isOffline});

  @override
  final bool isInitialized;

  @override
  final bool isOffline;

  @override
  bool get isOnline => !isOffline;

  @override
  bool get isConfirmedOffline => isInitialized && isOffline;

  @override
  void Function()? onConfirmedOnline;
}

Widget _host(Brightness brightness, ConnectivityService connectivity) {
  return ChangeNotifierProvider<ConnectivityService>.value(
    value: connectivity,
    child: MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Scaffold(appBar: AppBar(actions: const [OfflineAppBarChip()])),
    ),
  );
}

void main() {
  testWidgets('E147: offline chip tokens + contrast light/dark', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      final connectivity = _FakeConnectivity(
        isInitialized: true,
        isOffline: true,
      );
      addTearDown(connectivity.dispose);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(_host(brightness, connectivity));
      await tester.pumpAndSettle();

      final chip = find.byType(OfflineAppBarChip);
      expect(chip, findsOneWidget);

      final container = tester.widget<Container>(
        find.descendant(of: chip, matching: find.byType(Container)),
      );
      final decoration = container.decoration! as BoxDecoration;
      final bg = ColorsUI.getOnPrimary(brightness);
      expect(decoration.color, bg);
      final border = decoration.border! as Border;
      expect(border.top.color, ColorsUI.getPrimary(brightness));

      final icon = tester.widget<Icon>(
        find.descendant(of: chip, matching: find.byType(Icon)),
      );
      expect(icon.color, ColorsUI.getWarning(brightness));
      expect(
        ColorsUI.contrastRatio(icon.color!, bg),
        greaterThanOrEqualTo(3.0),
        reason: 'icon vs chip background ($brightness)',
      );

      final text = tester.widget<Text>(
        find.descendant(of: chip, matching: find.text('OFFLINE')),
      );
      expect(text.style?.color, ColorsUI.getPrimary(brightness));
      expect(
        ColorsUI.contrastRatio(text.style!.color!, bg),
        greaterThanOrEqualTo(ColorsUI.minContrastRatio),
        reason: 'text vs chip background ($brightness)',
      );

      // Διάκριση pill έναντι της AppBar μέσω του border primary.
      expect(
        ColorsUI.contrastRatio(
          border.top.color,
          ColorsUI.getBackground(brightness),
        ),
        greaterThanOrEqualTo(3.0),
        reason: 'border vs appbar background ($brightness)',
      );
    }
  });

  testWidgets('E147: κρύβεται όταν online ή μη αρχικοποιημένο', (tester) async {
    final online = _FakeConnectivity(isInitialized: true, isOffline: false);
    addTearDown(online.dispose);
    await tester.pumpWidget(_host(Brightness.light, online));
    expect(find.text('OFFLINE'), findsNothing);

    final init = _FakeConnectivity(isInitialized: false, isOffline: true);
    addTearDown(init.dispose);
    await tester.pumpWidget(_host(Brightness.light, init));
    expect(find.text('OFFLINE'), findsNothing);
  });
}
