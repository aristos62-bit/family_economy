// ============================================================
// FILE: session_cleanup_policy.dart
// Path: lib/core/utils/session_cleanup_policy.dart
// Ρόλος: Καθαρή πολιτική για την εκκαθάριση τοπικών δεδομένων
// σε αποσύνδεση ή διαγραφή λογαριασμού (AUD-016).
// - Χωρίς Flutter, Firebase ή I/O: ελέγχεται με unit tests.
// - Καμία γνώση σελίδων, providers ή UI.
// ============================================================

import 'dart:convert';

/// Τύπος εκκαθάρισης που εκκρεμεί.
enum SessionCleanupMode { logout, deletion }

/// Ενέργεια που πρέπει να εκτελεστεί στην επόμενη ψυχρή εκκίνηση.
enum SessionCleanupAction {
  none,
  cancelPending,
  clearCache,
  clearCacheAndPrefs,
}

/// Εκκρεμής εκκαθάριση: τύπος + uid χρήστη που αποσυνδέθηκε/διαγράφηκε.
class SessionCleanupPending {
  const SessionCleanupPending({required this.mode, required this.uid});

  final SessionCleanupMode mode;
  final String uid;
}

/// Πολιτική εκκαθάρισης τοπικών δεδομένων.
class SessionCleanupPolicy {
  SessionCleanupPolicy._();

  /// Έκδοση της εγγραφής pending στο SharedPreferences.
  static const int recordVersion = 1;

  /// Κλειδί της μίας και μοναδικής εγγραφής pending.
  static const String pendingKey = 'session_cleanup_pending_v1';

  /// Global κλειδιά που δεν διαγράφονται ποτέ από την εκκαθάριση.
  static const Set<String> preservedGlobalKeys = <String>{
    'theme_mode',
    'crypto_watched_ids',
    'firestore_legacy_web_cache_cleared_v1',
    pendingKey,
  };

  /// Κωδικοποίηση της pending εγγραφής σε JSON.
  static String encodePending(SessionCleanupPending pending) {
    return jsonEncode(<String, Object>{
      'v': recordVersion,
      // AUD-026: ρητό wire format, όχι `Enum.name`.
      'mode': switch (pending.mode) {
        SessionCleanupMode.logout => 'logout',
        SessionCleanupMode.deletion => 'deletion',
      },
      'uid': pending.uid,
    });
  }

  /// Αποκωδικοποίηση της pending εγγραφής.
  ///
  /// Επιστρέφει `null` για κενή/κατεστραμμένη εγγραφή, άγνωστη έκδοση,
  /// άγνωστο mode ή κενό uid.
  static SessionCleanupPending? decodePending(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final version = decoded['v'];
      if (version != recordVersion) return null;

      final modeName = decoded['mode'];
      if (modeName is! String) return null;

      final mode = switch (modeName) {
        'logout' => SessionCleanupMode.logout,
        'deletion' => SessionCleanupMode.deletion,
        _ => null,
      };
      if (mode == null) return null;

      final uid = decoded['uid'];
      if (uid is! String || uid.trim().isEmpty) return null;

      return SessionCleanupPending(mode: mode, uid: uid);
    } catch (_) {
      return null;
    }
  }

  /// Απόφαση για την εκκίνηση.
  ///
  /// - Χωρίς pending ή χωρίς επιβεβαιωμένο auth state → `none`.
  /// - Ίδιος χρήστης ακόμη συνδεδεμένος → `cancelPending` (το sign-out δεν
  ///   ολοκληρώθηκε).
  /// - Διαφορετικός/κανένας χρήστης → καθαρισμός cache, και για deletion
  ///   επιπλέον των per-uid προτιμήσεων.
  static SessionCleanupAction startupAction({
    required SessionCleanupPending? pending,
    required String? currentUid,
    required bool authConfirmed,
  }) {
    if (pending == null || !authConfirmed) return SessionCleanupAction.none;
    if (currentUid != null && currentUid == pending.uid) {
      return SessionCleanupAction.cancelPending;
    }
    return pending.mode == SessionCleanupMode.deletion
        ? SessionCleanupAction.clearCacheAndPrefs
        : SessionCleanupAction.clearCache;
  }

  /// Το Firestore cache καθαρίζεται μόνο εκτός Web (memory-only εκεί).
  static bool shouldClearFirestoreCache({required bool isWeb}) => !isWeb;

  /// Το κλειδί ανήκει στις per-uid προτιμήσεις του [uid];
  static bool isUserScopedKey(String key, String uid) {
    if (uid.trim().isEmpty) return false;
    if (preservedGlobalKeys.contains(key)) return false;

    if (key == 'chart_order_$uid') return true;
    if (key == 'chart_visibility_$uid') return true;
    if (key == 'excluded_accounts_$uid') return true;
    // AUD-009: σημάδι έμπιστης συσκευής (βιομετρικό fallback).
    if (key == 'trusted_device_$uid') return true;
    // E120: τοπικό journal κινήσεων που περιμένουν συγχρονισμό.
    if (key == 'offline_tx_journal_$uid') return true;
    // AUD-033: χρονόμετρο τελευταίας αυτόματης εκκαθάρισης tombstones.
    if (key == 'auto_cleanup_last_run_$uid') return true;

    // Περίοδοι γραφημάτων: graf1_period_{uid} … graf6_period_{uid}.
    const periodPrefix = 'graf';
    const periodInfix = '_period';
    final suffix = '_$uid';
    if (!key.startsWith(periodPrefix) || !key.endsWith(suffix)) return false;

    final middle = key.substring(
      periodPrefix.length,
      key.length - suffix.length,
    );
    if (!middle.endsWith(periodInfix)) return false;

    final chartNumber = middle.substring(0, middle.length - periodInfix.length);
    if (chartNumber.isEmpty) return false;
    return int.tryParse(chartNumber) != null;
  }

  /// Η pending εγγραφή αφαιρείται μόνο όταν ολοκληρώθηκε το απαιτούμενο
  /// στάδιο: logout → cache· deletion → cache και προτιμήσεις.
  static bool canRemovePending({
    required SessionCleanupMode mode,
    required bool cacheOk,
    required bool prefsOk,
  }) {
    return mode == SessionCleanupMode.deletion ? cacheOk && prefsOk : cacheOk;
  }

  /// Το deletion υπερισχύει του logout για τον ίδιο χρήστη.
  static SessionCleanupMode strongerMode(
    SessionCleanupMode existing,
    SessionCleanupMode incoming,
  ) {
    if (existing == SessionCleanupMode.deletion) return existing;
    return incoming;
  }
}
