// ============================================================
// FILE: purchase_delete_dialog_test.dart
// Path: test/unit/presentation/screens/options/oil/purchase_delete_dialog_test.dart
// Ρόλος: Widget tests του PurchaseDeleteDialog (E173).
// ============================================================

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/presentation/screens/options/oil/purchase_delete_dialog.dart';

class _FakeConnectivity extends ChangeNotifier implements ConnectivityService {
  _FakeConnectivity({required this.isOffline});

  @override
  final bool isOffline;

  @override
  bool get isOnline => !isOffline;

  @override
  bool get isInitialized => true;

  @override
  bool get isConfirmedOffline => isOffline;

  @override
  void Function()? onConfirmedOnline;
}

class _DialogHost extends StatefulWidget {
  final PurchaseDeleteCallback onDelete;

  const _DialogHost({super.key, required this.onDelete});

  @override
  State<_DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<_DialogHost> {
  WriteOutcome? result;
  bool finished = false;

  Future<void> open() async {
    final outcome = await showDialog<WriteOutcome?>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PurchaseDeleteDialog(
        docId: 'doc-1',
        date: DateTime(2026, 12, 5),
        onDelete: widget.onDelete,
      ),
    );
    if (!mounted) return;
    setState(() {
      result = outcome;
      finished = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(onPressed: open, child: const Text('Άνοιγμα')),
      ),
    );
  }
}

Widget _host({
  required _FakeConnectivity connectivity,
  required PurchaseDeleteCallback onDelete,
  GlobalKey<_DialogHostState>? hostKey,
}) {
  return ChangeNotifierProvider<ConnectivityService>.value(
    value: connectivity,
    child: MaterialApp(
      home: _DialogHost(key: hostKey, onDelete: onDelete),
    ),
  );
}

Future<GlobalKey<_DialogHostState>> _openDialog(
  WidgetTester tester, {
  required _FakeConnectivity connectivity,
  required PurchaseDeleteCallback onDelete,
}) async {
  final key = GlobalKey<_DialogHostState>();
  await tester.pumpWidget(
    _host(connectivity: connectivity, onDelete: onDelete, hostKey: key),
  );
  await tester.tap(find.text('Άνοιγμα'));
  await tester.pumpAndSettle();
  expect(find.byType(PurchaseDeleteDialog), findsOneWidget);
  return key;
}

void main() {
  testWidgets('κείμενο επιβεβαίωσης και confirmed → pop με WriteOutcome', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final calls = <String>[];
    final key = await _openDialog(
      tester,
      connectivity: connectivity,
      onDelete: ({required docId}) async {
        calls.add(docId);
        return WriteOutcome.confirmed;
      },
    );

    expect(
      find.text(
        'Διαγραφή αγοράς της 05/12/2026;\n\n'
        'Το μέσο κόστος θα επανυπολογιστεί αυτόματα.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Διαγραφή'));
    await tester.pumpAndSettle();

    expect(calls, ['doc-1']);
    expect(find.byType(PurchaseDeleteDialog), findsNothing);
    expect(key.currentState!.finished, isTrue);
    expect(key.currentState!.result, WriteOutcome.confirmed);
  });

  testWidgets('offline guard → inline offlineBlocked, καμία κλήση callback', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: true);
    addTearDown(connectivity.dispose);
    var calls = 0;
    await _openDialog(
      tester,
      connectivity: connectivity,
      onDelete: ({required docId}) async {
        calls++;
        return WriteOutcome.confirmed;
      },
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Διαγραφή'));
    await tester.pumpAndSettle();

    expect(calls, 0);
    expect(find.text(MessagePolicy.offlineBlocked('διαγραφή')), findsOneWidget);
    expect(find.byType(PurchaseDeleteDialog), findsOneWidget);
  });

  testWidgets('κατά το deleting: disabled κουμπιά, spinner, PopScope, barrier', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final completer = Completer<WriteOutcome?>();
    final key = await _openDialog(
      tester,
      connectivity: connectivity,
      onDelete: ({required docId}) => completer.future,
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Διαγραφή'));
    await tester.pump();

    expect(find.text('Διαγραφή...'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PurchaseDeleteDialog),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    final cancelButton = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Άκυρο'),
    );
    expect(cancelButton.onPressed, isNull);
    final deleteButton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Διαγραφή...'),
    );
    expect(deleteButton.onPressed, isNull);
    final popScope = tester.widget(
      find.byWidgetPredicate((widget) => widget is PopScope),
    );
    expect((popScope as PopScope).canPop, isFalse);

    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    expect(find.byType(PurchaseDeleteDialog), findsOneWidget);

    completer.complete(WriteOutcome.queued);
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseDeleteDialog), findsNothing);
    expect(key.currentState!.result, WriteOutcome.queued);
  });

  testWidgets('διπλό γρήγορο πάτημα → μία μόνο κλήση callback', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    var calls = 0;
    final completer = Completer<WriteOutcome?>();
    await _openDialog(
      tester,
      connectivity: connectivity,
      onDelete: ({required docId}) {
        calls++;
        return completer.future;
      },
    );

    final button = find.widgetWithText(ElevatedButton, 'Διαγραφή');
    await tester.tap(button);
    await tester.tap(button);
    await tester.pump();

    expect(calls, 1);
    completer.complete(WriteOutcome.confirmed);
    await tester.pumpAndSettle();
  });

  testWidgets('όλες οι εκβάσεις κάνουν pop με το ίδιο WriteOutcome', (
    tester,
  ) async {
    for (final outcome in WriteOutcome.values) {
      final connectivity = _FakeConnectivity(isOffline: false);
      addTearDown(connectivity.dispose);
      final key = await _openDialog(
        tester,
        connectivity: connectivity,
        onDelete: ({required docId}) async => outcome,
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Διαγραφή'));
      await tester.pumpAndSettle();
      expect(find.byType(PurchaseDeleteDialog), findsNothing);
      expect(key.currentState!.result, outcome, reason: outcome.name);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('null (δεν στάλθηκε) μένει ανοιχτός με inline μήνυμα και retry', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    var calls = 0;
    final key = await _openDialog(
      tester,
      connectivity: connectivity,
      onDelete: ({required docId}) async {
        calls++;
        return calls == 1 ? null : WriteOutcome.confirmed;
      },
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Διαγραφή'));
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(
      find.text(MessagePolicy.actionError('διαγραφής αγοράς')),
      findsOneWidget,
    );
    expect(find.byType(PurchaseDeleteDialog), findsOneWidget);
    expect(find.text('Διαγραφή'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Άκυρο'))
          .onPressed,
      isNotNull,
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Διαγραφή'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byType(PurchaseDeleteDialog), findsNothing);
    expect(key.currentState!.result, WriteOutcome.confirmed);
  });

  testWidgets('εξαίρεση callback → inline actionError, μένει ανοιχτός', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    await _openDialog(
      tester,
      connectivity: connectivity,
      onDelete: ({required docId}) async {
        throw StateError('boom');
      },
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Διαγραφή'));
    await tester.pumpAndSettle();

    expect(
      find.text(MessagePolicy.actionError('διαγραφής αγοράς')),
      findsOneWidget,
    );
    expect(find.byType(PurchaseDeleteDialog), findsOneWidget);
    expect(find.text('Διαγραφή'), findsOneWidget);
  });
}
