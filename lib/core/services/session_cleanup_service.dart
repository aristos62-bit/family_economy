// ============================================================
// FILE: session_cleanup_service.dart
// Path: lib/core/services/session_cleanup_service.dart
// Ρόλος: Εκτέλεση της πολιτικής εκκαθάρισης τοπικών δεδομένων
// σε αποσύνδεση/διαγραφή λογαριασμού (AUD-016).
// - Best-effort: καμία αποτυχία δεν μπλοκάρει την εφαρμογή.
// - Το cache καθαρίζεται στην επόμενη ψυχρή εκκίνηση, πριν από την
//   πρώτη ανάγνωση Firestore.
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/session_cleanup_policy.dart';
import 'package:family_economy/services/notifications_service.dart';
import 'package:family_economy/services/scheduled_transactions_service.dart';

typedef SessionCleanupPrefsLoader = Future<SharedPreferences> Function();
typedef SessionCleanupUidReader = String? Function();
typedef SessionCleanupCacheClearer = Future<void> Function();
typedef SessionCleanupNotificationsCleaner = Future<void> Function();
typedef SessionCleanupCallbacksResetter = void Function();

/// Υπηρεσία εκκαθάρισης τοπικών δεδομένων συνεδρίας.
class SessionCleanupService {
  SessionCleanupService({
    this.isWeb = kIsWeb,
    SessionCleanupPrefsLoader? prefsLoader,
    SessionCleanupUidReader? currentUid,
    SessionCleanupCacheClearer? clearCache,
    SessionCleanupNotificationsCleaner? cancelNotifications,
    SessionCleanupCallbacksResetter? resetCallbacks,
  }) : _prefsLoader = prefsLoader ?? SharedPreferences.getInstance,
       _currentUid = currentUid ?? _readCurrentUid,
       _clearCache =
           clearCache ?? (() => FirebaseFirestore.instance.clearPersistence()),
       _cancelNotifications = cancelNotifications ?? _cancelAllNotifications,
       _resetCallbacks = resetCallbacks ?? _resetGlobalCallbacks;

  static final SessionCleanupService instance = SessionCleanupService();

  static const Duration _prefsTimeout = Duration(seconds: 2);
  static const Duration _cacheTimeout = Duration(seconds: 5);

  final bool isWeb;
  final SessionCleanupPrefsLoader _prefsLoader;
  final SessionCleanupUidReader _currentUid;
  final SessionCleanupCacheClearer _clearCache;
  final SessionCleanupNotificationsCleaner _cancelNotifications;
  final SessionCleanupCallbacksResetter _resetCallbacks;

  static String? _readCurrentUid() => FirebaseAuth.instance.currentUser?.uid;

  static Future<void> _cancelAllNotifications() async {
    final notifications = NotificationsService();
    await notifications.initialize(requestPermissions: false);
    await notifications.cancelAllNotifications();
  }

  static void _resetGlobalCallbacks() {
    NotificationsService().onTap = null;
    ScheduledTransactionsService.lastExecutedCount = 0;
  }

  /// Γράφει την εκκρεμή εκκαθάριση πριν από κάθε auth ενέργεια.
  ///
  /// Αν υπάρχει ήδη deletion για τον ίδιο uid, δεν υποβαθμίζεται σε logout.
  Future<void> markPending(SessionCleanupMode mode, String uid) async {
    if (uid.trim().isEmpty) return;

    try {
      final prefs = await _prefsLoader().timeout(_prefsTimeout);
      final existing = SessionCleanupPolicy.decodePending(
        prefs.getString(SessionCleanupPolicy.pendingKey),
      );
      final effective = existing != null && existing.uid == uid
          ? SessionCleanupPolicy.strongerMode(existing.mode, mode)
          : mode;

      await prefs
          .setString(
            SessionCleanupPolicy.pendingKey,
            SessionCleanupPolicy.encodePending(
              SessionCleanupPending(mode: effective, uid: uid),
            ),
          )
          .timeout(_prefsTimeout);
      DebugConfig.print('session cleanup: pending=${effective.name}');
    } catch (e) {
      DebugConfig.print('⚠️ session cleanup: mark pending failed: $e');
    }
  }

  /// Ακυρώνει την εκκρεμή εκκαθάριση (best-effort).
  Future<void> cancelPending() async {
    try {
      final prefs = await _prefsLoader().timeout(_prefsTimeout);
      await prefs
          .remove(SessionCleanupPolicy.pendingKey)
          .timeout(_prefsTimeout);
      DebugConfig.print('session cleanup: pending cancelled');
    } catch (e) {
      DebugConfig.print('⚠️ session cleanup: cancel pending failed: $e');
    }
  }

  /// AUD-033: υπάρχει εκκρεμής εκκαθάριση συνεδρίας που δεν ολοκληρώθηκε.
  ///
  /// Σε αδυναμία ανάγνωσης επιστρέφει `true` (συντηρητικό: skip auto purge).
  Future<bool> hasPendingCleanup() async {
    try {
      final prefs = await _prefsLoader().timeout(_prefsTimeout);
      final raw = prefs.getString(SessionCleanupPolicy.pendingKey);
      return raw != null && raw.trim().isNotEmpty;
    } catch (e) {
      DebugConfig.print('⚠️ session cleanup: pending check failed: $e');
      return true;
    }
  }

  /// Εκτελεί την εκκαθάριση στην ψυχρή εκκίνηση.
  ///
  /// Δεν πετάει ποτέ. Αν το auth state δεν επιβεβαιώθηκε ή κάποιο βήμα
  /// αποτύχει, το pending μένει για την επόμενη εκκίνηση.
  Future<void> runStartupCleanup({required bool authConfirmed}) async {
    if (!authConfirmed) {
      DebugConfig.startup('session cleanup: skipped (auth unconfirmed)');
      return;
    }

    late final SharedPreferences prefs;
    try {
      prefs = await _prefsLoader().timeout(_prefsTimeout);
    } catch (e) {
      DebugConfig.print('⚠️ session cleanup: prefs unavailable: $e');
      return;
    }

    final raw = prefs.getString(SessionCleanupPolicy.pendingKey);
    if (raw == null) return;

    final pending = SessionCleanupPolicy.decodePending(raw);
    if (pending == null) {
      DebugConfig.print('⚠️ session cleanup: invalid pending record removed');
      await _removePending(prefs);
      return;
    }

    final currentUid = _currentUid();
    final action = SessionCleanupPolicy.startupAction(
      pending: pending,
      currentUid: currentUid,
      authConfirmed: authConfirmed,
    );
    DebugConfig.startup(
      'session cleanup: action=${action.name} '
      'currentUser=${currentUid != null}',
    );

    var cacheOk = true;
    var prefsOk = true;

    switch (action) {
      case SessionCleanupAction.none:
        return;
      case SessionCleanupAction.cancelPending:
        await _removePending(prefs);
        DebugConfig.print('session cleanup: cancelled (same user)');
        return;
      case SessionCleanupAction.clearCache:
        cacheOk = await _clearCacheIfNeeded();
        break;
      case SessionCleanupAction.clearCacheAndPrefs:
        prefsOk = await _deleteUserPrefs(prefs, pending.uid);
        cacheOk = await _clearCacheIfNeeded();
        break;
    }

    if (SessionCleanupPolicy.canRemovePending(
      mode: pending.mode,
      cacheOk: cacheOk,
      prefsOk: prefsOk,
    )) {
      await _removePending(prefs);
      DebugConfig.print(
        'session cleanup: completed (cache=$cacheOk prefs=$prefsOk)',
      );
    } else {
      DebugConfig.print(
        'session cleanup: kept pending (cache=$cacheOk prefs=$prefsOk)',
      );
    }
  }

  /// Διαγράφει τις per-uid προτιμήσεις του [uid] (best-effort).
  ///
  /// Επιστρέφει `false` αν έστω μία αφαίρεση αποτύχει.
  Future<bool> deleteUserPrefs(String uid) async {
    if (uid.trim().isEmpty) return true;

    try {
      final prefs = await _prefsLoader().timeout(_prefsTimeout);
      return await _deleteUserPrefs(prefs, uid);
    } catch (e) {
      DebugConfig.print('⚠️ session cleanup: delete prefs failed: $e');
      return false;
    }
  }

  /// Άμεσος καθαρισμός ειδοποιήσεων και global callbacks μετά το auth op.
  Future<void> completeImmediateCleanup() async {
    try {
      await _cancelNotifications().timeout(_cacheTimeout);
      DebugConfig.print('session cleanup: notifications=ok');
    } catch (e) {
      DebugConfig.print('⚠️ session cleanup: notifications=$e');
    }

    try {
      _resetCallbacks();
      DebugConfig.print('session cleanup: callbacks reset');
    } catch (e) {
      DebugConfig.print('⚠️ session cleanup: callbacks reset failed: $e');
    }
  }

  /// AUD-013: κοινή ακολουθία τερματισμού συνεδρίας (logout).
  Future<void> finishLogout(String uid) async {
    await markPending(SessionCleanupMode.logout, uid);
    await completeImmediateCleanup();
  }

  /// AUD-013: κοινή ακολουθία διαγραφής λογαριασμού (cache + prefs).
  Future<void> finishDeletion(String uid) async {
    await markPending(SessionCleanupMode.deletion, uid);
    await completeImmediateCleanup();
    await deleteUserPrefs(uid);
  }

  Future<bool> _clearCacheIfNeeded() async {
    if (!SessionCleanupPolicy.shouldClearFirestoreCache(isWeb: isWeb)) {
      return true;
    }

    try {
      await _clearCache().timeout(_cacheTimeout);
      DebugConfig.print('session cleanup: cache=ok');
      return true;
    } catch (e) {
      DebugConfig.print('⚠️ session cleanup: cache failed: $e');
      return false;
    }
  }

  Future<bool> _deleteUserPrefs(SharedPreferences prefs, String uid) async {
    var removed = 0;
    var ok = true;

    for (final key in prefs.getKeys().toList()) {
      if (!SessionCleanupPolicy.isUserScopedKey(key, uid)) continue;
      try {
        await prefs.remove(key).timeout(_prefsTimeout);
        removed++;
      } catch (e) {
        ok = false;
        DebugConfig.print('⚠️ session cleanup: remove key failed: $e');
      }
    }

    DebugConfig.print('session cleanup: prefs removed=$removed');
    return ok;
  }

  Future<void> _removePending(SharedPreferences prefs) async {
    try {
      await prefs
          .remove(SessionCleanupPolicy.pendingKey)
          .timeout(_prefsTimeout);
    } catch (e) {
      DebugConfig.print('⚠️ session cleanup: remove pending failed: $e');
    }
  }
}
