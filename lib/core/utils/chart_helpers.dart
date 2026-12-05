// ============================================================
// Chart Helpers - Currency & Number Formatting
// Location: lib/core/utils/chart_helpers.dart
// ============================================================
import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/number_display.dart';

class ChartHelpers {
  /// Format amount as currency (Greek style: 1.234,56 €)
  static String formatMoney(double amount, {bool showSign = false}) {
    // Χρήση CurrencyFormatter για συνεπή μορφοποίηση 2 δεκαδικών
    return CurrencyFormatter.format(amount, decimalDigits: 2);
  }

  /// Format amount as compact (1,2 χιλ. €, 1,2 εκ. €)
  static String formatCompact(double amount) {
    if (amount.abs() < 1000) return formatMoney(amount);
    return NumberDisplay.compact(amount);
  }

  /// Format percentage (e.g., 75,5%)
  static String formatPercent(double value, {int decimals = 1}) {
    return NumberDisplay.percent(value, decimals: decimals);
  }

  /// Parse Greek-style number back to double
  /// Example: "1.234,56" → 1234.56
  static double? parseAmount(String text) {
    final result = validateAmountInput(text, AmountFieldPolicy.converter);
    return result.valueOrNull;
  }

  /// Get date range from period string
  /// Returns Map with 'start' and 'end' keys in YYYY-MM-DD format
  static Map<String, String> getDateRange(String period) {
    final now = DateTime.now();

    // Custom range: "Custom_YYYY-MM-DD_YYYY-MM-DD"
    if (period.startsWith('Custom_')) {
      final parts = period.split('_');
      if (parts.length == 3) {
        return {'start': parts[1], 'end': parts[2]};
      }
    }

    String start, end;

    switch (period) {
      case 'Σήμερα':
        start = end = DateTime(now.year, now.month, now.day)
            .toIso8601String()
            .split('T')[0];
        break;

      case 'Εβδομάδα':
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        start = DateTime(weekStart.year, weekStart.month, weekStart.day)
            .toIso8601String()
            .split('T')[0];
        end = DateTime(now.year, now.month, now.day)
            .toIso8601String()
            .split('T')[0];
        break;

      case 'Μήνας':
        start = DateTime(now.year, now.month, 1)
            .toIso8601String()
            .split('T')[0];
        end = DateTime(now.year, now.month + 1, 0)
            .toIso8601String()
            .split('T')[0];
        break;

      case 'Έτος':
        start = DateTime(now.year, 1, 1).toIso8601String().split('T')[0];
        end = DateTime(now.year, 12, 31).toIso8601String().split('T')[0];
        break;

      default:
        start = end = DateTime(now.year, now.month, now.day)
            .toIso8601String()
            .split('T')[0];
    }

    return {'start': start, 'end': end};
  }

  /// Format period label for display
  /// Converts "Custom_YYYY-MM-DD_YYYY-MM-DD" to readable format
  static String formatPeriodLabel(String raw) {
    if (!raw.startsWith('Custom_')) {
      return raw;
    }

    // raw format: Custom_YYYY-MM-DD_YYYY-MM-DD
    final parts = raw.split('_');
    if (parts.length != 3) return raw;

    final start = parts[1];
    final end = parts[2];

    return 'Custom ($start → $end)';
  }
}