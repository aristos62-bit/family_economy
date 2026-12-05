// ============================================================
// FILE: number_display.dart
// Path: lib/core/utils/number_display.dart
// Ρόλος: ΕΝΑΣ τρόπος εμφάνισης αριθμών (AUD-037) — ελληνικό κόμμα
// δεκαδικών, τελεία χιλιάδων, χωρίς εκθετική μορφή.
// ============================================================

import 'package:intl/intl.dart';

import 'currency_formatter.dart';

class NumberDisplay {
  NumberDisplay._();

  /// Δεκαδικός αριθμός με προαιρετική ομαδοποίηση χιλιάδων.
  static String decimal(
    double value, {
    int minDecimals = 0,
    int maxDecimals = 2,
    bool grouping = true,
  }) {
    if (!value.isFinite) return '—';
    final pattern = _pattern(
      minDecimals: minDecimals,
      maxDecimals: maxDecimals,
      grouping: grouping,
    );
    return NumberFormat(pattern, 'el_GR').format(value);
  }

  /// Ποσοστό: `75,5%` (προαιρετικά με πρόσημο: `+12%`).
  static String percent(
    double value, {
    int decimals = 1,
    bool withSign = false,
  }) {
    if (!value.isFinite) return '—';
    final body = decimal(
      value,
      minDecimals: decimals,
      maxDecimals: decimals,
      grouping: false,
    );
    final prefix = withSign && value > 0 ? '+' : '';
    return '$prefix$body%';
  }

  /// Ποσότητα με μονάδα: `12,5 λίτρα`.
  static String quantity(
    double value, {
    int decimals = 1,
    String unit = '',
  }) {
    if (!value.isFinite) return '—';
    final body = decimal(value, maxDecimals: decimals);
    return unit.isEmpty ? body : '$body $unit';
  }

  /// Τιμή μονάδας: `1,234 €/λίτρο`.
  static String rate(
    double value, {
    int decimals = 3,
    String unit = '',
  }) {
    if (!value.isFinite) return '—';
    final body = decimal(value, maxDecimals: decimals);
    return unit.isEmpty ? body : '$body $unit';
  }

  /// Σύντομη μορφή με ελληνικές μονάδες (χιλ./εκ./δισ.).
  static String compact(double value) {
    if (!value.isFinite) return '—';
    return CurrencyFormatter.formatCompact(value);
  }

  static String _pattern({
    required int minDecimals,
    required int maxDecimals,
    required bool grouping,
  }) {
    final min = minDecimals.clamp(0, maxDecimals);
    final buffer = StringBuffer(grouping ? '#,##0' : '0');
    if (maxDecimals > 0) {
      buffer.write('.');
      buffer.write('0' * min);
      buffer.write('#' * (maxDecimals - min));
    }
    return buffer.toString();
  }
}
