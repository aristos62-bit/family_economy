// ============================================================
// FILE: scheduled_check_policy.dart
// Path: lib/core/utils/scheduled_check_policy.dart
// Ρόλος: Καθαρές αποφάσεις για τον έλεγχο προγραμματισμένων κινήσεων
// και τη ροή διαλόγων αποτυχημένων κινήσεων (AUD-046).
// - Χωρίς Flutter binding, Firebase ή I/O: ελέγχεται με unit tests.
// ============================================================

class ScheduledCheckPolicy {
  ScheduledCheckPolicy._();

  /// Ασφαλής στιγμή για έναρξη ροής διαλόγων (1Α): ενεργή εφαρμογή,
  /// ξεκλείδωτη, χωρίς κάλυμμα, η Αρχική είναι η τρέχουσα διαδρομή και
  /// το ενεργό tab είναι η «Αρχική».
  static bool canShowDialogs({
    required bool resumed,
    required bool locked,
    required bool obscured,
    required bool routeIsCurrent,
    required bool onHomeTab,
  }) {
    return canContinueDialogs(
          resumed: resumed,
          locked: locked,
          obscured: obscured,
          onHomeTab: onHomeTab,
        ) &&
        routeIsCurrent;
  }

  /// Ασφαλής συνέχιση της ροής μετά από δικό μας διάλογο.
  ///
  /// Το `showDialog` Future ολοκληρώνεται στην αρχή του pop animation,
  /// οπότε η διαδρομή της Αρχικής μπορεί στιγμιαία να μην είναι current·
  /// αρκεί η εφαρμογή να είναι ενεργή/ξεκλείδωτη/ορατή στην «Αρχική».
  static bool canContinueDialogs({
    required bool resumed,
    required bool locked,
    required bool obscured,
    required bool onHomeTab,
  }) {
    return resumed && !locked && !obscured && onHomeTab;
  }

  /// Έναρξη ροής μόνο όταν υπάρχει εκκρεμότητα, δεν τρέχει ήδη ροή
  /// και η στιγμή είναι ασφαλής (καμία διπλή είσοδος).
  static bool shouldStartFlow({
    required bool pending,
    required bool running,
    required bool safe,
  }) {
    return pending && !running && safe;
  }

  /// Ανίχνευση μετάβασης offline → online (rising edge).
  static bool isOnlineRisingEdge({
    required bool wasOnline,
    required bool isOnline,
  }) {
    return !wasOnline && isOnline;
  }

  /// AUD-046-R4: ελάχιστο διάστημα μεταξύ ελέγχων που ξεκινούν από resume.
  static const Duration resumeCheckMinInterval = Duration(seconds: 30);

  /// AUD-046-R4: throttle στο resume — τα συχνά inactive→resumed
  /// (βιομετρικό, system dialogs, focus) δεν ξεκινούν νέο Firestore query.
  static bool shouldRunResumeCheck({
    required DateTime? lastCheckAt,
    required DateTime now,
  }) {
    if (lastCheckAt == null) return true;
    return now.difference(lastCheckAt) >= resumeCheckMinInterval;
  }

  /// Φίλτρο «Κλείσιμο» αποτυχίας αναφοράς (3Α): μία φορά ανά session.
  static bool shouldShowFailure({
    required String uuid,
    required bool isReferenceFailure,
    required Set<String> dismissedReferenceFailures,
  }) {
    return !(isReferenceFailure &&
        dismissedReferenceFailures.contains(uuid));
  }
}
