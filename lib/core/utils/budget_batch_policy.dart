// ============================================================
// FILE: budget_batch_policy.dart
// Path: lib/core/utils/budget_batch_policy.dart
// Ρόλος: E139 — καθαρή πολιτική τεμαχισμού εγγραφών σε batches.
// - Καμία εξάρτηση από Firebase, Flutter ή I/O.
// - Firestore: έως 500 writes/batch· κρατάμε περιθώριο 1 → 499 ops/chunk.
// ============================================================

/// Τεμαχισμός λιστών σε chunks με σταθερό μέγεθος.
class BudgetBatchPolicy {
  BudgetBatchPolicy._();

  /// Μέγιστο πλήθος operations ανά Firestore batch (όριο 500 μείον 1).
  static const int maxOpsPerBatch = 499;

  /// Χωρίζει τα [items] σε chunks έως [size] στοιχεία, διατηρώντας τη σειρά.
  static List<List<T>> chunks<T>(
    List<T> items, {
    int size = maxOpsPerBatch,
  }) {
    if (size <= 0) {
      throw ArgumentError.value(size, 'size', 'Πρέπει να είναι > 0');
    }
    if (items.isEmpty) return const [];

    final result = <List<T>>[];
    for (var start = 0; start < items.length; start += size) {
      final end = start + size < items.length ? start + size : items.length;
      result.add(items.sublist(start, end));
    }
    return result;
  }
}
