// ============================================================
// FILE: stats3_policy.dart
// Path: lib/core/utils/stats3_policy.dart
// Ρόλος: Καθαρή πολιτική για την «Σύνολα ανά Μήνα» (stats3).
// - Ημερολογιακή σύγκριση ημέρας: οι σημερινές κινήσεις μετράνε
//   ανεξάρτητα από την ώρα τους.
// - Στα σύνολα μπαίνουν μόνο κλεισμένοι μήνες (πριν τον τρέχοντα).
// ============================================================

class Stats3Policy {
  Stats3Policy._();

  /// Η [date] ανήκει στη σημερινή ή σε προηγούμενη ημερολογιακή ημέρα.
  ///
  /// Αγνοεί την ώρα, ώστε μια κίνηση της σημερινής ημέρας (π.χ. 10:30)
  /// να μη συγκρίνεται με τα μεσάνυχτα και να χάνεται.
  static bool isOnOrBeforeToday(DateTime date, DateTime today) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    final todayOnly = DateTime(today.year, today.month, today.day);
    return !dateOnly.isAfter(todayOnly);
  }

  /// Ο μήνας [month] του [year] έχει κλείσει.
  ///
  /// Κλεισμένος θεωρείται κάθε μήνας πριν από τον τρέχοντα μήνα του [now].
  /// Ο τρέχων μήνας είναι μερικός και δεν μπαίνει στα σύνολα.
  static bool isClosedMonth({
    required int year,
    required int month,
    required DateTime now,
  }) {
    final monthStart = DateTime(year, month, 1);
    final currentMonthStart = DateTime(now.year, now.month, 1);
    return monthStart.isBefore(currentMonthStart);
  }
}
