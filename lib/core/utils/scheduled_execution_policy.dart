// ============================================================
// FILE: scheduled_execution_policy.dart
// Path: lib/core/utils/scheduled_execution_policy.dart
// Ρόλος: Καθαρή πολιτική για εκτέλεση/ακύρωση/επαναπρογραμματισμό
//        προγραμματισμένων κινήσεων (AUD-022, AUD-045). Χωρίς Firebase, UI ή
//        providers.
//
// Αρχές:
// - due = τοπική ημέρα εκτέλεσης <= σημερινή τοπική ημέρα.
// - Μια μεταφορά είναι ζεύγος: 2 ενεργά legs ή καμία εκτέλεση.
// - Η ακύρωση δεν επιτρέπεται σε εκτελεσμένη ή μη ακέραιη μεταφορά.
// - Ο επαναπρογραμματισμός αφορά μόνο αποτυχημένη, ενεργή κίνηση και
//   μελλοντική ημερομηνία.
// ============================================================

import 'package:family_economy/core/utils/transaction_reference_policy.dart';


/// Γιατί μια προγραμματισμένη κίνηση δεν εκτελείται.
enum ScheduledSkipReason {
  /// Το doc δεν είναι προγραμματισμένο (ή έχει ήδη ολοκληρωθεί).
  notScheduled,

  /// Έχει ήδη εκτελεστεί (idempotent skip — π.χ. δεύτερο leg μεταφοράς).
  alreadyExecuted,

  /// Έχει ακυρωθεί (soft delete).
  deleted,

  /// Περιμένει απόφαση χρήστη μετά από αποτυχημένη εκτέλεση.
  executionFailed,

  /// Η ημερομηνία εκτέλεσης είναι μελλοντική.
  notDue,

  /// Λείπουν απαραίτητα πεδία ή είναι άκυρα.
  missingData,
}

/// Απόφαση ακύρωσης προγραμματισμένης κίνησης.
enum ScheduledCancelDecision {
  /// Επιτρέπεται η ακύρωση.
  cancelled,

  /// Έχει ήδη εκτελεστεί — δεν διαγράφεται.
  alreadyExecuted,

  /// Έχει ήδη ακυρωθεί.
  alreadyCancelled,

  /// Το doc δεν βρέθηκε.
  notFound,

  /// Το ζεύγος μεταφοράς δεν είναι ακέραιο — καμία μερική ακύρωση.
  inconsistentPair,
}

/// Απόφαση επαναπρογραμματισμού αποτυχημένης προγραμματισμένης κίνησης
/// (AUD-045).
enum ScheduledRescheduleDecision {
  /// Επιτρέπεται ο επαναπρογραμματισμός.
  rescheduled,

  /// Το doc δεν βρέθηκε.
  notFound,

  /// Έχει ήδη εκτελεστεί — δεν επαναπρογραμματίζεται.
  alreadyExecuted,

  /// Έχει ήδη ακυρωθεί (soft delete ή όχι πλέον προγραμματισμένη).
  alreadyCancelled,

  /// Δεν είναι πλέον αποτυχημένη κίνηση.
  notFailed,

  /// Το ζεύγος μεταφοράς δεν είναι ακέραιο ή δεν έχει αποτύχει ομοιόμορφα.
  inconsistentPair,

  /// Η νέα ημερομηνία δεν είναι μελλοντική ημέρα.
  notFuture,

  /// Αποτυχία αναφοράς (E120): το reschedule δεν τη διορθώνει.
  referenceFailure,
}

/// Ένα leg μεταφοράς, ανεξάρτητο από το Firestore schema.
class ScheduledTransferLeg {
  const ScheduledTransferLeg({
    required this.uuid,
    required this.groupId,
    required this.accountId,
    required this.amount,
    required this.isScheduled,
    required this.isExecuted,
    required this.isDeleted,
    this.executionFailed = false,
    this.annulledByAccountDeleted,
    this.peerUuid,
  });

  final String uuid;
  final String? groupId;
  final String? accountId;
  final double? amount;
  final bool isScheduled;
  final bool isExecuted;
  final bool isDeleted;
  final bool executionFailed;
  final String? annulledByAccountDeleted;
  final String? peerUuid;
}

/// Κανόνες χωρίς I/O — ελέγχονται με unit tests.
class ScheduledExecutionPolicy {
  ScheduledExecutionPolicy._();

  /// Ανοχή σύγκρισης ποσών (ίδια με την υπάρχουσα συμπεριφορά).
  static const double amountEpsilon = 0.005;

  /// Η τοπική ημερομηνία (χωρίς ώρα) μιας στιγμής.
  static DateTime localDay(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  /// Due σημαίνει: τοπική ημέρα εκτέλεσης <= σημερινή τοπική ημέρα.
  ///
  /// Η σύγκριση γίνεται σε επίπεδο ημερομηνίας, όχι διάρκειας, ώστε να
  /// συμπεριφέρεται σωστά σε αλλαγές ώρας (DST) και ζώνες ώρας.
  static bool isDue({
    required DateTime scheduledForDate,
    required DateTime now,
  }) {
    return !localDay(scheduledForDate).isAfter(localDay(now));
  }

  /// Ο πρώτος λόγος που μπλοκάρει την εκτέλεση, ή `null` αν είναι έτοιμη.
  ///
  /// Σειρά: deleted → already executed → not scheduled → failed → missing
  /// date → not due. Η σειρά κρατά το δεύτερο leg μιας μεταφοράς σε
  /// idempotent `alreadyExecuted` skip.
  static ScheduledSkipReason? executionBlockReason({
    required bool isScheduled,
    required bool isExecuted,
    required bool isDeleted,
    required bool executionFailed,
    required DateTime? scheduledForDate,
    required DateTime now,
  }) {
    if (isDeleted) return ScheduledSkipReason.deleted;
    if (isExecuted) return ScheduledSkipReason.alreadyExecuted;
    if (!isScheduled) return ScheduledSkipReason.notScheduled;
    if (executionFailed) return ScheduledSkipReason.executionFailed;
    if (scheduledForDate == null) return ScheduledSkipReason.missingData;
    if (!isDue(scheduledForDate: scheduledForDate, now: now)) {
      return ScheduledSkipReason.notDue;
    }
    return null;
  }

  /// Ακέραιο ζεύγος μεταφοράς;
  ///
  /// Απαιτεί ακριβώς 2 ενεργά (όχι deleted, όχι executed) legs με ίδιο
  /// group, αντίθετα πρόσημα, ίσο απόλυτο ποσό, διαφορετικούς λογαριασμούς,
  /// χωρίς annulled marker και σωστούς peer δείκτες (αν υπάρχουν).
  static bool isTransferPairIntact(
    ScheduledTransferLeg? current,
    ScheduledTransferLeg? peer,
  ) {
    if (current == null || peer == null) return false;
    if (current.uuid.isEmpty || current.uuid == peer.uuid) return false;
    if (current.isDeleted || peer.isDeleted) return false;
    if (current.isExecuted || peer.isExecuted) return false;
    if (!current.isScheduled || !peer.isScheduled) return false;

    final currentGroup = current.groupId?.trim() ?? '';
    final peerGroup = peer.groupId?.trim() ?? '';
    if (currentGroup.isEmpty || currentGroup != peerGroup) return false;

    final currentAmount = current.amount;
    final peerAmount = peer.amount;
    if (currentAmount == null || peerAmount == null) return false;
    if (currentAmount.abs() < amountEpsilon) return false;
    if (peerAmount.abs() < amountEpsilon) return false;
    if ((currentAmount > 0) == (peerAmount > 0)) return false;
    if ((currentAmount.abs() - peerAmount.abs()).abs() >= amountEpsilon) {
      return false;
    }

    final currentAccount = current.accountId?.trim() ?? '';
    final peerAccount = peer.accountId?.trim() ?? '';
    if (currentAccount.isEmpty || peerAccount.isEmpty) return false;
    if (currentAccount == peerAccount) return false;

    if (_hasAnnulledMarker(current) || _hasAnnulledMarker(peer)) return false;

    // Legacy transfers μπορεί να μην έχουν δείκτη· αν υπάρχει, πρέπει να
    // δείχνει στο άλλο leg (και όχι στον εαυτό του).
    if (!_peerPointerOk(current, peer)) return false;
    if (!_peerPointerOk(peer, current)) return false;

    return true;
  }

  /// Απόφαση ακύρωσης με βάση το κύριο doc και (για μεταφορές) το peer.
  static ScheduledCancelDecision cancelDecision({
    required bool exists,
    required bool isScheduled,
    required bool isExecuted,
    required bool isDeleted,
    required bool isTransfer,
    required ScheduledTransferLeg? currentLeg,
    required ScheduledTransferLeg? peerLeg,
  }) {
    if (!exists) return ScheduledCancelDecision.notFound;
    if (isExecuted) return ScheduledCancelDecision.alreadyExecuted;
    if (isDeleted) return ScheduledCancelDecision.alreadyCancelled;
    if (!isScheduled) return ScheduledCancelDecision.alreadyCancelled;

    if (isTransfer) {
      if (!isTransferPairIntact(currentLeg, peerLeg)) {
        return ScheduledCancelDecision.inconsistentPair;
      }
    }

    return ScheduledCancelDecision.cancelled;
  }

  /// Απόφαση επαναπρογραμματισμού με βάση το κύριο doc και (για μεταφορές)
  /// το peer.
  ///
  /// Σειρά: notFound → referenceFailure → alreadyExecuted → alreadyCancelled
  /// → notFailed → inconsistentPair → notFuture → rescheduled. Η σειρά
  /// διατηρεί την προτεραιότητα του E120 και εμποδίζει μερική εγγραφή.
  static ScheduledRescheduleDecision rescheduleDecision({
    required bool exists,
    required bool isScheduled,
    required bool isExecuted,
    required bool isDeleted,
    required bool executionFailed,
    required String? failureReason,
    required bool isTransfer,
    required ScheduledTransferLeg? currentLeg,
    required ScheduledTransferLeg? peerLeg,
    required DateTime newDate,
    required DateTime now,
  }) {
    if (!exists) return ScheduledRescheduleDecision.notFound;
    if (TransactionReferencePolicy.isReferenceFailureReason(failureReason)) {
      return ScheduledRescheduleDecision.referenceFailure;
    }
    if (isExecuted) return ScheduledRescheduleDecision.alreadyExecuted;
    if (isDeleted) return ScheduledRescheduleDecision.alreadyCancelled;
    if (!isScheduled) return ScheduledRescheduleDecision.alreadyCancelled;
    if (!executionFailed) return ScheduledRescheduleDecision.notFailed;

    if (isTransfer) {
      if (!isTransferPairIntact(currentLeg, peerLeg)) {
        return ScheduledRescheduleDecision.inconsistentPair;
      }
      if (!currentLeg!.executionFailed || !peerLeg!.executionFailed) {
        return ScheduledRescheduleDecision.inconsistentPair;
      }
    }

    if (!localDay(newDate).isAfter(localDay(now))) {
      return ScheduledRescheduleDecision.notFuture;
    }

    return ScheduledRescheduleDecision.rescheduled;
  }

  static bool _hasAnnulledMarker(ScheduledTransferLeg leg) {
    final marker = leg.annulledByAccountDeleted?.trim() ?? '';
    return marker.isNotEmpty;
  }

  static bool _peerPointerOk(
    ScheduledTransferLeg leg,
    ScheduledTransferLeg other,
  ) {
    final pointer = leg.peerUuid?.trim() ?? '';
    return pointer.isEmpty || pointer == other.uuid;
  }
}
