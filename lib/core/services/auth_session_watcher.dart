// ============================================================
// FILE: auth_session_watcher.dart
// Path: lib/core/services/auth_session_watcher.dart
// Ρόλος: Αντίδραση σε αλλαγή auth state μετά την εκκίνηση (AUD-013).
// - Ακούει `idTokenChanges` και αποφασίζει μέσω `AuthSessionPolicy`.
// - `signedIn`: μόνο ενημέρωση `_trackedUid` — καμία πλοήγηση.
// - `expectedSignOut`: η έξοδος ξεκίνησε από την εφαρμογή.
// - `sessionExpired`: finishLogout(A) + πλοήγηση στο login· μετά detach lock.
// - `accountSwitched`: finishLogout(A) χωρίς signOut + πλοήγηση `AppStart`.
// - Post-frame πλοήγηση με retry αν ο navigator δεν είναι έτοιμος.
// ============================================================

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:family_economy/core/services/deletion_guard_service.dart';
import 'package:family_economy/core/services/session_cleanup_service.dart';
import 'package:family_economy/core/services/session_lock_service.dart';
import 'package:family_economy/core/utils/auth_session_policy.dart';
import 'package:family_economy/core/utils/debug_config.dart';

typedef AuthSessionUidStream = Stream<String?> Function();
typedef AuthSessionFinishLogout = Future<void> Function(String uid);

/// Επιστρέφει `true` αν η πλοήγηση έγινε· `false` αν ο navigator δεν είναι
/// ακόμη έτοιμος (ο watcher θα ξαναδοκιμάσει στο επόμενο frame).
typedef AuthSessionNavigationCallback = bool Function();

enum _AuthSessionNavigation { login, appStart }

/// Watcher αλλαγών auth state μετά την εκκίνηση (AUD-013).
class AuthSessionWatcher {
  AuthSessionWatcher({
    AuthSessionUidStream? uidStream,
    AuthSessionFinishLogout? finishLogout,
    void Function()? detachLock,
    Future<void> Function()? detachGuard,
  }) : _uidStream = uidStream ?? _defaultUidStream,
       _finishLogout =
           finishLogout ??
           ((uid) => SessionCleanupService.instance.finishLogout(uid)),
       _detachLock = detachLock ?? _defaultDetachLock,
       _detachGuard =
           detachGuard ?? (() => DeletionGuardService.instance.detach());

  static final AuthSessionWatcher instance = AuthSessionWatcher();

  static Stream<String?> _defaultUidStream() =>
      FirebaseAuth.instance.idTokenChanges().map((user) => user?.uid);

  static void _defaultDetachLock() => SessionLockService.instance.detach();

  final AuthSessionUidStream _uidStream;
  final AuthSessionFinishLogout _finishLogout;
  final void Function() _detachLock;
  final Future<void> Function() _detachGuard;

  /// Πλοήγηση στο login με μήνυμα λήξης συνεδρίας. `true` = έγινε.
  /// Το composition root (`main.dart`) το ορίζει, ώστε το `core/` να μη
  /// γνωρίζει σελίδες.
  AuthSessionNavigationCallback? onSessionExpired;

  /// Πλοήγηση στο `AppStart` μετά από αλλαγή λογαριασμού. `true` = έγινε.
  AuthSessionNavigationCallback? onAccountSwitched;

  StreamSubscription<String?>? _subscription;
  int _generation = 0;
  String? _trackedUid;
  String? _expectedSignOutUid;
  _AuthSessionNavigation? _pendingNavigation;
  bool _navigationScheduled = false;

  bool get isStarted => _subscription != null;

  @visibleForTesting
  String? get trackedUid => _trackedUid;

  @visibleForTesting
  String? get expectedSignOutUid => _expectedSignOutUid;

  /// Σημειώνει ότι ο [uid] αποσυνδέεται/διαγράφεται από την ίδια την
  /// εφαρμογή, ώστε η αλλαγή auth state να μη θεωρηθεί λήξη συνεδρίας.
  void markExpectedSignOut(String uid) {
    if (uid.trim().isEmpty) return;
    _expectedSignOutUid = uid;
  }

  /// Ακυρώνει το σημάδι όταν η auth ενέργεια απέτυχε και ο χρήστης μένει.
  void clearExpectedSignOut(String uid) {
    if (_expectedSignOutUid == uid) _expectedSignOutUid = null;
  }

  /// Ξεκινά την ακρόαση του auth stream· idempotent.
  void start() {
    if (_subscription != null) return;
    final generation = _generation;
    _subscription = _uidStream().listen(
      (uid) => unawaited(_onAuthChange(uid, generation)),
    );
    DebugConfig.print('auth session watcher: started');
  }

  /// Σταματά την ακρόαση και ακυρώνει εκκρεμή πλοήγηση (generation guard).
  void stop() {
    _generation++;
    final subscription = _subscription;
    _subscription = null;
    _trackedUid = null;
    _expectedSignOutUid = null;
    _pendingNavigation = null;
    _navigationScheduled = false;
    if (subscription != null) {
      unawaited(subscription.cancel());
    }
    DebugConfig.print('auth session watcher: stopped');
  }

  Future<void> _onAuthChange(String? nextUid, int generation) async {
    if (generation != _generation) return;

    final previousUid = _trackedUid;
    final action = AuthSessionPolicy.decide(
      trackedUid: previousUid,
      nextUid: nextUid,
      expectedSignOutUid: _expectedSignOutUid,
    );
    if (action == AuthSessionAction.none) return;

    // `_trackedUid` είναι πάντα ενημερωμένο, ανεξάρτητα από το await.
    _trackedUid = nextUid;
    if (nextUid == null ||
        action == AuthSessionAction.signedIn ||
        action == AuthSessionAction.accountSwitched) {
      _expectedSignOutUid = null;
    }

    DebugConfig.print(
      'auth session watcher: ${action.name} '
      'uid=${previousUid ?? '-'}→${nextUid ?? '-'}',
    );

    if (action == AuthSessionAction.signedIn ||
        action == AuthSessionAction.expectedSignOut) {
      return;
    }

    // AUD-013: το teardown του A δεν ακυρώνεται από νέο sign-in· μόνο το
    // `stop()` (generation) μπορεί να το σταματήσει.
    final previous = previousUid!;
    // Πριν από το cleanup: ο guard δεν πρέπει να ακούει τον παλιό χρήστη.
    try {
      await _detachGuard();
    } catch (e) {
      DebugConfig.print('⚠️ auth session watcher: detach guard failed: $e');
    }
    try {
      await _finishLogout(previous);
    } catch (e) {
      DebugConfig.print('⚠️ auth session watcher: finishLogout failed: $e');
    }
    if (generation != _generation) return;

    if (action == AuthSessionAction.sessionExpired) {
      _requestNavigation(_AuthSessionNavigation.login);
    } else if (action == AuthSessionAction.accountSwitched) {
      _requestNavigation(_AuthSessionNavigation.appStart);
    }
  }

  void _requestNavigation(_AuthSessionNavigation target) {
    // Το `accountSwitched` υπερισχύει εκκρεμούς πλοήγησης στο login.
    _pendingNavigation = target;
    _scheduleNavigationFrame(_generation);
  }

  void _scheduleNavigationFrame(int generation) {
    if (_navigationScheduled) return;
    _navigationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (generation != _generation) return;
      _navigationScheduled = false;
      _flushNavigation(generation);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _flushNavigation(int generation) {
    if (generation != _generation) return;
    final target = _pendingNavigation;
    if (target == null) return;

    final callback = switch (target) {
      _AuthSessionNavigation.login => onSessionExpired,
      _AuthSessionNavigation.appStart => onAccountSwitched,
    };
    if (callback == null) {
      _pendingNavigation = null;
      return;
    }

    bool navigated;
    try {
      navigated = callback();
    } catch (e) {
      DebugConfig.print('⚠️ auth session watcher: navigation failed: $e');
      _pendingNavigation = null;
      return;
    }

    if (!navigated) {
      _scheduleNavigationFrame(generation);
      return;
    }

    _pendingNavigation = null;
    // AUD-013: το lock αφαιρείται μετά την πλοήγηση, ώστε να μη φανούν
    // δεδομένα της παλιάς συνεδρίας πριν αντικατασταθεί η οθόνη.
    try {
      _detachLock();
    } catch (e) {
      DebugConfig.print('⚠️ auth session watcher: detach lock failed: $e');
    }
  }
}
