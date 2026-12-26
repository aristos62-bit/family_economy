// ============================================================
// FILE: purchase_card_test.dart
// Path: test/unit/presentation/screens/options/oil/purchase_card_test.dart
// Ρόλος: Widget tests του PurchaseCard (E174/E180).
// - validation/offline/E180/κλείδωμα φόρμας/εκβάσεις/late rollback/
//   παλαιότερη αγορά.
// ============================================================

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/session/session.dart';
import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/presentation/screens/options/oil/purchase_card.dart';
import 'package:family_economy/presentation/screens/options/oil/purchase_writes.dart';
import 'package:family_economy/presentation/screens/options/oil/tank_calculations.dart';
import 'package:family_economy/presentation/screens/options/oil/tank_settings.dart';
import 'package:family_economy/presentation/screens/options/oil/tank_type.dart';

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

TankCalculator _calculator() => TankCalculator(
  type: TankType.rectangular,
  dim1: 100,
  dim2: 100,
  dim3: 100,
);

TankSettings _settings({
  double currentHeight = 20,
  double avgCostPerLiter = 1.2,
  double litersAtLastPurchase = 200,
  DateTime? lastPurchaseDate,
}) => TankSettings(
  type: TankType.rectangular,
  dim1: 100,
  dim2: 100,
  dim3: 100,
  currentHeight: currentHeight,
  lastOrderLiters: 0,
  pricePerLiter: 0,
  showFutureAsHeight: true,
  avgCostPerLiter: avgCostPerLiter,
  litersAtLastPurchase: litersAtLastPurchase,
  lastPurchaseDate: lastPurchaseDate,
);

PurchaseSaveResult _result({
  WriteOutcome outcome = WriteOutcome.confirmed,
  bool isOlder = false,
  double newHeight = 50,
  double avg = 1.3,
  double liters = 500,
  double previousHeight = 20,
}) => PurchaseSaveResult(
  outcome: outcome,
  isOlderPurchase: isOlder,
  newHeight: newHeight,
  newAvgCostPerLiter: avg,
  newLitersAtLastPurchase: liters,
  previousHeight: previousHeight,
);

class _Harness {
  final savedHeights = <double>[];
  final reverted = <List<double>>[];
  int calls = 0;

  Future<PurchaseSaveResult?> Function({
    required String userId,
    required DateTime purchaseDate,
    required double pricePerLiter,
    required double liters,
    required double existingPrice,
    required void Function(Object error) onLateError,
  })
  handler(
    Future<PurchaseSaveResult?> Function({
      required DateTime purchaseDate,
      required double pricePerLiter,
      required double liters,
      required double existingPrice,
      required void Function(Object error) onLateError,
    })
    fn,
  ) {
    return ({
      required String userId,
      required DateTime purchaseDate,
      required double pricePerLiter,
      required double liters,
      required double existingPrice,
      required void Function(Object error) onLateError,
    }) async {
      calls++;
      return fn(
        purchaseDate: purchaseDate,
        pricePerLiter: pricePerLiter,
        liters: liters,
        existingPrice: existingPrice,
        onLateError: onLateError,
      );
    };
  }
}

Future<void> _pumpCard(
  WidgetTester tester, {
  required _FakeConnectivity connectivity,
  required TankSettings settings,
  required SavePurchaseCallback onSavePurchase,
  required _Harness harness,
}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<ConnectivityService>.value(
      value: connectivity,
      child: SessionScope(
        session: const Session(userId: 'u1', defaultCurrency: 'EUR'),
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(0.5),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PurchaseCard(
                settings: settings,
                calculator: _calculator(),
                onPurchaseSaved: harness.savedHeights.add,
                onPurchaseReverted: (previous, applied) =>
                    harness.reverted.add([previous, applied]),
                onSavePurchase: onSavePurchase,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _fillAndTapSave(
  WidgetTester tester, {
  String price = '1,5',
  String liters = '300',
  String? existingPrice,
}) async {
  final fields = find.byType(TextFormField);
  if (existingPrice != null) {
    await tester.enterText(fields.at(0), existingPrice);
    await tester.enterText(fields.at(1), price);
    await tester.enterText(fields.at(2), liters);
  } else {
    final count = fields.evaluate().length;
    if (count == 3) {
      await tester.enterText(fields.at(1), price);
      await tester.enterText(fields.at(2), liters);
    } else {
      await tester.enterText(fields.at(0), price);
      await tester.enterText(fields.at(1), liters);
    }
  }
  final button = find.byType(ElevatedButton);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump(const Duration(milliseconds: 1));
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('μη έγκυρα πεδία → warning, καμία κλήση', (tester) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    await _pumpCard(
      tester,
      connectivity: connectivity,
      settings: _settings(),
      harness: harness,
      onSavePurchase: harness.handler(
        ({
          required purchaseDate,
          required pricePerLiter,
          required liters,
          required existingPrice,
          required onLateError,
        }) async => _result(),
      ),
    );

    final button = find.byType(ElevatedButton);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    await tester.pump();

    expect(harness.calls, 0);
    expect(
      find.text('Συμπληρώστε έγκυρη τιμή ανά λίτρο και λίτρα αγοράς.'),
      findsOneWidget,
    );
  });

  testWidgets('E180: κενή τιμή υπάρχοντος αποθέματος → warning, καμία κλήση', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    await _pumpCard(
      tester,
      connectivity: connectivity,
      settings: _settings(avgCostPerLiter: 0),
      harness: harness,
      onSavePurchase: harness.handler(
        ({
          required purchaseDate,
          required pricePerLiter,
          required liters,
          required existingPrice,
          required onLateError,
        }) async => _result(),
      ),
    );

    expect(
      find.text('Τιμή υπάρχοντος αποθέματος (€/λίτρο)'),
      findsOneWidget,
    );
    await _fillAndTapSave(tester, price: '1,5', liters: '300', existingPrice: '');

    expect(harness.calls, 0);
    expect(
      find.text('Συμπληρώστε έγκυρη τιμή για το υπάρχον απόθεμα.'),
      findsOneWidget,
    );
    expect(find.text('Αποθήκευση...'), findsNothing);
  });

  testWidgets('offline → κουμπί disabled, καμία κλήση', (tester) async {
    final connectivity = _FakeConnectivity(isOffline: true);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    await _pumpCard(
      tester,
      connectivity: connectivity,
      settings: _settings(),
      harness: harness,
      onSavePurchase: harness.handler(
        ({
          required purchaseDate,
          required pricePerLiter,
          required liters,
          required existingPrice,
          required onLateError,
        }) async => _result(),
      ),
    );

    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);
    expect(harness.calls, 0);
  });

  testWidgets('confirmed → onPurchaseSaved, καθαρισμός πεδίων, μήνυμα', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    double? receivedPrice;
    double? receivedLiters;
    await _pumpCard(
      tester,
      connectivity: connectivity,
      settings: _settings(),
      harness: harness,
      onSavePurchase: harness.handler(
        ({
          required purchaseDate,
          required pricePerLiter,
          required liters,
          required existingPrice,
          required onLateError,
        }) async {
          receivedPrice = pricePerLiter;
          receivedLiters = liters;
          return _result(previousHeight: 20);
        },
      ),
    );

    await _fillAndTapSave(tester, price: '1,5', liters: '300');
    await tester.pumpAndSettle();

    expect(harness.calls, 1);
    expect(receivedPrice, 1.5);
    expect(receivedLiters, 300);
    expect(harness.savedHeights, [50]);
    expect(find.text('Αποθήκευση...'), findsNothing);
    final fields = tester.widgetList<TextFormField>(
      find.byType(TextFormField),
    );
    expect(fields.every((field) => field.controller?.text.isEmpty ?? true), isTrue);
    expect(
      find.textContaining('Αγορά καταχωρήθηκε!'),
      findsOneWidget,
    );
  });

  testWidgets('denied → κρατά πεδία, μήνυμα άρνησης', (tester) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    await _pumpCard(
      tester,
      connectivity: connectivity,
      settings: _settings(),
      harness: harness,
      onSavePurchase: harness.handler(
        ({
          required purchaseDate,
          required pricePerLiter,
          required liters,
          required existingPrice,
          required onLateError,
        }) async => _result(outcome: WriteOutcome.denied),
      ),
    );

    await _fillAndTapSave(tester, price: '1,5', liters: '300');
    await tester.pumpAndSettle();

    expect(harness.calls, 1);
    expect(harness.savedHeights, isEmpty);
    expect(find.text(MessagePolicy.writeDenied), findsOneWidget);
    final fields = tester.widgetList<TextFormField>(
      find.byType(TextFormField),
    );
    expect(fields.any((field) => (field.controller?.text ?? '').isNotEmpty), isTrue);
    expect(find.text('Καταχώρηση Αγοράς'), findsOneWidget);
  });

  testWidgets('null αποτέλεσμα → actionError, κρατά πεδία και ξαναενεργοποιεί', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    await _pumpCard(
      tester,
      connectivity: connectivity,
      settings: _settings(),
      harness: harness,
      onSavePurchase: harness.handler(
        ({
          required purchaseDate,
          required pricePerLiter,
          required liters,
          required existingPrice,
          required onLateError,
        }) async => null,
      ),
    );

    await _fillAndTapSave(tester, price: '1,5', liters: '300');
    await tester.pumpAndSettle();

    expect(harness.calls, 1);
    expect(
      find.text(MessagePolicy.actionError('καταχώρησης αγοράς')),
      findsOneWidget,
    );
    expect(find.text('Καταχώρηση Αγοράς'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('κατά το saving: πεδία/ημερομηνία/κουμπί κλειδωμένα + spinner', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    final completer = Completer<PurchaseSaveResult?>();
    await _pumpCard(
      tester,
      connectivity: connectivity,
      settings: _settings(),
      harness: harness,
      onSavePurchase: harness.handler(
        ({
          required purchaseDate,
          required pricePerLiter,
          required liters,
          required existingPrice,
          required onLateError,
        }) => completer.future,
      ),
    );

    await _fillAndTapSave(tester, price: '1,5', liters: '300');

    expect(find.text('Αποθήκευση...'), findsOneWidget);
    final fields = tester.widgetList<TextFormField>(
      find.byType(TextFormField),
    );
    expect(fields.every((field) => field.enabled == false), isTrue);
    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Αποθήκευση...'),
    );
    expect(button.onPressed, isNull);
    // Το InkWell της ημερομηνίας είναι κλειδωμένο.
    final dateInkWells = tester
        .widgetList<InkWell>(find.byType(InkWell))
        .where((w) => w.onTap != null);
    expect(dateInkWells, isEmpty);

    completer.complete(_result());
    await tester.pumpAndSettle();
    expect(harness.savedHeights, [50]);
  });

  testWidgets('διπλό γρήγορο πάτημα → μία μόνο κλήση callback', (tester) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    final completer = Completer<PurchaseSaveResult?>();
    await _pumpCard(
      tester,
      connectivity: connectivity,
      settings: _settings(),
      harness: harness,
      onSavePurchase: harness.handler(
        ({
          required purchaseDate,
          required pricePerLiter,
          required liters,
          required existingPrice,
          required onLateError,
        }) => completer.future,
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '1,5');
    await tester.enterText(fields.at(1), '300');
    final button = find.byType(ElevatedButton);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    await tester.pump();

    expect(harness.calls, 1);
    completer.complete(_result());
    await tester.pumpAndSettle();
    expect(harness.savedHeights, [50]);
  });

  testWidgets('queued + late error → rollback στάθμης και μήνυμα', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    void Function(Object error)? capturedLate;
    await _pumpCard(
      tester,
      connectivity: connectivity,
      settings: _settings(),
      harness: harness,
      onSavePurchase: harness.handler(
        ({
          required purchaseDate,
          required pricePerLiter,
          required liters,
          required existingPrice,
          required onLateError,
        }) async {
          capturedLate = onLateError;
          return _result(outcome: WriteOutcome.queued, previousHeight: 20);
        },
      ),
    );

    await _fillAndTapSave(tester, price: '1,5', liters: '300');
    await tester.pumpAndSettle();

    expect(harness.savedHeights, [50]);
    expect(capturedLate, isNotNull);

    capturedLate!(StateError('late'));
    await tester.pumpAndSettle();
    expect(harness.reverted, [
      [20, 50],
    ]);
  });

  testWidgets('παλαιότερη αγορά → σημείωση, χωρίς πεδίο παλιάς τιμής/προεπισκόπηση', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    // lastPurchaseDate στο μέλλον → η σημερινή ημερομηνία είναι παλαιότερη ημέρα.
    final settings = _settings(
      avgCostPerLiter: 0,
      lastPurchaseDate: DateTime.now().add(const Duration(days: 2)),
    );
    await _pumpCard(
      tester,
      connectivity: connectivity,
      settings: settings,
      harness: harness,
      onSavePurchase: harness.handler(
        ({
          required purchaseDate,
          required pricePerLiter,
          required liters,
          required existingPrice,
          required onLateError,
        }) async {
          expect(existingPrice, 0);
          return _result(isOlder: true, avg: 1.4);
        },
      ),
    );

    expect(
      find.text('Τιμή υπάρχοντος αποθέματος (€/λίτρο)'),
      findsNothing,
    );
    final fields = find.byType(TextFormField);
    expect(fields.evaluate().length, 2);
    await tester.enterText(fields.at(0), '1,5');
    await tester.enterText(fields.at(1), '300');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(
      find.text('Καταχωρείται μόνο στο ιστορικό, η στάθμη δεν αλλάζει.'),
      findsOneWidget,
    );
    expect(find.text('Νέα ποσότητα:'), findsNothing);

    final button = find.byType(ElevatedButton);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(harness.savedHeights, isEmpty);
    expect(
      find.textContaining('Η αγορά καταχωρήθηκε στο ιστορικό.'),
      findsOneWidget,
    );
  });

  testWidgets('E181: αφαίρεση κάρτας πριν το late error → μήνυμα στον root messenger', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(isOffline: false);
    addTearDown(connectivity.dispose);
    final harness = _Harness();
    void Function(Object error)? capturedLate;
    final showCard = ValueNotifier<bool>(true);
    addTearDown(showCard.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ConnectivityService>.value(
        value: connectivity,
        child: SessionScope(
          session: const Session(userId: 'u1', defaultCurrency: 'EUR'),
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(0.5),
              ),
              child: child!,
            ),
            home: ValueListenableBuilder<bool>(
              valueListenable: showCard,
              builder: (context, show, _) {
                if (!show) {
                  return const Scaffold(
                    body: Center(child: Text('Άλλη σελίδα')),
                  );
                }
                return Scaffold(
                  body: SingleChildScrollView(
                    child: PurchaseCard(
                      settings: _settings(),
                      calculator: _calculator(),
                      onPurchaseSaved: harness.savedHeights.add,
                      onPurchaseReverted: (previous, applied) =>
                          harness.reverted.add([previous, applied]),
                      onSavePurchase: harness.handler(
                        ({
                          required purchaseDate,
                          required pricePerLiter,
                          required liters,
                          required existingPrice,
                          required onLateError,
                        }) async {
                          capturedLate = onLateError;
                          return _result(
                            outcome: WriteOutcome.queued,
                            previousHeight: 20,
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _fillAndTapSave(tester, price: '1,5', liters: '300');
    await tester.pumpAndSettle();

    expect(harness.savedHeights, [50]);
    expect(capturedLate, isNotNull);

    // Ο χρήστης φεύγει από τη σελίδα πριν έρθει το late σφάλμα.
    showCard.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseCard), findsNothing);
    expect(find.text('Άλλη σελίδα'), findsOneWidget);

    // Να λήξει το SnackBar του queued outcome πριν το late error.
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();

    capturedLate!(StateError('late'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(harness.reverted, [
      [20, 50],
    ]);
    expect(
      find.text(MessagePolicy.actionError('καταχώρησης αγοράς')),
      findsOneWidget,
    );
  });
}
