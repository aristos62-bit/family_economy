// ============================================================
// FILE: purchase_edit_dialog_test.dart
// Path: test/unit/presentation/screens/options/oil/purchase_edit_dialog_test.dart
// Ρόλος: Widget tests του PurchaseEditDialog (E169/E177).
// ============================================================

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/presentation/screens/options/oil/purchase_edit_dialog.dart';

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
  final PurchaseEditSaveCallback onSaveEdit;
  final DateTime? initialDate;

  const _DialogHost({
    super.key,
    required this.onSaveEdit,
    this.initialDate,
  });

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
      builder: (_) => PurchaseEditDialog(
        docId: 'doc-1',
        initialDate: widget.initialDate ?? DateTime.utc(2026, 12, 5),
        initialPrice: 1.2345,
        initialLiters: 600,
        onSaveEdit: widget.onSaveEdit,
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
        child: ElevatedButton(
          onPressed: open,
          child: const Text('Άνοιγμα'),
        ),
      ),
    );
  }
}

Widget _host({
  required _FakeConnectivity connectivity,
  required PurchaseEditSaveCallback onSaveEdit,
  GlobalKey<_DialogHostState>? hostKey,
  DateTime? initialDate,
}) {
  return ChangeNotifierProvider<ConnectivityService>.value(
    value: connectivity,
    child: MaterialApp(
      home: _DialogHost(
        key: hostKey,
        onSaveEdit: onSaveEdit,
        initialDate: initialDate,
      ),
    ),
  );
}

Future<GlobalKey<_DialogHostState>> _openDialog(
  WidgetTester tester, {
  required _FakeConnectivity connectivity,
  required PurchaseEditSaveCallback onSaveEdit,
  DateTime? initialDate,
}) async {
  final key = GlobalKey<_DialogHostState>();
  await tester.pumpWidget(
    _host(
      connectivity: connectivity,
      onSaveEdit: onSaveEdit,
      hostKey: key,
      initialDate: initialDate,
    ),
  );
  await tester.tap(find.text('Άνοιγμα'));
  await tester.pumpAndSettle();
  expect(find.byType(PurchaseEditDialog), findsOneWidget);
  return key;
}

void main() {
  testWidgets('αρχικές τιμές και confirmed → pop με WriteOutcome', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final calls = <Map<String, Object?>>[];
    final key = await _openDialog(
      tester,
      connectivity: connectivity,
      onSaveEdit: ({
        required docId,
        required newDate,
        required newPrice,
        required newLiters,
      }) async {
        calls.add({
          'docId': docId,
          'newDate': newDate,
          'newPrice': newPrice,
          'newLiters': newLiters,
        });
        return WriteOutcome.confirmed;
      },
    );

    expect(find.text('1,2345'), findsOneWidget);
    expect(find.text('600'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '1,5');
    await tester.enterText(find.byType(TextFormField).at(1), '700');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Αποθήκευση'));
    await tester.pumpAndSettle();

    expect(calls, hasLength(1));
    expect(calls.single['docId'], 'doc-1');
    expect(calls.single['newPrice'], 1.5);
    expect(calls.single['newLiters'], 700.0);
    expect(find.byType(PurchaseEditDialog), findsNothing);
    expect(key.currentState!.finished, isTrue);
    expect(key.currentState!.result, WriteOutcome.confirmed);
  });

  testWidgets('invalid price/liters → inline σφάλματα, καμία κλήση callback', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    var calls = 0;
    await _openDialog(
      tester,
      connectivity: connectivity,
      onSaveEdit: ({
        required docId,
        required newDate,
        required newPrice,
        required newLiters,
      }) async {
        calls++;
        return WriteOutcome.confirmed;
      },
    );

    await tester.enterText(find.byType(TextFormField).at(0), '');
    await tester.enterText(find.byType(TextFormField).at(1), '');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Αποθήκευση'));
    await tester.pumpAndSettle();

    expect(calls, 0);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data ?? '').startsWith('Συμπληρώστε'),
      ),
      findsNWidgets(2),
    );
    expect(find.byType(PurchaseEditDialog), findsOneWidget);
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
      onSaveEdit: ({
        required docId,
        required newDate,
        required newPrice,
        required newLiters,
      }) async {
        calls++;
        return WriteOutcome.confirmed;
      },
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Αποθήκευση'));
    await tester.pumpAndSettle();

    expect(calls, 0);
    expect(
      find.text(MessagePolicy.offlineBlocked('αποθήκευση')),
      findsOneWidget,
    );
    expect(find.byType(PurchaseEditDialog), findsOneWidget);
  });

  testWidgets('κατά το saving: disabled πεδία/Άκυρο, spinner, PopScope, barrier', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final completer = Completer<WriteOutcome?>();
    final key = await _openDialog(
      tester,
      connectivity: connectivity,
      onSaveEdit: ({
        required docId,
        required newDate,
        required newPrice,
        required newLiters,
      }) => completer.future,
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Αποθήκευση'));
    await tester.pump();

    expect(find.text('Αποθήκευση...'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PurchaseEditDialog),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    final fields = tester.widgetList<TextFormField>(
      find.byType(TextFormField),
    );
    expect(fields.every((field) => field.enabled == false), isTrue);

    final cancelButton = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Άκυρο'),
    );
    expect(cancelButton.onPressed, isNull);

    final saveButton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Αποθήκευση...'),
    );
    expect(saveButton.onPressed, isNull);

    final popScope = tester.widget(
      find.byWidgetPredicate((widget) => widget is PopScope),
    );
    expect((popScope as PopScope).canPop, isFalse);

    // Το tap έξω από τον διάλογο δεν τον κλείνει.
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    expect(find.byType(PurchaseEditDialog), findsOneWidget);

    completer.complete(WriteOutcome.confirmed);
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseEditDialog), findsNothing);
    expect(key.currentState!.result, WriteOutcome.confirmed);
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
        onSaveEdit: ({
          required docId,
          required newDate,
          required newPrice,
          required newLiters,
        }) async => outcome,
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Αποθήκευση'));
      await tester.pumpAndSettle();
      expect(find.byType(PurchaseEditDialog), findsNothing);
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
      onSaveEdit: ({
        required docId,
        required newDate,
        required newPrice,
        required newLiters,
      }) async {
        calls++;
        return calls == 1 ? null : WriteOutcome.confirmed;
      },
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Αποθήκευση'));
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(
      find.text(MessagePolicy.actionError('αποθήκευσης αγοράς')),
      findsOneWidget,
    );
    expect(find.byType(PurchaseEditDialog), findsOneWidget);
    expect(find.text('Αποθήκευση'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Άκυρο'))
          .onPressed,
      isNotNull,
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Αποθήκευση'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byType(PurchaseEditDialog), findsNothing);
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
      onSaveEdit: ({
        required docId,
        required newDate,
        required newPrice,
        required newLiters,
      }) async {
        throw StateError('boom');
      },
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Αποθήκευση'));
    await tester.pumpAndSettle();

    expect(
      find.text(MessagePolicy.actionError('αποθήκευσης αγοράς')),
      findsOneWidget,
    );
    expect(find.byType(PurchaseEditDialog), findsOneWidget);
    expect(find.text('Αποθήκευση'), findsOneWidget);
  });

  testWidgets('date picker: μελλοντική αρχική ημερομηνία clamp στο lastDate', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    await _openDialog(
      tester,
      connectivity: connectivity,
      initialDate: DateTime(2099, 1, 2),
      onSaveEdit: ({
        required docId,
        required newDate,
        required newPrice,
        required newLiters,
      }) async => WriteOutcome.confirmed,
    );

    await tester.tap(find.text('02/01/2099'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);

    Navigator.of(tester.element(find.byType(DatePickerDialog))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseEditDialog), findsOneWidget);
  });
}
