import 'package:intl/intl.dart';

/// Currency Formatter
/// Greek/European format: € 1.500,20
class CurrencyFormatter {
  // ============================================================
  // CONFIG
  // ============================================================

  static const String defaultCurrency = '€';

  static const Map<String, String> _currencySymbols = {
    'EUR': '€',
    'USD': '\$',
    'GBP': '£',
  };

  // Cache formatters for performance (symbol + decimals)
  static final Map<String, NumberFormat> _currencyFormatCache = {};

  static String _resolveCurrencySymbol(String currency) {
    final c = currency.trim();
    return _currencySymbols[c] ?? c;
  }

  static NumberFormat _currencyFormatter({
    required String symbol,
    required int decimalDigits,
  }) {
    final key = '$symbol|$decimalDigits';
    return _currencyFormatCache.putIfAbsent(
      key,
          () => NumberFormat.currency(
        locale: 'el_GR',
        symbol: symbol,
        decimalDigits: decimalDigits,
      ),
    );
  }


  // ============================================================
  // FORMAT
  // ============================================================

  /// Format amount with European style.
  /// Example: 1500.50 → € 1.500,50
  static String format(
      double amount, {
        String currency = defaultCurrency,
        bool showCurrency = true,
        int decimalDigits = 2,
      }) {
    final resolved = _resolveCurrencySymbol(currency);
    final symbol = showCurrency ? resolved : '';
    final fmt = _currencyFormatter(symbol: symbol, decimalDigits: decimalDigits);
    final formatted = fmt.format(amount);

    // Extra safety: if showCurrency=false and intl leaves spacing, trim it.
    return showCurrency ? formatted : formatted.trim();
  }

  /// Example: 1500.50 → 1.500,50
  static String formatWithoutSymbol(double amount, {int decimalDigits = 2}) {
    // Using currency formatter with empty symbol gives correct separators for el_GR.
    return format(amount, showCurrency: false, decimalDigits: decimalDigits);
  }

  /// Μορφή για πεδίο εισόδου (χωρίς σύμβολο, ελληνικό κόμμα).
  ///
  /// Παράδειγμα: 1500.5 → `1.500,50`.
  /// Με [trimTrailingZeros] = true: `1.500,5`.
  static String formatForInput(
    double amount, {
    int decimalDigits = 2,
    bool trimTrailingZeros = false,
  }) {
    if (!amount.isFinite) return '';

    final digits = decimalDigits.clamp(0, 10);
    final pattern = StringBuffer('#,##0');
    if (digits > 0) {
      pattern.write('.');
      pattern.write(trimTrailingZeros ? '#' * digits : '0' * digits);
    }

    return NumberFormat(pattern.toString(), 'el_GR').format(amount);
  }

  /// Format compact in Greek:
  /// - 1500 -> € 1,5 χιλ.
  /// - 2_400_000 -> € 2,4 εκ.
  /// - 3_200_000_000 -> € 3,2 δισ.
  static String formatCompact(
      double amount, {
        String currency = defaultCurrency,
        int fractionDigits = 1,
      }) {
    final absAmount = amount.abs();
    String suffix;
    double scaled;

    if (absAmount >= 1000000000) {
      scaled = absAmount / 1000000000;
      suffix = 'δισ.';
    } else if (absAmount >= 1000000) {
      scaled = absAmount / 1000000;
      suffix = 'εκ.';
    } else if (absAmount >= 1000) {
      scaled = absAmount / 1000;
      suffix = 'χιλ.';
    } else {
      // κάτω από 1000: δείξε ακέραιο χωρίς suffix
      final base = absAmount.toStringAsFixed(0);
      final localized = base.replaceAll('.', ',');
      final sign = amount < 0 ? '-' : '';
      return '$currency $sign$localized';
    }

    // format with comma decimal (Greek style)
    final s = scaled.toStringAsFixed(fractionDigits).replaceAll('.', ',');

    final sign = amount < 0 ? '-' : '';
    return '$currency $sign$s $suffix';
  }

  // ============================================================
  // ARITHMETIC (basic rounding for currency)
  // ============================================================

  static double add(double a, double b) => round(a + b);
  static double subtract(double a, double b) => round(a - b);
  static double multiply(double amount, double multiplier) => round(amount * multiplier);

  static double divide(double amount, double divisor) {
    if (divisor == 0) return 0.0;
    return round(amount / divisor);
  }

  static double percentage(double amount, double percent) => multiply(amount, percent / 100);

  // ============================================================
  // HELPERS
  // ============================================================

  static double round(double amount, {int decimalDigits = 2}) =>
      double.parse(amount.toStringAsFixed(decimalDigits));

  /// Cent-rounded sufficiency: does [balance] cover [amount]?
  /// Raw doubles carry float dust from FieldValue.increment, while the UI
  /// shows rounded cents — compare rounded so exact amounts are not blocked.
  static bool covers(double balance, double amount) =>
      round(balance) >= round(amount);

  /// Cent-rounded overspend: is [spent] strictly over [budget]?
  static bool isOverspent(double spent, double budget) =>
      round(spent) > round(budget);

  static double roundUp(double amount) => (amount * 100).ceil() / 100;
  static double roundDown(double amount) => (amount * 100).floor() / 100;
  static double abs(double amount) => amount.abs();
  static int sign(double amount) => amount < 0 ? -1 : (amount > 0 ? 1 : 0);
}

// ============================================================
// EXTENSIONS
// ============================================================

extension CurrencyExtension on double {
  String toCurrency({String currency = CurrencyFormatter.defaultCurrency}) {
    return CurrencyFormatter.format(this, currency: currency);
  }

  String toCurrencyWithoutSymbol() {
    return CurrencyFormatter.formatWithoutSymbol(this);
  }

  String toCurrencyCompact({String currency = CurrencyFormatter.defaultCurrency}) {
    return CurrencyFormatter.formatCompact(this, currency: currency);
  }

  double roundCurrency() {
    return CurrencyFormatter.round(this);
  }
}

