// ============================================================
// FILE: dimensions_card_test.dart
// Path: test/unit/presentation/screens/options/oil/dimensions_card_test.dart
// Ρόλος: Behavior tests της δέσμευσης διαστάσεων πριν την αποθήκευση (AUD-038).
// ============================================================

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/presentation/screens/options/oil/dimensions_card.dart';
import 'package:family_economy/presentation/screens/options/oil/tank_type.dart';

class _Call {
  const _Call(this.type, this.d1, this.d2, this.d3);

  final TankType type;
  final double d1;
  final double d2;
  final double d3;
}

/// Μιμείται τη σελίδα: κρατά τύπο/διαστάσεις και επιστρέφει αποθηκευμένες
/// διαστάσεις όταν αλλάζει ο τύπος, όπως το `_onTankChanged`.
class _OilHarness extends StatefulWidget {
  const _OilHarness({
    required this.cardKey,
    required this.initialType,
    required this.initialDims,
    required this.calls,
    this.savedDims = const <TankType, List<double>>{},
  });

  final GlobalKey<DimensionsCardState> cardKey;
  final TankType initialType;
  final List<double> initialDims;
  final List<_Call> calls;
  final Map<TankType, List<double>> savedDims;

  @override
  State<_OilHarness> createState() => _OilHarnessState();
}

class _OilHarnessState extends State<_OilHarness> {
  late TankType _type;
  late double _d1;
  late double _d2;
  late double _d3;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _d1 = widget.initialDims[0];
    _d2 = widget.initialDims[1];
    _d3 = widget.initialDims[2];
  }

  void _onChanged(TankType newType, double d1, double d2, double d3) {
    widget.calls.add(_Call(newType, d1, d2, d3));
    setState(() {
      if (newType != _type) {
        final saved = widget.savedDims[newType];
        _type = newType;
        _d1 = saved?[0] ?? d1;
        _d2 = saved?[1] ?? d2;
        _d3 = saved?[2] ?? d3;
      } else {
        _d1 = d1;
        _d2 = d2;
        _d3 = d3;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              DimensionsCard(
                key: widget.cardKey,
                type: _type,
                dim1: _d1,
                dim2: _d2,
                dim3: _d3,
                onChanged: _onChanged,
              ),
              TextButton(
                onPressed: () => setState(() {}),
                child: const Text('rebuild'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _fieldText(WidgetTester tester, int index) => tester
    .widget<EditableText>(find.byType(EditableText).at(index))
    .controller
    .text;

Future<GlobalKey<DimensionsCardState>> _pumpCard(
  WidgetTester tester, {
  TankType type = TankType.rectangular,
  List<double> dims = const <double>[0, 0, 0],
  Map<TankType, List<double>> savedDims = const <TankType, List<double>>{},
  List<_Call>? calls,
}) async {
  final key = GlobalKey<DimensionsCardState>();
  await tester.pumpWidget(
    _OilHarness(
      cardKey: key,
      initialType: type,
      initialDims: dims,
      savedDims: savedDims,
      calls: calls ?? <_Call>[],
    ),
  );
  await tester.pump();
  return key;
}

void main() {
  group('DimensionsCard — AUD-038', () {
    testWidgets('1.5 → AmountInvalid, καμία κλήση onChanged, inline σφάλμα', (
      tester,
    ) async {
      final calls = <_Call>[];
      final key = await _pumpCard(tester, calls: calls);

      await tester.enterText(find.byType(TextFormField).first, '1.5');
      await tester.pump();

      final result = key.currentState!.commitPendingValues();
      await tester.pump();

      expect(result, isA<AmountInvalid>());
      expect(calls, isEmpty);
      expect(find.text(MessagePolicy.invalidNumberFormat), findsOneWidget);
    });

    testWidgets('1,5 → έγκυρο, μία κλήση onChanged με 1.5', (tester) async {
      final calls = <_Call>[];
      final key = await _pumpCard(tester, calls: calls);

      await tester.enterText(find.byType(TextFormField).first, '1,5');
      await tester.pump();

      final result = key.currentState!.commitPendingValues();
      await tester.pump();

      expect(result, isNull);
      expect(calls, hasLength(1));
      expect(calls.single.d1, 1.5);
      expect(find.text(MessagePolicy.invalidNumberFormat), findsNothing);
    });

    testWidgets('κενό πεδίο με αρχική τιμή 200 → δεσμεύεται ως 0', (
      tester,
    ) async {
      final calls = <_Call>[];
      final key = await _pumpCard(
        tester,
        dims: const <double>[200, 0, 0],
        calls: calls,
      );

      await tester.enterText(find.byType(TextFormField).first, '');
      await tester.pump();

      final result = key.currentState!.commitPendingValues();
      await tester.pump();

      expect(result, isNull);
      expect(calls, hasLength(1));
      expect(calls.single.d1, 0);
    });

    testWidgets('έγκυρο μη δεσμευμένο κείμενο επιβιώνει parent rebuild', (
      tester,
    ) async {
      await _pumpCard(tester);

      await tester.enterText(find.byType(TextFormField).first, '1,5');
      await tester.pump();

      await tester.tap(find.text('rebuild'));
      await tester.pump();

      expect(_fieldText(tester, 0), '1,5');
    });

    testWidgets('αλλαγή τύπου καθαρίζει κείμενο/σφάλματα και φορτώνει νέες '
        'διαστάσεις', (tester) async {
      final key = await _pumpCard(
        tester,
        dims: const <double>[10, 20, 30],
        savedDims: const <TankType, List<double>>{
          TankType.verticalCylinder: <double>[50, 100, 0],
        },
      );

      await tester.enterText(find.byType(TextFormField).first, '1.5');
      await tester.pump();
      key.currentState!.commitPendingValues();
      await tester.pump();
      expect(find.text(MessagePolicy.invalidNumberFormat), findsOneWidget);

      await tester.tap(find.text('Κατακόρυφη Κυλινδρική'));
      await tester.pumpAndSettle();

      expect(find.text(MessagePolicy.invalidNumberFormat), findsNothing);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(_fieldText(tester, 0), '50');
      expect(_fieldText(tester, 1), '100');
    });

    testWidgets('μη ορθογώνιος τύπος αγνοεί το κρυφό dim3', (tester) async {
      final calls = <_Call>[];
      final key = await _pumpCard(
        tester,
        type: TankType.verticalCylinder,
        dims: const <double>[50, 100, 30],
        calls: calls,
      );

      expect(find.byType(TextFormField), findsNWidgets(2));

      final result = key.currentState!.commitPendingValues();
      await tester.pump();

      expect(result, isNull);
      expect(calls, hasLength(1));
      expect(calls.single.type, TankType.verticalCylinder);
      expect(calls.single.d3, 0);
    });
  });
}
