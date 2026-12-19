// ============================================================
// FILE: budget_spent_sync_policy.dart
// Path: lib/core/utils/budget_spent_sync_policy.dart
// Ρόλος: E101 — καθαρός κανόνας για το πότε πρέπει να ξαναϋπολογιστούν
// τα «Spent» των προϋπολογισμών.
// - Καμία εξάρτηση από Firebase, Flutter ή I/O.
// - Ντετερμινιστικό αποτύπωμα (fingerprint), ανεξάρτητο σειράς.
// ============================================================

import 'package:family_economy/models/budget_model.dart';
import 'package:family_economy/providers/transactions_provider.dart';

/// E101: ένα σημείο αλήθειας για το «άλλαξαν τα δεδομένα που μετράνε
/// στα Spent;». Η I/O και το cache μένουν στο `BudgetsProvider`.
class BudgetSpentSyncPolicy {
  BudgetSpentSyncPolicy._();

  /// Αποτύπωμα από τα πεδία κινήσεων και budgets που επηρεάζουν το spent.
  ///
  /// Τα κλειδιά ταξινομούνται, άρα η σειρά των λιστών δεν αλλάζει το
  /// αποτέλεσμα. Το [rangeKey] μπαίνει μέσα ώστε διαφορετική περίοδος
  /// φόρτωσης να θεωρείται πάντα αλλαγή.
  static String buildSpentFingerprint({
    required List<TransactionModel> transactions,
    required List<BudgetModel> budgets,
    required String rangeKey,
  }) {
    final transactionKeys = transactions.map(_transactionKey).toList()..sort();
    final budgetKeys = budgets.map(_budgetKey).toList()..sort();

    final buffer = StringBuffer()
      ..write('range=')
      ..write(rangeKey)
      ..write('|tx=')
      ..write(transactionKeys.join(';'))
      ..write('|b=')
      ..write(budgetKeys.join(';'));

    return buffer.toString();
  }

  /// Αληθές μόνο όταν το dataset είναι έτοιμο **και** κάτι άλλαξε.
  ///
  /// [datasetReady] false σημαίνει «δεν ξέρουμε ακόμη» (π.χ. listener χωρίς
  /// snapshot) — τότε δεν επιτρέπεται κανένας υπολογισμός, ώστε να μη
  /// μηδενιστούν τα Spent πάνω σε άδειο dataset.
  static bool shouldSyncSpent({
    required bool datasetReady,
    required String fingerprint,
    required String rangeKey,
    String? previousFingerprint,
    String? previousRangeKey,
  }) {
    if (!datasetReady) return false;
    if (previousFingerprint == null || previousRangeKey == null) return true;
    return fingerprint != previousFingerprint || rangeKey != previousRangeKey;
  }

  static String _transactionKey(TransactionModel tx) {
    return [
      tx.id,
      tx.amount.toStringAsFixed(2),
      tx.accountId,
      tx.categoryId ?? '',
      tx.subcategoryId ?? '',
      tx.transferGroupId ?? '',
      tx.date.toIso8601String(),
      tx.transactionType,
      // E110: όταν μια εκκρεμής εκτελεστεί, αλλάζει μόνο η κατάσταση —
      // χωρίς αυτά τα δύο, το «Spent» θα έμενε παγωμένο μέχρι restart.
      tx.isScheduled.toString(),
      tx.isExecuted.toString(),
    ].join('|');
  }

  static String _budgetKey(BudgetModel budget) {
    return [
      budget.uuid,
      budget.startDate.toIso8601String(),
      budget.endDate.toIso8601String(),
      budget.accountId ?? '',
      // E149: αλλαγή scope αλλάζει το τι μετράει το Spent → νέο fingerprint.
      budget.includedAccountIds?.join(',') ?? '',
      budget.includedSubcategoryIds?.join(',') ?? '',
      budget.categoryId ?? '',
      budget.subcategoryId ?? '',
      budget.budgetType,
      budget.isActive.toString(),
      budget.deleted.toString(),
    ].join('|');
  }
}
