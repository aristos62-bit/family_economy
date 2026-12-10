// Tank type enum and helper functions
enum TankType {
  rectangular,
  verticalCylinder,
  horizontalCylinder,
}

// AUD-026: σταθερό wire format — ποτέ `Enum.name` για τιμές που διαβάζονται ή
// γράφονται στο Firestore. Τα literals συμφωνούν με `firestore.rules`
// (`tank_type`, `dimensionsOk`) και με τα δεδομένα των εκδόσεων ≤ 2.4.11.
const String tankTypeRectangular = 'rectangular';
const String tankTypeVerticalCylinder = 'verticalCylinder';
const String tankTypeHorizontalCylinder = 'horizontalCylinder';

/// Μετατροπή enum → σταθερό string αποθήκευσης.
String tankTypeToStorage(TankType type) {
  switch (type) {
    case TankType.rectangular:
      return tankTypeRectangular;
    case TankType.verticalCylinder:
      return tankTypeVerticalCylinder;
    case TankType.horizontalCylinder:
      return tankTypeHorizontalCylinder;
  }
}

/// Μετατροπή string αποθήκευσης → enum· άγνωστη τιμή → [TankType.rectangular].
TankType tankTypeFromStorage(String? value) {
  switch (value) {
    case tankTypeVerticalCylinder:
      return TankType.verticalCylinder;
    case tankTypeHorizontalCylinder:
      return TankType.horizontalCylinder;
    case tankTypeRectangular:
    default:
      return TankType.rectangular;
  }
}

extension TankTypeExtension on TankType {
  String get displayName {
    switch (this) {
      case TankType.rectangular:
        return 'Ορθογώνια';
      case TankType.verticalCylinder:
        return 'Κατακόρυφη Κυλινδρική';
      case TankType.horizontalCylinder:
        return 'Οριζόντια Κυλινδρική';
    }
  }

  String get icon {
    switch (this) {
      case TankType.rectangular:
        return '📦';
      case TankType.verticalCylinder:
        return '⭕';
      case TankType.horizontalCylinder:
        return '🔘';
    }
  }

  List<String> get dimensionLabels {
    switch (this) {
      case TankType.rectangular:
        return ['Μήκος (cm)', 'Πλάτος (cm)', 'Ύψος (cm)'];
      case TankType.verticalCylinder:
        return ['Διάμετρος (cm)', 'Ύψος (cm)'];
      case TankType.horizontalCylinder:
        return ['Διάμετρος (cm)', 'Μήκος (cm)'];
    }
  }
}