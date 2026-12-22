// ============================================================
// FILE: auth_session_policy.dart
// Path: lib/core/utils/auth_session_policy.dart
// Ρόλος: Καθαρή πολιτική αντίδρασης σε αλλαγή auth state μετά την
// εκκίνηση (AUD-013).
// - Χωρίς Flutter, Firebase ή I/O: ελέγχεται με unit tests.
// - Καμία γνώση σελίδων ή UI.
// ============================================================

/// Ενέργεια του watcher για μία αλλαγή auth state.
enum AuthSessionAction {
  /// Ίδιος χρήστης/κατάσταση — καμία ενέργεια.
  none,

  /// `null → uid`: μόνο καταγραφή uid· η σελίδα σύνδεσης πλοηγείται μόνη.
  signedIn,

  /// `uid → null` που ξεκίνησε η ίδια η εφαρμογή (signOut/delete/guard).
  expectedSignOut,

  /// `uid → null` χωρίς αναμενόμενη έξοδο: λήξη/ανάκληση συνεδρίας.
  sessionExpired,

  /// `uid A → uid B`: αλλαγή λογαριασμού χωρίς ενδιάμεσο `null`.
  accountSwitched,
}

/// Πολιτική μετάβασης auth state μετά την εκκίνηση (AUD-013).
class AuthSessionPolicy {
  AuthSessionPolicy._();

  /// Απόφαση για τη μετάβαση [trackedUid] → [nextUid].
  ///
  /// Το [expectedSignOutUid] είναι ο χρήστης για τον οποίο η εφαρμογή
  /// ξεκίνησε η ίδια αποσύνδεση/διαγραφή. Όταν η έξοδος αφορά αυτόν τον
  /// χρήστη δεν θεωρείται λήξη συνεδρίας.
  static AuthSessionAction decide({
    required String? trackedUid,
    required String? nextUid,
    required String? expectedSignOutUid,
  }) {
    if (trackedUid == nextUid) return AuthSessionAction.none;

    if (trackedUid == null) {
      return nextUid == null
          ? AuthSessionAction.none
          : AuthSessionAction.signedIn;
    }

    if (nextUid == null) {
      return expectedSignOutUid == trackedUid
          ? AuthSessionAction.expectedSignOut
          : AuthSessionAction.sessionExpired;
    }

    // Και οι δύο uid μη κενά και διαφορετικοί: αν ο παλιός χρήστης είχε
    // σημειωθεί ως αναμενόμενη έξοδος, πρόκειται για νέα σύνδεση (η σελίδα
    // σύνδεσης αναλαμβάνει την πλοήγηση).
    if (expectedSignOutUid == trackedUid) {
      return AuthSessionAction.signedIn;
    }
    return AuthSessionAction.accountSwitched;
  }
}
