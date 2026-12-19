// ============================================================
// FILE: stats4_policy.dart
// Path: lib/core/utils/stats4_policy.dart
// Ρόλος: Καθαρή πολιτική για το «Στόχος Εξοικονόμησης» (stats4).
// - Περίοδος υπολογισμού Μ.Ο.: Όλο το Ιστορικό / Τρέχον Έτος / Προσαρμογή.
// - Ημέρες συμπεριλαμβανομένων, ανεξάρτητες από αλλαγή ώρας (DST).
// - Προτεινόμενο όριο με στρογγυλοποίηση λεπτών (CurrencyFormatter).
// - Αντικατάσταση της ίδιας ομάδας προϋπολογισμού (χωρίς διπλότυπα).
// - E149: scope αποθήκευσης από την επιλογή λογαριασμών/υποκατηγοριών.
// - Καμία κλήση Flutter/Firebase: μόνο καθαρές συναρτήσεις.
// ============================================================

import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/report_selection.dart';
import 'package:family_economy/models/budget_model.dart';

/// Ποιο ιστορικό διάστημα χρησιμοποιείται για τον ημερήσιο μέσο όρο.
enum Stats4AverageWindowType { allHistory, currentYear, custom }

/// Λόγος που δεν προκύπτει έγκυρο παράθυρο υπολογισμού.
enum Stats4WindowIssue { customIncomplete, customInvalid, noExpenses }

/// Έγκυρο παράθυρο υπολογισμού Μ.Ο. (ημερολογιακές ημέρες, συμπεριλαμβανομένων).
class Stats4Window {
  const Stats4Window({
    required this.start,
    required this.end,
    required this.days,
  });

  final DateTime start;
  final DateTime end;
  final int days;
}

class Stats4WindowResult {
  const Stats4WindowResult.ok(this.window) : issue = null;
  const Stats4WindowResult.failed(this.issue) : window = null;

  final Stats4Window? window;
  final Stats4WindowIssue? issue;
}

/// E149: scope που αποθηκεύεται στα budgets του stats4, ώστε το «Spent» τους
/// να ακολουθεί την επιλογή λογαριασμών/υποκατηγοριών του υπολογισμού.
class Stats4BudgetScope {
  const Stats4BudgetScope({
    this.includedAccountIds,
    this.includedSubcategoryIdsByCategory =
        const <String, List<String>?>{},
  });

  /// `null` = όλοι οι λογαριασμοί (χωρίς περιορισμό).
  final List<String>? includedAccountIds;

  /// Ανά κατηγορία: `null` = όλες οι ενεργές υποκατηγορίες (χωρίς
  /// περιορισμό, μαζί με «χωρίς υποκατηγορία»/ορφανές).
  final Map<String, List<String>?> includedSubcategoryIdsByCategory;
}

class Stats4Policy {
  Stats4Policy._();

  /// Όνομα της ομάδας προϋπολογισμών που δημιουργεί το stats4.
  static const String budgetName = 'Εξοικονόμηση Περιόδου';

  /// Αρχή «Όλου του Ιστορικού» για το query και κατώτατο όριο των pickers.
  static final DateTime historyFloor = DateTime(2000, 1, 1);

  /// Κάτω από τόσες ημέρες εμφανίζεται ενημερωτική σημείωση (χωρίς μπλοκάρισμα).
  static const int shortWindowDays = 7;

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Ημέρες από [start] έως [end] συμπεριλαμβανομένων.
  ///
  /// Κανονικοποίηση σε UTC: το `difference().inDays` σε τοπικές ημερομηνίες
  /// χάνει 1 ημέρα όταν το εύρος περνά την αλλαγή ώρας.
  static int inclusiveDays(DateTime start, DateTime end) {
    final s = DateTime.utc(start.year, start.month, start.day);
    final e = DateTime.utc(end.year, end.month, end.day);
    return e.difference(s).inDays + 1;
  }

  /// Εύρος που πρέπει να φορτώσει ο provider πριν γίνει γνωστό το πρώτο έξοδο.
  static (DateTime start, DateTime end) loadRange({
    required Stats4AverageWindowType type,
    required DateTime today,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final t = dateOnly(today);
    switch (type) {
      case Stats4AverageWindowType.allHistory:
        return (historyFloor, t);
      case Stats4AverageWindowType.currentYear:
        return (DateTime(t.year, 1, 1), t);
      case Stats4AverageWindowType.custom:
        final s = dateOnly(customStart ?? t);
        var e = dateOnly(customEnd ?? t);
        if (e.isAfter(t)) e = t;
        return (s, e);
    }
  }

  /// Παράθυρο υπολογισμού Μ.Ο.
  ///
  /// - Όλο το Ιστορικό: από το πρώτο έξοδο έως σήμερα.
  /// - Τρέχον Έτος: από το πρώτο έξοδο του έτους (όχι νωρίτερα από 1/1) έως
  ///   σήμερα, ώστε οι ημέρες χωρίς δεδομένα να μη «ρίχνουν» τον μέσο όρο.
  /// - Προσαρμογή: ακριβώς οι ημερομηνίες του χρήστη (η λήξη όχι μετά τη σήμερα).
  static Stats4WindowResult resolveWindow({
    required Stats4AverageWindowType type,
    required DateTime today,
    required DateTime? firstExpenseDate,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final t = dateOnly(today);

    if (type == Stats4AverageWindowType.custom) {
      if (customStart == null || customEnd == null) {
        return const Stats4WindowResult.failed(
          Stats4WindowIssue.customIncomplete,
        );
      }
      final s = dateOnly(customStart);
      var e = dateOnly(customEnd);
      if (e.isAfter(t)) e = t;
      if (s.isAfter(e)) {
        return const Stats4WindowResult.failed(
          Stats4WindowIssue.customInvalid,
        );
      }
      return Stats4WindowResult.ok(
        Stats4Window(start: s, end: e, days: inclusiveDays(s, e)),
      );
    }

    if (firstExpenseDate == null) {
      return const Stats4WindowResult.failed(Stats4WindowIssue.noExpenses);
    }

    var start = dateOnly(firstExpenseDate);
    if (type == Stats4AverageWindowType.currentYear) {
      final jan1 = DateTime(t.year, 1, 1);
      if (start.isBefore(jan1)) start = jan1;
    }
    if (start.isAfter(t)) {
      return const Stats4WindowResult.failed(Stats4WindowIssue.noExpenses);
    }

    return Stats4WindowResult.ok(
      Stats4Window(start: start, end: t, days: inclusiveDays(start, t)),
    );
  }

  static double dailyAverage(double total, int days) =>
      days <= 0 ? 0.0 : total / days;

  /// Προτεινόμενο ανώτατο όριο: ημερήσιος Μ.Ο. × ημέρες περιόδου × (1 − στόχος%).
  static double suggested({
    required double dailyAvg,
    required int periodDays,
    required double goalPct,
  }) {
    return CurrencyFormatter.round(
      dailyAvg * periodDays * (1.0 - goalPct / 100.0),
    );
  }

  /// Σημείωση εξαιρέσεων («Εξαιρούνται: …») σε σταθερή σειρά.
  ///
  /// Κενή λίστα → `null`. Πάνω από [max] στοιχεία → τα πρώτα [max] και
  /// `+N ακόμη`.
  static String? exclusionsLabel(
    Iterable<String> excludedLabels, {
    int max = 3,
  }) {
    final labels = excludedLabels
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (labels.isEmpty) return null;
    final limit = max < 1 ? 1 : max;
    final shown = labels.take(limit).join(', ');
    final remaining = labels.length - limit;
    return remaining > 0
        ? 'Εξαιρούνται: $shown +$remaining ακόμη'
        : 'Εξαιρούνται: $shown';
  }

  /// E149: scope αποθήκευσης budget από το snapshot επιλογής και τους
  /// καταλόγους της ίδιας στιγμής.
  ///
  /// - Λογαριασμοί: όλοι οι ορατοί επιλεγμένοι → `null` (χωρίς περιορισμό,
  ///   ώστε νέοι λογαριασμοί να μετράνε), αλλιώς ταξινομημένη λίστα επιλογών.
  /// - Υποκατηγορίες ανά επιλεγμένη κατηγορία: όλες οι ενεργές επιλεγμένες
  ///   → `null` (περιλαμβάνει «χωρίς υποκατηγορία»/ορφανές όπως σήμερα),
  ///   αλλιώς λίστα μόνο των επιλεγμένων ενεργών.
  static Stats4BudgetScope budgetScope({
    required ReportSelection selection,
    required Iterable<String> visibleAccountIds,
    required Iterable<String> visibleCategoryIds,
    required Map<String, List<String>> activeSubcategoryIdsByCategory,
  }) {
    final accountList = visibleAccountIds.toList();
    final allAccountsSelected = accountList.isNotEmpty &&
        accountList.every((id) => selection.selectedAccounts[id] == true);
    final includedAccountIds = allAccountsSelected
        ? null
        : BudgetModel.normalizeIdList(<String>[
            for (final id in accountList)
              if (selection.selectedAccounts[id] == true) id,
          ]);

    final subcategoryScopes = <String, List<String>?>{};
    for (final catId in visibleCategoryIds) {
      if (selection.selectedCategories[catId] != true) continue;
      final activeSubs =
          activeSubcategoryIdsByCategory[catId] ?? const <String>[];
      final subMap =
          selection.selectedSubcategories[catId] ?? const <String, bool>{};
      final allSubsSelected =
          activeSubs.every((id) => subMap[id] == true);
      subcategoryScopes[catId] = allSubsSelected
          ? null
          : BudgetModel.normalizeIdList(<String>[
              for (final id in activeSubs)
                if (subMap[id] == true) id,
            ]);
    }

    return Stats4BudgetScope(
      includedAccountIds: includedAccountIds,
      includedSubcategoryIdsByCategory:
          Map<String, List<String>?>.unmodifiable(subcategoryScopes),
    );
  }

  /// UUID υπαρχόντων budgets της ίδιας ομάδας (όνομα + όλοι οι λογαριασμοί +
  /// ίδιο εύρος) που αντικαθίστανται στο ίδιο batch. Ίδιο κλειδί ομάδας με τη
  /// σελίδα Προϋπολογισμών.
  static List<String> replaceableUuids({
    required Iterable<BudgetModel> existing,
    required DateTime start,
    required DateTime end,
  }) {
    final s = dateOnly(start);
    final e = dateOnly(end);
    return <String>[
      for (final b in existing)
        if (!b.deleted &&
            b.name == budgetName &&
            b.accountId == null &&
            dateOnly(b.startDate) == s &&
            dateOnly(b.endDate) == e)
          b.uuid,
    ];
  }
}
