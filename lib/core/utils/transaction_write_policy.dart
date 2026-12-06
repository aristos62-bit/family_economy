// ============================================================
// FILE: transaction_write_policy.dart
// Path: lib/core/utils/transaction_write_policy.dart
// Ρόλος: Καθαρή απόφαση για διαγραφή/επεξεργασία κίνησης (AUD-039).
// - Χωρίς Firebase/Flutter: μόνο κατάσταση + απόφαση.
// - Η φρέσκια ανάγνωση και οι εγγραφές μένουν στο service.
// ============================================================

/// Κατάσταση του peer σκέλους μιας μεταφοράς, όπως τη βλέπει το service.
enum TransactionPeerState {
  /// Η κίνηση δεν είναι μεταφορά.
  notApplicable,

  /// Μεταφορά χωρίς peer (ούτε pointer ούτε group) — ορφανό.
  none,

  /// Το peer βρέθηκε, είναι ενεργό και συνεπές.
  active,

  /// Το peer υπάρχει αλλά είναι διαγραμμένο.
  deleted,

  /// Το peer δεν βρέθηκε ή το legacy query δεν έδωσε ζεύγος.
  missing,

  /// Το peer βρέθηκε αλλά δεν ταιριάζει με το leg.
  inconsistent,
}

/// Απόφαση για διαγραφή κίνησης.
enum TransactionDeleteDecision {
  /// Διαγραφή μόνο του σκέλους (μη μεταφορά, ορφανό ή διαγραμμένο peer).
  deleteSelfOnly,

  /// Διαγραφή και των δύο σκελών με αντιστροφή και των δύο υπολοίπων.
  deletePair,

  /// Το σκέλος διαγράφεται και το λείπον peer παίρνει tombstone.
  deleteSelfAndTombstonePeer,

  /// Η κίνηση είναι ήδη διαγραμμένη — καμία εγγραφή.
  alreadyDeleted,

  /// Η κίνηση δεν βρέθηκε — καμία εγγραφή.
  notFound,

  /// Εκκρεμής προγραμματισμένη — καμία εγγραφή από τη λίστα κινήσεων.
  scheduledPending,

  /// Το ζεύγος είναι ασυνεπές — καμία εγγραφή.
  inconsistentPair,
}

/// Απόφαση για επεξεργασία κίνησης.
enum TransactionEditDecision {
  /// Επεξεργασία μόνο του σκέλους (μη μεταφορά ή ορφανό).
  editSelfOnly,

  /// Επεξεργασία και των δύο σκελών με deltas και στα δύο υπόλοιπα.
  editPair,

  /// Η κίνηση είναι ήδη διαγραμμένη — καμία εγγραφή.
  alreadyDeleted,

  /// Η κίνηση δεν βρέθηκε — καμία εγγραφή.
  notFound,

  /// Εκκρεμής προγραμματισμένη — καμία επεξεργασία.
  scheduledPending,

  /// Το ζεύγος είναι ασυνεπές — καμία εγγραφή.
  inconsistentPair,
}

/// Ένας κανόνας απόφασης, ελέγξιμος χωρίς Firestore.
class TransactionWritePolicy {
  TransactionWritePolicy._();

  /// Ανώτατο όριο αναμονής ενός online transaction πριν η UI δηλώσει
  /// «δεν επιβεβαιώθηκε». Το transaction συνεχίζει στο παρασκήνιο.
  static const Duration onlineTimeout = Duration(seconds: 12);

  /// Εκκρεμής προγραμματισμένη: `is_scheduled && !is_executed`.
  static bool isPendingScheduled({
    required bool isScheduled,
    required bool isExecuted,
  }) =>
      isScheduled && !isExecuted;

  static TransactionDeleteDecision deleteDecision({
    required bool exists,
    required bool isDeleted,
    required bool isScheduled,
    required bool isExecuted,
    required bool hasPeerPointer,
    required TransactionPeerState peerState,
  }) {
    if (!exists) return TransactionDeleteDecision.notFound;
    if (isDeleted) return TransactionDeleteDecision.alreadyDeleted;
    if (isPendingScheduled(isScheduled: isScheduled, isExecuted: isExecuted)) {
      return TransactionDeleteDecision.scheduledPending;
    }

    switch (peerState) {
      case TransactionPeerState.active:
        return TransactionDeleteDecision.deletePair;
      case TransactionPeerState.missing:
        return hasPeerPointer
            ? TransactionDeleteDecision.deleteSelfAndTombstonePeer
            : TransactionDeleteDecision.inconsistentPair;
      case TransactionPeerState.deleted:
      case TransactionPeerState.none:
        return TransactionDeleteDecision.deleteSelfOnly;
      case TransactionPeerState.inconsistent:
        return TransactionDeleteDecision.inconsistentPair;
      case TransactionPeerState.notApplicable:
        return TransactionDeleteDecision.deleteSelfOnly;
    }
  }

  static TransactionEditDecision editDecision({
    required bool exists,
    required bool isDeleted,
    required bool isScheduled,
    required bool isExecuted,
    required TransactionPeerState peerState,
  }) {
    if (!exists) return TransactionEditDecision.notFound;
    if (isDeleted) return TransactionEditDecision.alreadyDeleted;
    if (isPendingScheduled(isScheduled: isScheduled, isExecuted: isExecuted)) {
      return TransactionEditDecision.scheduledPending;
    }

    switch (peerState) {
      case TransactionPeerState.active:
        return TransactionEditDecision.editPair;
      case TransactionPeerState.none:
      case TransactionPeerState.notApplicable:
        return TransactionEditDecision.editSelfOnly;
      case TransactionPeerState.deleted:
      case TransactionPeerState.missing:
      case TransactionPeerState.inconsistent:
        return TransactionEditDecision.inconsistentPair;
    }
  }
}
