import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/currency_change_policy.dart';

void main() {
  group('CurrencyChangePolicy.requiresWarning', () {
    test('ίδιο νόμισμα -> false', () {
      expect(CurrencyChangePolicy.requiresWarning('EUR', 'EUR'), isFalse);
      expect(CurrencyChangePolicy.requiresWarning('usd', 'USD'), isFalse);
    });

    test('διαφορετικό νόμισμα -> true', () {
      expect(CurrencyChangePolicy.requiresWarning('EUR', 'USD'), isTrue);
      expect(CurrencyChangePolicy.requiresWarning('eur', 'gbp'), isTrue);
    });

    test('λείπον/κενή τρέχουσα τιμή -> false', () {
      expect(CurrencyChangePolicy.requiresWarning(null, 'USD'), isFalse);
      expect(CurrencyChangePolicy.requiresWarning('', 'USD'), isFalse);
      expect(CurrencyChangePolicy.requiresWarning('   ', 'USD'), isFalse);
      expect(CurrencyChangePolicy.requiresWarning('EUR', null), isFalse);
      expect(CurrencyChangePolicy.requiresWarning('EUR', ' '), isFalse);
    });
  });

  group('CurrencyChangePolicy.warningMessage', () {
    test('αναφέρει και τα δύο νομίσματα και ότι δεν γίνεται μετατροπή', () {
      final message = CurrencyChangePolicy.warningMessage('EUR', 'USD');
      expect(message, contains('EUR'));
      expect(message, contains('USD'));
      expect(message, contains('δεν μετατρέπονται'));
      expect(message, contains('επόμενη σύνδεση'));
    });
  });
}
