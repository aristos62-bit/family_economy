// ============================================================
// FILE: tank_settings_test.dart
// Path: test/unit/presentation/screens/options/oil/tank_settings_test.dart
// Ρόλος: Tests E169 για TankSettings (computed fields / nullable date).
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/presentation/screens/options/oil/tank_settings.dart';
import 'package:family_economy/presentation/screens/options/oil/tank_type.dart';

TankSettings _settings() => TankSettings(
  type: TankType.rectangular,
  dim1: 100,
  dim2: 50,
  dim3: 40,
  currentHeight: 20,
  lastOrderLiters: 1000,
  pricePerLiter: 1.2,
  showFutureAsHeight: true,
  avgCostPerLiter: 1.3,
  litersAtLastPurchase: 800,
  lastPurchaseDate: DateTime.utc(2026, 12, 5),
  dimensionsByType: const {
    'rectangular': [100, 50, 40],
  },
);

void main() {
  test('toMap default περιλαμβάνει τα 3 computed πεδία', () {
    final map = _settings().toMap();
    expect(map.containsKey('avg_cost_per_liter'), isTrue);
    expect(map.containsKey('liters_at_last_purchase'), isTrue);
    expect(map.containsKey('last_purchase_date'), isTrue);
    expect(map.containsKey('updated_at'), isTrue);
  });

  test('toMap(includeComputedFields: false) εξαιρεί τα 3 πεδία, κρατά updated_at', () {
    final map = _settings().toMap(includeComputedFields: false);
    expect(map.containsKey('avg_cost_per_liter'), isFalse);
    expect(map.containsKey('liters_at_last_purchase'), isFalse);
    expect(map.containsKey('last_purchase_date'), isFalse);
    expect(map.containsKey('tank_type'), isTrue);
    expect(map.containsKey('current_height_cm'), isTrue);
    expect(map.containsKey('updated_at'), isTrue);
  });

  test('withComputedFields ενημερώνει τα 3 πεδία και μηδενίζει nullable date', () {
    final updated = _settings().withComputedFields(
      avgCostPerLiter: 1.4,
      litersAtLastPurchase: 900,
      lastPurchaseDate: null,
    );
    expect(updated.avgCostPerLiter, 1.4);
    expect(updated.litersAtLastPurchase, 900);
    expect(updated.lastPurchaseDate, isNull);
    expect(updated.dim1, 100);
    expect(updated.currentHeight, 20);
    expect(updated.dimensionsByType['rectangular'], [100, 50, 40]);
  });
}
