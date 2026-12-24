// ============================================================
// FILE: message_policy.dart
// Path: lib/core/utils/message_policy.dart
// Ρόλος: Μία πολιτική για όλα τα μηνύματα προς χρήστη (L11).
// Καθαρή λογική — χωρίς BuildContext / ScaffoldMessenger.
// ============================================================

import 'package:material_ui/material_ui.dart';

import '../errors/user_message_exception.dart';
import '../theme/ui_tokens.dart';
import 'amount_parser.dart';
import 'currency_formatter.dart';
import 'offline_transaction_journal.dart';
import 'transaction_reference_policy.dart';

/// Οι τέσσερις τύποι μηνυμάτων της εφαρμογής.
enum MessageKind { success, info, warning, error }

/// Έτοιμο προς εμφάνιση μήνυμα: κείμενο, χρώματα, εικονίδιο, χρόνος.
class MessageSpec {
  const MessageSpec({
    required this.text,
    required this.kind,
    required this.duration,
    required this.background,
    required this.foreground,
    required this.icon,
    required this.persist,
  });

  final String text;
  final MessageKind kind;
  final Duration duration;
  final Color background;
  final Color foreground;
  final IconData icon;
  final bool persist;
}

/// Κεντρικοί κανόνες για χρόνους, χρώματα, contrast και ασφαλή κείμενα.
class MessagePolicy {
  MessagePolicy._();

  static const Duration successDuration = Duration(seconds: 3);
  static const Duration infoDuration = Duration(seconds: 3);
  static const Duration warningDuration = Duration(seconds: 5);
  static const Duration errorDuration = Duration(seconds: 6);

  /// Πάνω από 600 logical pixels το SnackBar περιορίζεται σε 560.
  static const double wideBreakpoint = 600;
  static const double wideWidth = 560;

  static const String genericError = 'Κάτι πήγε στραβά. Δοκιμάστε ξανά.';

  /// E168: μπλοκάρισμα ενέργειας όταν δεν υπάρχει σύνδεση.
  static String offlineBlocked(String action) =>
      'Εκτός σύνδεσης — δεν είναι δυνατή η $action.';

  /// AUD-013: η συνεδρία τερματίστηκε εκτός εφαρμογής.
  static const String sessionExpired =
      'Η συνεδρία έληξε. Συνδεθείτε ξανά.';

  /// SEC-007: οι κανόνες Firestore αρνήθηκαν την εγγραφή.
  static const String writeDenied =
      'Η αλλαγή δεν αποθηκεύτηκε. Ελέγξτε τα στοιχεία και δοκιμάστε ξανά.';

  /// AUD-021: η εγγραφή έμεινε στην τοπική ουρά και θα συγχρονιστεί.
  static const String writeQueued =
      'Η αλλαγή καταχωρήθηκε τοπικά και θα συγχρονιστεί μόλις υπάρξει σύνδεση.';

  /// AUD-047: στο Web η ουρά είναι memory-only — ειλικρινής προειδοποίηση.
  static const String queuedWebWarning =
      'Προσοχή: αν κλείσετε ή ανανεώσετε τη σελίδα πριν σταλεί, '
      'δεν θα καταχωρηθεί.';

  /// AUD-047: διάρκεια του Web queued warning — όχι persist, για να μην
  /// μπλοκάρει την ουρά μηνυμάτων του root messenger.
  static const Duration queuedWebWarningDuration = Duration(seconds: 8);

  /// E171: η υπενθύμιση αποθηκεύτηκε αλλά ο τοπικός προγραμματισμός απέτυχε.
  static const String notificationNotScheduled =
      'Η υπενθύμιση αποθηκεύτηκε, αλλά δεν προγραμματίστηκε ειδοποίηση. '
      'Ελέγξτε τις άδειες ειδοποιήσεων.';

  /// AUD-047: μήνυμα queued ανά πλατφόρμα/ανάγκη επαλήθευσης.
  static String queuedMessage({
    required bool isWeb,
    required bool verification,
  }) {
    final base = verification
        ? TransactionReferencePolicy.verificationMessage
        : writeQueued;
    return isWeb ? '$base $queuedWebWarning' : base;
  }

  /// AUD-047: τίτλος/υπόδειξη/κουμπί του banner μη ολοκληρωμένων κινήσεων.
  static const String rejectedBannerTitle = 'Μη ολοκληρωμένες κινήσεις';
  static const String rejectedBannerHint =
      'Ελέγξτε τις Κινήσεις και καταχωρίστε τις ξανά. '
      'Η επιβεβαίωση ισχύει για όλες τις ειδοποιήσεις.';
  static const String rejectedBannerAction = 'Κατάλαβα';

  static String rejectedBannerSubtitle(int count) => count == 1
      ? 'Μία κίνηση δεν καταχωρήθηκε.'
      : '$count κινήσεις δεν καταχωρήθηκαν.';

  static String rejectedBannerMore(int remaining) => '+$remaining ακόμη';

  /// AUD-047: γραμμή ανά απορριφθείσα εγγραφή journal.
  static String rejectedEntryLine(OfflineTransactionJournalEntry entry) {
    final base = switch (entry.kind) {
      OfflineTransactionJournalKind.delete =>
        'Η διαγραφή δεν ολοκληρώθηκε· η κίνηση εξακολουθεί να υπάρχει.',
      OfflineTransactionJournalKind.create => 'Η καταχώρηση δεν ολοκληρώθηκε.',
      OfflineTransactionJournalKind.edit =>
        'Η επεξεργασία δεν αποθηκεύτηκε.',
      OfflineTransactionJournalKind.scheduledCreate =>
        'Η προγραμματισμένη κίνηση δεν καταχωρήθηκε.',
    };
    if (entry.kind == OfflineTransactionJournalKind.delete) return base;
    final reason = switch (entry.rejectReason) {
      null => null,
      OfflineTransactionRejectReason.categoryMissing =>
        'η κατηγορία δεν υπάρχει πλέον',
      OfflineTransactionRejectReason.categoryDeleted =>
        'η κατηγορία έχει διαγραφεί',
      OfflineTransactionRejectReason.subcategoryMissing =>
        'η υποκατηγορία δεν υπάρχει πλέον',
      OfflineTransactionRejectReason.subcategoryDeleted =>
        'η υποκατηγορία έχει διαγραφεί',
      OfflineTransactionRejectReason.unknown => 'άγνωστη αιτία',
    };
    return reason == null ? base : '$base ($reason)';
  }

  /// AUD-039: αμφίσημη online αποτυχία (timeout/δίκτυο) — δεν ξέρουμε αν
  /// γράφτηκε· η λίστα επαναφορτώνεται και δεν στέλνεται offline batch.
  static const String writeUnconfirmed =
      'Η αλλαγή δεν επιβεβαιώθηκε. Ελέγξτε τη λίστα και δοκιμάστε ξανά.';

  /// AUD-039: η κίνηση διαγράφηκε στο μεταξύ από άλλη συσκευή.
  static const String transactionAlreadyDeleted =
      'Η κίνηση έχει ήδη διαγραφεί.';

  /// AUD-039: εκκρεμής προγραμματισμένη — διαγραφή/επεξεργασία από τη λίστα.
  static const String scheduledDeleteNotAllowed =
      'Η κίνηση είναι προγραμματισμένη· ακυρώστε την πρώτα.';

  /// AUD-039: τα δύο σκέλη μεταφοράς δεν ταιριάζουν — καμία αλλαγή.
  static const String transferInconsistentPair =
      'Η μεταφορά δεν είναι συνεπής· δεν έγινε καμία αλλαγή.';

  /// AUD-040/058: προγραμματισμένες κινήσεις — ακύρωση (μόνο online).
  static const String scheduledNotEditable =
      'Οι προγραμματισμένες κινήσεις δεν επεξεργάζονται· ακυρώστε και '
      'δημιουργήστε νέα';
  static const String scheduledCancelNeedsConnection =
      'Η ακύρωση απαιτεί σύνδεση. Δοκιμάστε ξανά όταν συνδεθείτε.';
  static const String scheduledRescheduleNeedsConnection =
      'Ο επαναπρογραμματισμός απαιτεί σύνδεση. Δοκιμάστε ξανά όταν '
      'συνδεθείτε.';
  static const String scheduledCancelled = 'Η κίνηση ακυρώθηκε επιτυχώς';
  static const String scheduledAlreadyExecuted =
      'Η κίνηση έχει ήδη εκτελεστεί και δεν μπορεί να ακυρωθεί.';
  static const String scheduledAlreadyCancelled = 'Η κίνηση έχει ήδη ακυρωθεί.';
  static const String scheduledNotFound = 'Η κίνηση δεν βρέθηκε.';
  static const String scheduledInconsistentPair =
      'Η μεταφορά δεν είναι συνεπής· δεν έγινε καμία αλλαγή.';
  static const String scheduledCancelError = 'Σφάλμα κατά την ακύρωση';

  /// AUD-045: επαναπρογραμματισμός αποτυχημένης προγραμματισμένης κίνησης.
  static const String scheduledRescheduleAlreadyExecuted =
      'Η κίνηση έχει ήδη εκτελεστεί και δεν μπορεί να επαναπρογραμματιστεί.';
  static const String scheduledNotFailed =
      'Η κίνηση δεν είναι πλέον αποτυχημένη και δεν χρειάζεται '
      'επαναπρογραμματισμό.';
  static const String scheduledNotFuture =
      'Επιλέξτε μελλοντική ημερομηνία.';
  static String scheduledRescheduledFor(String date) =>
      'Η κίνηση προγραμματίστηκε για $date';

  /// E106: η κενή φόρμα δεν σβήνει προϋπολογισμό.
  static const String budgetNothingToSave =
      'Δεν υπάρχει ποσό για αποθήκευση. Συμπληρώστε τουλάχιστον ένα ποσό.';

  /// Η αναφορά ζητήθηκε πριν έρθει το snapshot της περιόδου (stats_page).
  static const String periodStillLoading =
      'Οι κινήσεις της περιόδου φορτώνουν ακόμη. Δοκιμάστε ξανά σε λίγο.';

  /// AUD-035: ενιαίο μήνυμα μορφής αριθμού.
  static const String invalidNumberFormat =
      'Λανθασμένη Μορφή Αριθμού';

  static const String numberRequired = 'Συμπληρώστε ένα ποσό.';
  static const String numberNegative = 'Το ποσό δεν μπορεί να είναι αρνητικό.';
  static const String numberZero =
      'Το ποσό πρέπει να είναι μεγαλύτερο από μηδέν.';

  /// AUD-036: στόχος εξοικονόμησης (1–50).
  static const String savingsGoalRange =
      'Ο στόχος εξοικονόμησης πρέπει να είναι μεταξύ 1% και 50%.';

  /// AUD-034: μη αναγνώσιμο αποθηκευμένο ποσό — καμία επαναφορά.
  static const String restoreUnreadableAmount =
      'Δεν είναι δυνατή η επαναφορά: υπάρχει μη αναγνώσιμο ποσό στα '
      'αποθηκευμένα δεδομένα. Δεν άλλαξε τίποτα.';

  static String numberTooManyDecimals(int maxDecimals) =>
      maxDecimals <= 0
          ? 'Δεν επιτρέπονται δεκαδικά ψηφία.'
          : 'Επιτρέπονται έως $maxDecimals δεκαδικά ψηφία.';

  static String numberBelowMinimum(double min, int maxDecimals) =>
      'Το ελάχιστο είναι ${_bound(min, maxDecimals)}.';

  static String numberAboveMaximum(double max, int maxDecimals) =>
      'Το μέγιστο είναι ${_bound(max, maxDecimals)}.';

  static String _bound(double value, int maxDecimals) =>
      CurrencyFormatter.formatForInput(
        value,
        decimalDigits: maxDecimals,
        trimTrailingZeros: true,
      );

  /// Μετάφραση [AmountInvalid] σε μήνυμα για τον χρήστη.
  static String amountError(AmountParseResult result, AmountFieldPolicy policy) {
    if (result is! AmountInvalid) return '';

    switch (result.error) {
      case AmountError.required:
        return numberRequired;
      case AmountError.format:
        return invalidNumberFormat;
      case AmountError.tooManyDecimals:
        return numberTooManyDecimals(policy.maxDecimals);
      case AmountError.negative:
        return numberNegative;
      case AmountError.zero:
        return numberZero;
      case AmountError.belowMinimum:
        return numberBelowMinimum(policy.minValue ?? 0, policy.maxDecimals);
      case AmountError.aboveMaximum:
        return numberAboveMaximum(policy.maxValue ?? 0, policy.maxDecimals);
    }
  }

  static const String _tagsEmptyName =
      'Το όνομα του tag δεν μπορεί να είναι κενό';
  static final RegExp _tagsDuplicate = RegExp(r'^Το tag ".*" υπάρχει ήδη$');

  static MessageSpec build(
    MessageKind kind,
    String text,
    Brightness brightness, {
    bool hasAction = false,
    bool? persist,
    Duration? duration,
  }) {
    final background = backgroundFor(kind, brightness);
    return MessageSpec(
      text: text,
      kind: kind,
      duration: duration ?? durationFor(kind),
      background: background,
      foreground: foregroundFor(background),
      icon: iconFor(kind),
      persist: persist ?? hasAction,
    );
  }

  static Duration durationFor(MessageKind kind) {
    switch (kind) {
      case MessageKind.success:
        return successDuration;
      case MessageKind.info:
        return infoDuration;
      case MessageKind.warning:
        return warningDuration;
      case MessageKind.error:
        return errorDuration;
    }
  }

  static Color backgroundFor(MessageKind kind, Brightness brightness) {
    switch (kind) {
      case MessageKind.success:
        return ColorsUI.getSuccess(brightness);
      case MessageKind.info:
        return ColorsUI.getInfo(brightness);
      case MessageKind.warning:
        return ColorsUI.getWarning(brightness);
      case MessageKind.error:
        return ColorsUI.getError(brightness);
    }
  }

  /// Μαύρο ή λευκό — ό,τι δίνει μεγαλύτερη αντίθεση στο [background].
  static Color foregroundFor(Color background) {
    final whiteContrast = ColorsUI.contrastRatio(Colors.white, background);
    final blackContrast = ColorsUI.contrastRatio(Colors.black, background);
    return whiteContrast >= blackContrast ? Colors.white : Colors.black;
  }

  static IconData iconFor(MessageKind kind) {
    switch (kind) {
      case MessageKind.success:
        return Icons.check_circle_outline;
      case MessageKind.info:
        return Icons.info_outline;
      case MessageKind.warning:
        return Icons.warning_amber_rounded;
      case MessageKind.error:
        return Icons.error_outline;
    }
  }

  /// `null` = κινητό/στενή οθόνη· 560 = desktop/web.
  static double? widthFor(double screenWidth) =>
      screenWidth > wideBreakpoint ? wideWidth : null;

  static String actionError(String action) =>
      'Αποτυχία $action. Δοκιμάστε ξανά.';

  /// Μόνο ό,τι έχει δηλωθεί ρητά ως φιλικό προς χρήστη περνά.
  static String fromError(Object error, {required String action}) {
    if (error is UserMessageException) {
      final message = error.message.trim();
      if (message.isNotEmpty) return message;
    }
    return actionError(action);
  }

  /// Allowlist για τα δύο γνωστά μηνύματα του `TagsProvider`.
  static String fromProvider(String? message, {required String action}) {
    if (message == null) return actionError(action);
    if (message == _tagsEmptyName) return message;
    if (_tagsDuplicate.hasMatch(message)) return message;
    return actionError(action);
  }
}
