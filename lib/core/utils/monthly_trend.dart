// ============================================================
// Monthly Trend — pure aggregation για πορεία ανά μήνα
// Location: lib/core/utils/monthly_trend.dart
// Χωρίς Flutter/Firebase: testable με unit tests.
// ============================================================

import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/providers/transactions_provider.dart';

class MonthlyPoint {
  final int index; // 0..11
  final double value;
  final double? pct; // % vs προηγούμενο μήνα, null = —
  MonthlyPoint(this.index, this.value, this.pct);
}

/// Ομαδοποιεί συναλλαγές ανά μήνα (Ιαν→Δεκ) για το [year].
/// Αγνοεί μεταφορές. Ποσά σε απόλυτη τιμή, στρογγυλοποιημένα.
/// Κενή κατηγορία ([categoryId] null) → 12 μηδενικά.
List<MonthlyPoint> computeMonthlyTrend({
  required List<TransactionModel> transactions,
  required int year,
  required String? categoryId,
  required String? subcategoryId,
}) {
  // SPoT: ένα άθροισμα ανά μήνα για τη ζητούμενη κατηγορία/υποκατηγορία.
  final months = categoryId == null
      ? null
      : MovementSumPolicy.byMonthOfYear(
          transactions,
          MovementSumPolicy.optionsFor(
            MovementSurface.monthlyTrend,
            from: DateTime(year, 1, 1),
            to: DateTime(year, 12, 31, 23, 59, 59, 999),
            categoryIds: <String>{categoryId},
            subcategoryIds:
                subcategoryId == null ? const <String>{} : {subcategoryId},
          ),
        );

  final out = <MonthlyPoint>[];
  for (var i = 0; i < 12; i++) {
    final cur = months?[i + 1]?.amount ?? 0.0;
    double? pct;
    if (i > 0) {
      final prev = months?[i]?.amount ?? 0.0;
      if (prev == 0 && cur > 0) {
        pct = 100.0;
      } else if (prev != 0) {
        pct = CurrencyFormatter.round((cur - prev) / prev * 100);
      }
    }
    out.add(MonthlyPoint(i, cur, pct));
  }
  return out;
}
