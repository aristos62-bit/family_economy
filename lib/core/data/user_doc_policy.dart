// ============================================================
// FILE: user_doc_policy.dart
// Path: lib/core/data/user_doc_policy.dart
// Ρόλος: Καθαρός κανόνας για την εξασφάλιση του user document.
// - Καμία εξάρτηση από Firebase ή Flutter.
// - Αποφασίζει μόνο το επόμενο βήμα· η I/O μένει στο AuthService.
// ============================================================

/// Επόμενο βήμα για το user document κατά την είσοδο.
enum UserDocAction {
  /// Το cache έχει το doc — καμία κλήση δικτύου.
  cacheHit,

  /// Το cache δεν το έχει και δεν είμαστε επιβεβαιωμένα offline.
  readServer,

  /// Ο server επιβεβαίωσε ότι το doc υπάρχει.
  exists,

  /// Ο server επιβεβαίωσε ότι το doc λείπει — επιτρέπεται εγγραφή.
  create,

  /// Καμία εγγραφή: offline ή timeout.
  skipOffline,

  /// Καμία εγγραφή: άλλο σφάλμα (π.χ. permission-denied).
  skipError,
}

/// Αποτέλεσμα της ροής, όπως το βλέπει η οθόνη εισόδου.
enum UserDocOutcome {
  exists,
  created,
  skippedOffline,
  skippedError,

  /// SEC-005: το doc έχει `deleted: true` → ημιτελής διαγραφή, κλείδωμα.
  deletionPending,

  /// SEC-008: ο server αρνήθηκε τη δημιουργία (allow-list).
  createDenied,
}

/// AUD-006-R1: γιατί αρνήθηκε ο server τη δημιουργία του user document.
enum CreateDeniedKind {
  /// Το doc δημιουργήθηκε στο μεταξύ από άλλη συσκευή (race).
  race,

  /// Γνήσια άρνηση: ο server αρνήθηκε και το doc δεν υπάρχει.
  denied,

  /// Η επανάγνωση μετά την άρνηση απέτυχε — fail closed.
  unverified,
}

/// SEC-007: είδος αποτυχίας εγγραφής — καθορίζει το μήνυμα προς τον χρήστη.
enum WriteErrorKind {
  /// Δεν υπάρχει δίκτυο — η εγγραφή μένει στην τοπική ουρά.
  offline,

  /// Οι κανόνες ασφαλείας αρνήθηκαν την εγγραφή.
  denied,

  /// Οποιοδήποτε άλλο σφάλμα.
  other,
}

/// E64: ο κανόνας «τι κάνουμε με το user document» χωρίς I/O.
class UserDocPolicy {
  UserDocPolicy._();

  /// Ίδιο όριο με το E5 (`onboarding_service.dart`).
  static const Duration serverTimeout = Duration(seconds: 8);

  /// SEC-008: μήνυμα όταν ο server αρνείται τη δημιουργία λογαριασμού.
  static const String createDeniedMessage =
      'Η δημιουργία λογαριασμού δεν επιτρέπεται. Επικοινωνήστε με τον διαχειριστή.';

  /// Ίδια λίστα με το E5 (`onboarding_service.dart`).
  static const Set<String> offlineCodes = <String>{
    'unavailable',
    'deadline-exceeded',
    'network-request-failed',
  };

  /// true όταν ο κωδικός σημαίνει «δεν έχουμε δίκτυο».
  static bool isOfflineCode(String? code) =>
      code != null && offlineCodes.contains(code);

  /// SEC-008: ο server αρνήθηκε την εγγραφή λόγω κανόνων ασφαλείας.
  static bool isPermissionDeniedCode(String? code) =>
      code == 'permission-denied';

  /// SEC-007: ταξινομεί μια αποτυχία εγγραφής για το σωστό μήνυμα.
  static WriteErrorKind writeErrorKind(String? code) {
    if (isOfflineCode(code)) return WriteErrorKind.offline;
    if (isPermissionDeniedCode(code)) return WriteErrorKind.denied;
    return WriteErrorKind.other;
  }

  /// SEC-005: το user doc σημαδεύτηκε για διαγραφή (`deleted: true`).
  /// Είναι το μόνο σημείο αλήθειας για το marker — το χρησιμοποιεί και
  /// το `AccountDeletionPolicy`.
  static bool isDeletionPending(Map<String, dynamic>? data) =>
      data?['deleted'] == true;

  /// AUD-006-R1: ταξινομεί το `permission-denied` μετά την επανάγνωση.
  /// `rereadExists == null` σημαίνει ότι η επανάγνωση απέτυχε.
  static CreateDeniedKind classifyCreateDenied({required bool? rereadExists}) {
    if (rereadExists == null) return CreateDeniedKind.unverified;
    return rereadExists ? CreateDeniedKind.race : CreateDeniedKind.denied;
  }

  /// Απόφαση μετά την ανάγνωση του τοπικού cache.
  static UserDocAction afterCache({
    required bool cacheExists,
    required bool confirmedOffline,
  }) {
    if (cacheExists) return UserDocAction.cacheHit;
    if (confirmedOffline) return UserDocAction.skipOffline;
    return UserDocAction.readServer;
  }

  /// Απόφαση μετά την απάντηση του server.
  static UserDocAction afterServer({required bool serverExists}) {
    return serverExists ? UserDocAction.exists : UserDocAction.create;
  }

  /// Απόφαση μετά από αποτυχία (timeout ή σφάλμα Firestore).
  static UserDocAction afterFailure({
    required bool timedOut,
    required String? code,
  }) {
    if (timedOut || isOfflineCode(code)) {
      return UserDocAction.skipOffline;
    }
    return UserDocAction.skipError;
  }
}

/// Γ: όρια πεδίων — ίδια με τους κανόνες Firestore.
class FieldLimits {
  FieldLimits._();

  static const int displayName = 120;
  static const int username = 120;
  static const int accountName = 120;
  static const int transactionNotes = 500;
}
