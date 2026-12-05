import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/number_display.dart';

void main() {
  group('NumberDisplay.decimal', () {
    test('ελληνικό κόμμα δεκαδικών και τελεία χιλιάδων', () {
      expect(NumberDisplay.decimal(1234.5), '1.234,5');
      expect(
        NumberDisplay.decimal(1234.5, minDecimals: 2, maxDecimals: 2),
        '1.234,50',
      );
    });

    test('χωρίς ομαδοποίηση όταν ζητηθεί', () {
      expect(NumberDisplay.decimal(1234.5, grouping: false), '1234,5');
    });

    test('μη πεπερασμένη τιμή → παύλα', () {
      expect(NumberDisplay.decimal(double.nan), '—');
      expect(NumberDisplay.decimal(double.infinity), '—');
    });
  });

  group('NumberDisplay.percent', () {
    test('κόμμα δεκαδικών και προαιρετικό πρόσημο', () {
      expect(NumberDisplay.percent(75.5), '75,5%');
      expect(NumberDisplay.percent(12, decimals: 0), '12%');
      expect(NumberDisplay.percent(12, decimals: 0, withSign: true), '+12%');
      expect(NumberDisplay.percent(-12.3), '-12,3%');
    });
  });

  group('NumberDisplay.quantity/rate', () {
    test('ποσότητα με μονάδα', () {
      expect(NumberDisplay.quantity(12.5, unit: 'λίτρα'), '12,5 λίτρα');
      expect(
        NumberDisplay.quantity(12.345, decimals: 2, unit: 'λίτρα'),
        '12,35 λίτρα',
      );
    });

    test('τιμή μονάδας με 3 δεκαδικά', () {
      expect(
        NumberDisplay.rate(1.2346, decimals: 3, unit: '€/λίτρο'),
        '1,235 €/λίτρο',
      );
    });
  });

  group('NumberDisplay.compact', () {
    test('χρησιμοποιεί τις ελληνικές μονάδες του CurrencyFormatter', () {
      expect(NumberDisplay.compact(1500), contains('χιλ.'));
      expect(NumberDisplay.compact(2400000), contains('εκ.'));
    });
  });
}
