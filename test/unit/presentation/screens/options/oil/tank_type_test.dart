// ============================================================
// FILE: tank_type_test.dart
// Path: test/unit/presentation/screens/options/oil/tank_type_test.dart
// Ρόλος: AUD-026 — σταθερό wire format για τον τύπο δεξαμενής.
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/presentation/screens/options/oil/tank_settings.dart';
import 'package:family_economy/presentation/screens/options/oil/tank_type.dart';

TankSettings _settings({
  TankType type = TankType.verticalCylinder,
  double dim1 = 100,
  double dim2 = 150,
  double dim3 = 0,
  Map<String, List<double>> dimensionsByType = const {},
}) {
  return TankSettings(
    type: type,
    dim1: dim1,
    dim2: dim2,
    dim3: dim3,
    currentHeight: 50,
    lastOrderLiters: 0,
    pricePerLiter: 1.2,
    showFutureAsHeight: true,
    avgCostPerLiter: 0,
    litersAtLastPurchase: 0,
    dimensionsByType: dimensionsByType,
  );
}

Map<String, List<double>> _saveCurrentDimensions(TankSettings settings) {
  // Ίδια πράξη με το _saveSettings του oil_page.
  final updatedMap = Map<String, List<double>>.from(
    settings.dimensionsByType,
  );
  updatedMap[tankTypeToStorage(settings.type)] = [
    settings.dim1,
    settings.dim2,
    settings.dim3,
  ];
  return updatedMap;
}

Map<String, List<double>> _changeType(
  TankSettings settings,
  TankType newType,
) {
  // Ίδια πράξη με το πρώτο σκέλος του _onTankChanged.
  final newDimensionsByType = Map<String, List<double>>.from(
    settings.dimensionsByType,
  );
  newDimensionsByType[tankTypeToStorage(settings.type)] = [
    settings.dim1,
    settings.dim2,
    settings.dim3,
  ];
  return newDimensionsByType;
}

Map<String, List<double>> _updateSameType(
  TankSettings settings,
  double dim1,
  double dim2,
  double dim3,
) {
  // Ίδια πράξη με το δεύτερο σκέλος του _onTankChanged.
  final newDimensionsByType = Map<String, List<double>>.from(
    settings.dimensionsByType,
  );
  newDimensionsByType[tankTypeToStorage(settings.type)] = [dim1, dim2, dim3];
  return newDimensionsByType;
}

bool _hasOnlyWireKeys(Map<String, List<double>> map) {
  const allowed = <String>{
    tankTypeRectangular,
    tankTypeVerticalCylinder,
    tankTypeHorizontalCylinder,
  };
  return map.keys.every(allowed.contains);
}

void main() {
  group('tankTypeToStorage / tankTypeFromStorage', () {
    test('round-trip και για τους τρεις τύπους', () {
      for (final type in TankType.values) {
        final stored = tankTypeToStorage(type);
        expect(tankTypeFromStorage(stored), type, reason: 'type=$type');
      }
    });

    test('γράφει ακριβή literals (ποτέ enum names)', () {
      expect(tankTypeToStorage(TankType.rectangular), 'rectangular');
      expect(
        tankTypeToStorage(TankType.verticalCylinder),
        'verticalCylinder',
      );
      expect(
        tankTypeToStorage(TankType.horizontalCylinder),
        'horizontalCylinder',
      );
    });

    test('άγνωστο / κενό / null → rectangular', () {
      expect(tankTypeFromStorage(null), TankType.rectangular);
      expect(tankTypeFromStorage(''), TankType.rectangular);
      expect(tankTypeFromStorage('κυλινδρική'), TankType.rectangular);
      expect(tankTypeFromStorage('RECTANGULAR'), TankType.rectangular);
    });

    test('διαβάζει την τιμή verticalCylinder της 2.4.11', () {
      expect(
        tankTypeFromStorage('verticalCylinder'),
        TankType.verticalCylinder,
      );
    });
  });

  group('TankSettings wire format', () {
    test('το toMap γράφει literal tank_type και μόνο literal keys', () {
      final map = _settings(
        dimensionsByType: {
          tankTypeRectangular: [100, 80, 60],
          tankTypeVerticalCylinder: [100, 150, 0],
        },
      ).toMap();

      expect(map['tank_type'], 'verticalCylinder');
      final dimensions =
          map['dimensions_by_type'] as Map<String, List<double>>;
      expect(
        dimensions.keys,
        containsAll(<String>[tankTypeRectangular, tankTypeVerticalCylinder]),
      );
      expect(_hasOnlyWireKeys(dimensions), isTrue);
    });

    test('το fromFirestore διαβάζει την τιμή και τα keys της 2.4.11', () {
      final settings = TankSettings.fromFirestore({
        'tank_type': 'horizontalCylinder',
        'dimensions_by_type': <String, dynamic>{
          'horizontalCylinder': <dynamic>[90.0, 250.0, 0.0],
          'verticalCylinder': <dynamic>[100.0, 150.0, 0.0],
        },
      });

      expect(settings.type, TankType.horizontalCylinder);
      expect(settings.dim1, 90.0);
      expect(settings.dim2, 250.0);
      expect(settings.dim3, 0.0);
      expect(settings.dimensionsByType['verticalCylinder'], [100.0, 150.0, 0.0]);
    });

    test('fromFirestore χωρίς dimensions_by_type χτίζει literal key', () {
      final settings = TankSettings.fromFirestore({
        'tank_type': 'verticalCylinder',
        'dim1_cm': 100.0,
        'dim2_cm': 150.0,
        'dim3_cm': 0.0,
      });

      expect(settings.dimensionsByType.keys, <String>['verticalCylinder']);
      expect(settings.dimensionsByType['verticalCylinder'], [100.0, 150.0, 0.0]);
    });

    test('άγνωστο tank_type → rectangular', () {
      final settings = TankSettings.fromFirestore({
        'tank_type': 'obfuscated_name',
        'dim1_cm': 10.0,
        'dim2_cm': 20.0,
        'dim3_cm': 30.0,
      });

      expect(settings.type, TankType.rectangular);
      expect(
        settings.dimensionsByType.keys,
        <String>[tankTypeRectangular],
      );
    });
  });

  group('ροές dimensionsByType', () {
    test('default νέου χρήστη → literal rectangular', () {
      final map = <String, List<double>>{
        tankTypeToStorage(TankType.rectangular): [0.0, 0.0, 0.0],
      };

      expect(map.keys, <String>[tankTypeRectangular]);
    });

    test('αλλαγή τύπου αποθηκεύει τον παλιό με literal', () {
      final map = _changeType(_settings(), TankType.horizontalCylinder);

      expect(map.keys, contains(tankTypeVerticalCylinder));
      expect(map.keys, isNot(contains('TankType.verticalCylinder')));
      expect(_hasOnlyWireKeys(map), isTrue);
    });

    test('ίδιος τύπος ενημερώνει το literal key', () {
      final map = _updateSameType(_settings(), 110, 160, 0);

      expect(map[tankTypeVerticalCylinder], [110, 160, 0]);
      expect(_hasOnlyWireKeys(map), isTrue);
    });

    test('αποθήκευση κρατά όλα τα keys literals', () {
      final map = _saveCurrentDimensions(
        _settings(
          type: TankType.horizontalCylinder,
          dimensionsByType: {tankTypeVerticalCylinder: [100, 150, 0]},
        ),
      );

      expect(map.keys, containsAll(<String>[
        tankTypeVerticalCylinder,
        tankTypeHorizontalCylinder,
      ]));
      expect(_hasOnlyWireKeys(map), isTrue);
    });
  });
}
