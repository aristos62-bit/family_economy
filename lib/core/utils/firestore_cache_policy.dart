// ============================================================
// FILE: firestore_cache_policy.dart
// Path: lib/core/utils/firestore_cache_policy.dart
// Ρόλος: Καθαρή πολιτική για το τοπικό cache του Firestore (AUD-014).
// - Χωρίς Flutter, Firebase ή I/O: ελέγχεται με unit tests.
// ============================================================

/// Πολιτική τοπικού cache του Firestore ανά πλατφόρμα.
///
/// Στο Web το cache είναι memory-only: τα οικονομικά δεδομένα δεν
/// γράφονται σε IndexedDB και χάνονται με το reload. Σε Android/Windows
/// διατηρείται η offline-first συμπεριφορά, με ανώτατο όριο 100 MB.
class FirestoreCachePolicy {
  FirestoreCachePolicy._();

  /// Ανώτατο επιτρεπτό όριο του SDK (100 MB).
  ///
  /// Το `Settings` δέχεται 1 MB–100 MB· το `CACHE_SIZE_UNLIMITED`
  /// αφαιρεί το όριο και αφήνει το cache να μεγαλώνει χωρίς φραγή.
  static const int cacheSizeBytes = 104857600;

  /// Ελάχιστο επιτρεπτό όριο του SDK (1 MB) — χρήσιμο για έλεγχο.
  static const int minCacheSizeBytes = 1048576;

  /// Κλειδί SharedPreferences για τον one-time καθαρισμό της παλιάς
  /// Web cache (IndexedDB) μετά την αναβάθμιση σε memory-only.
  static const String legacyWebCacheClearedKey =
      'firestore_legacy_web_cache_cleared_v1';

  /// Persistent cache μόνο εκτός Web.
  static bool persistenceEnabled({required bool isWeb}) => !isWeb;

  /// One-time cleanup μόνο στο Web, όταν το flag δεν έχει γραφτεί.
  static bool shouldClearLegacyWebCache({
    required bool isWeb,
    required bool flagSet,
  }) {
    if (!isWeb) return false;
    return !flagSet;
  }
}
