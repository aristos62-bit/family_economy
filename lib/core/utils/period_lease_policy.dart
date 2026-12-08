// ============================================================
// FILE: period_lease_policy.dart
// Path: lib/core/utils/period_lease_policy.dart
// Ρόλος: E118 — ιδιοκτησία listeners περιόδων με μετρητή κατόχων (lease).
// - Καμία εξάρτηση από Flutter, Firebase ή I/O.
// - Ο listener κλείνει μόνο όταν φύγει ο τελευταίος κάτοχος του κλειδιού.
// ============================================================

/// Ειδοποίηση όταν ένα lease απελευθερώνεται.
///
/// [remainingHolders] είναι οι κάτοχοι που έμειναν (0 όταν έφυγε ο
/// τελευταίος) και [isLast] αληθές μόνο στην τελευταία απελευθέρωση.
typedef PeriodLeaseReleaseCallback = void Function(
  String key,
  int remainingHolders,
  bool isLast,
);

/// Μετρητής κατόχων ανά κλειδί περιόδου.
///
/// Κάθε ενεργός καταναλωτής (σελίδα/γράφημα) κρατά ένα [PeriodLease] για το
/// κλειδί του. Δύο καταναλωτές με το ίδιο κλειδί αυξάνουν τον μετρητή σε 2·
/// το πρώτο release δεν κλείνει τον listener.
class PeriodLeasePolicy {
  PeriodLeasePolicy({this.onRelease});

  /// Καλείται σε κάθε πραγματικό release (όχι σε διπλό release).
  final PeriodLeaseReleaseCallback? onRelease;

  final Map<String, int> _holders = {};

  /// Δημιουργεί νέο lease για το [key] και αυξάνει τον μετρητή.
  PeriodLease acquire(String key) {
    _holders[key] = (_holders[key] ?? 0) + 1;
    return PeriodLease._(this, key);
  }

  /// Μειώνει τον μετρητή του [key].
  ///
  /// Επιστρέφει `true` μόνο όταν ο μετρητής έφτασε στο 0. Άγνωστο κλειδί
  /// (π.χ. μετά από [releaseAll]) επιστρέφει `false` χωρίς ειδοποίηση.
  bool release(String key) {
    final count = _holders[key];
    if (count == null) return false;

    if (count <= 1) {
      _holders.remove(key);
      onRelease?.call(key, 0, true);
      return true;
    }

    final remaining = count - 1;
    _holders[key] = remaining;
    onRelease?.call(key, remaining, false);
    return false;
  }

  /// Πόσοι κάτοχοι κρατούν το [key] αυτή τη στιγμή.
  int holdersOf(String key) => _holders[key] ?? 0;

  /// Δεν υπάρχει ενεργός κάτοχος για κανένα κλειδί.
  bool get isEmpty => _holders.isEmpty;

  /// Καθαρίζει όλους τους μετρητές (logout / dispose).
  ///
  /// Τα leases που εκκρεμούν γίνονται inert: το επόμενο release τους δεν
  /// βρίσκει κλειδί και δεν επηρεάζει νέους κατόχους.
  void releaseAll() {
    _holders.clear();
  }
}

/// Χειριστής που κρατά μια σελίδα για ένα κλειδί περιόδου.
///
/// Το [release] είναι ασφαλές και μετά το dispose του provider· η εσωτερική
/// σημαία κάνει το διπλό release no-op.
class PeriodLease {
  PeriodLease._(this._policy, this.key);

  final PeriodLeasePolicy _policy;
  final String key;

  bool _released = false;

  bool get isReleased => _released;

  /// Απελευθερώνει το lease. Επιστρέφει `true` αν ήταν ο τελευταίος κάτοχος.
  bool release() {
    if (_released) return false;
    _released = true;
    return _policy.release(key);
  }
}
