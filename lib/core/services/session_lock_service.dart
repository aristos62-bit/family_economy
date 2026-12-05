// ============================================================
// FILE: session_lock_service.dart
// Path: lib/core/services/session_lock_service.dart
// Ρόλος: Κλείδωμα της εφαρμογής όταν επιστρέφει από background και
// ζήτημα βιομετρικού (E109).
// - Μία πηγή αλήθειας (`locked`) για το `LockGate`.
// - Μόνο τοπική ταυτοποίηση· καμία εγγραφή/ανάγνωση Firestore.
// - Idempotent attach/detach· ασφαλές όταν δεν υπάρχει χρήστης.
// ============================================================

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/services/biometric_auth_service.dart';
import 'package:family_economy/core/services/biometric_settings_service.dart';
import 'package:family_economy/core/utils/app_lock_policy.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/privacy_shield_policy.dart';

/// Η συνάρτηση ταυτοποίησης (αντικαταστάσιμη στα tests).
typedef AppUnlockAuthenticator = Future<bool> Function({required String reason});

class SessionLockService with WidgetsBindingObserver {
  SessionLockService._() {
    obscured.addListener(_onObscuredChanged);
  }

  static final SessionLockService instance = SessionLockService._();

  /// `true` όσο η εφαρμογή είναι κλειδωμένη.
  final ValueNotifier<bool> locked = ValueNotifier<bool>(false);

  /// `true` όσο η εφαρμογή δεν είναι ορατή (AUD-017).
  /// Το `PrivacyShield` ζωγραφίζει αδιαφανές κάλυμμα όσο αυτό είναι `true`.
  final ValueNotifier<bool> obscured = ValueNotifier<bool>(false);

  /// Μήνυμα αποτυχίας/ακύρωσης της τελευταίας προσπάθειας.
  final ValueNotifier<String?> lastError = ValueNotifier<String?>(null);

  /// Καλείται για «Αποσύνδεση» από την κλειδωμένη οθόνη.
  /// Το composition root (`main.dart`) το ορίζει, ώστε το `core/` να μη
  /// γνωρίζει σελίδες — ίδιο pattern με `DeletionGuardService.onLocked`.
  Future<void> Function()? onSignOutRequested;

  BiometricSettings _settings = BiometricSettings.defaults();
  String? _uid;
  DateTime? _awaySince;
  bool _observing = false;
  bool _authenticating = false;
  bool _autoPrompted = false;
  bool _signingOut = false;

  AppUnlockAuthenticator _authenticate = _defaultAuthenticate;

  static Future<bool> _defaultAuthenticate({required String reason}) =>
      BiometricAuthService.instance.authenticate(reason: reason);

  bool get isAttached => _uid != null;
  bool get isLocked => locked.value;

  @visibleForTesting
  void setAuthenticatorForTest(AppUnlockAuthenticator? authenticator) {
    _authenticate = authenticator ?? _defaultAuthenticate;
  }

  /// Ενεργοποιεί το κλείδωμα για τον [uid] με τις δοσμένες ρυθμίσεις.
  /// Idempotent για τον ίδιο χρήστη· καταχωρεί τον observer μία φορά.
  void attach(String uid, BiometricSettings settings) {
    if (uid.isEmpty) return;

    final sameUser = _uid == uid;
    _uid = uid;
    _settings = settings;
    _awaySince = null;
    _autoPrompted = false;

    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }

    if (!sameUser || locked.value) {
      _unlockSilently();
    }

    DebugConfig.print(
      '🔐 lock attach uid=$uid enabled=${settings.enabled}',
    );
  }

  /// Ενημέρωση ρυθμίσεων από τις Ρυθμίσεις (ισχύει αμέσως).
  void updateSettings(BiometricSettings settings) {
    _settings = settings;
    DebugConfig.print(
      '🔐 lock update enabled=${settings.enabled}',
    );
    if (!settings.enabled) {
      _awaySince = null;
      _unlockSilently();
    }
  }

  /// Οριστικός τερματισμός (logout, διαγραφή, αποσύνδεση).
  void detach() {
    if (!_observing && _uid == null) return;

    if (_observing) {
      WidgetsBinding.instance.removeObserver(this);
      _observing = false;
    }

    _uid = null;
    _settings = BiometricSettings.defaults();
    _awaySince = null;
    _autoPrompted = false;
    _authenticating = false;
    _signingOut = false;
    _unlockSilently();
    DebugConfig.print('🔐 lock detach');
  }

  /// Ο χρήστης μόλις ταυτοποιήθηκε με βιομετρικό (π.χ. από τις Ρυθμίσεις):
  /// μη μετρηθεί το system prompt ως απουσία και μη μείνει ψευδές lock.
  void markAuthenticated() {
    _awaySince = null;
    _unlockSilently();
    DebugConfig.print('🔓 lock fresh authentication');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final nextObscured = PrivacyShieldPolicy.obscuredAfter(
      state,
      current: obscured.value,
    );
    if (nextObscured != obscured.value) {
      obscured.value = nextObscured;
    }

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _awaySince ??= DateTime.now();
        break;
      case AppLifecycleState.resumed:
        unawaited(_onResumed());
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  /// Ξεκλείδωμα με βιομετρικό (χειροκίνητο ή αυτόματο μετά το κλείδωμα).
  Future<void> unlock() async {
    if (_authenticating || !locked.value) return;

    _authenticating = true;
    lastError.value = null;
    try {
      final ok = await _authenticate(reason: AppLockPolicy.unlockReason);
      if (!locked.value) return;

      if (ok) {
        _awaySince = null;
        _unlockSilently();
        DebugConfig.print('🔓 lock released');
      } else {
        lastError.value = AppLockPolicy.failureMessage;
        DebugConfig.print('🔒 lock unlock failed');
      }
    } finally {
      _authenticating = false;
    }
  }

  /// «Αποσύνδεση» από την κλειδωμένη οθόνη.
  Future<void> requestSignOut() async {
    if (_signingOut) return;
    _signingOut = true;

    final callback = onSignOutRequested;
    try {
      if (callback != null) {
        await callback();
      } else {
        detach();
      }
    } finally {
      _signingOut = false;
    }
  }

  // ══════════════════════════════════════════════
  // ΕΣΩΤΕΡΙΚΑ
  // ══════════════════════════════════════════════

  void _onObscuredChanged() {
    DebugConfig.print(obscured.value ? '🛡️ shield on' : '🛡️ shield off');
  }

  Future<void> _onResumed() async {
    final since = _awaySince;
    if (since == null) return;

    final away = DateTime.now().difference(since);
    if (away < AppLockPolicy.grace ||
        locked.value ||
        _authenticating ||
        !_baseConditionsMet) {
      if (identical(_awaySince, since)) _awaySince = null;
      return;
    }

    // Το `isAvailable` είναι ασύγχρονο· αν στο μεταξύ ξεκίνησε νέα απουσία
    // ή άλλαξε η κατάσταση, ματαιώνουμε αυτόν τον κύκλο.
    final available = await BiometricAuthService.instance.isAvailable();
    if (!identical(_awaySince, since) || _uid == null) return;

    final shouldLock = AppLockPolicy.shouldLock(
      enabled: _settings.enabled,
      hasUser: FirebaseAuth.instance.currentUser != null,
      available: available,
      authenticating: _authenticating,
      alreadyLocked: locked.value,
      away: away,
    );

    if (identical(_awaySince, since)) _awaySince = null;
    if (shouldLock) _lock();
  }

  bool get _baseConditionsMet =>
      _settings.enabled && FirebaseAuth.instance.currentUser != null;

  void _lock() {
    if (locked.value) return;

    locked.value = true;
    lastError.value = null;
    _autoPrompted = false;
    DebugConfig.print('🔒 lock engaged');
    AccessibilityService.announceAssertive(
      '${AppLockPolicy.title}. ${AppLockPolicy.message}',
    );

    // Το prompt θέλει ενεργό, ζωγραφισμένο δέντρο.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!locked.value || _autoPrompted) return;
      _autoPrompted = true;
      unawaited(unlock());
    });
  }

  void _unlockSilently() {
    if (locked.value) locked.value = false;
    if (lastError.value != null) lastError.value = null;
  }
}
