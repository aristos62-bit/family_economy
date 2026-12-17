// ============================================================
// FILE: calendar_date_policy.dart
// Path: lib/core/utils/calendar_date_policy.dart
// Ρόλος: E140/E141 — αριθμητική ημερολογιακής ημέρας/εβδομάδας, χωρίς DST.
// - Καμία εξάρτηση από Firebase, Flutter ή I/O.
// - Το DateTime(y, m, d + 1) δίνει πάντα τα μεσάνυχτα της επόμενης
//   ημερολογιακής ημέρας, ακόμη και σε 23ωρη/25ωρη ημέρα αλλαγής ώρας.
// ============================================================

/// E140: κοινός κανόνας για όρια ημερολογιακών ημερών.
class CalendarDatePolicy {
  CalendarDatePolicy._();

  /// Τοπική ημερομηνία χωρίς ώρα (μεσάνυχτα).
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Τα μεσάνυχτα της επόμενης ημερολογιακής ημέρας.
  ///
  /// Αντικαθιστά το `d.add(const Duration(days: 1))`, που προσθέτει 24 ώρες
  /// και σε αλλαγή ώρας δίνει 23:00 της ίδιας ημέρας (ή 01:00 της επόμενης).
  static DateTime dayAfter(DateTime d) =>
      DateTime(d.year, d.month, d.day + 1);

  /// Προσθέτει [days] ημερολογιακές ημέρες (όχι 24ωρα) και επιστρέφει τα
  /// τοπικά μεσάνυχτα· ασφαλές σε αλλαγή ώρας (DST).
  static DateTime addDays(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days);

  /// E141: η Δευτέρα της εβδομάδας του [d], τοπικά μεσάνυχτα.
  ///
  /// Χρησιμοποιεί ημερολογιακή αριθμητική (όχι `subtract(Duration(days: ...))`)
  /// ώστε να μη μεταφέρεται η τρέχουσα ώρα ούτε να επηρεάζεται από DST.
  static DateTime startOfWeek(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - 1));

  /// E141: η Κυριακή της εβδομάδας του [d], τοπικά μεσάνυχτα.
  static DateTime endOfWeek(DateTime d) {
    final start = startOfWeek(d);
    return DateTime(start.year, start.month, start.day + 6);
  }
}
