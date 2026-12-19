// ============================================================
// FILE: connectivity_service.dart (UPDATED WITH DEBOUNCE)
// Path: lib/core/services/connectivity_service.dart
// Ρόλος: Παρακολούθηση σύνδεσης internet
// ============================================================

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:family_economy/core/utils/debug_config.dart';

class ConnectivityService extends ChangeNotifier {
  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity() {
    _initConnectivity();
    _subscription = _connectivity.onConnectivityChanged.listen(
      _updateConnectionStatus,
    );
  }

  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool _isOnline = false;

  // ✅ Initialization flag
  bool _isInitialized = false;

  /// AUD-048: online candidate σε αναμονή επιβεβαίωσης (2s debounce).
  bool _isConfirmingOnline = false;

  /// AUD-048: αύξων αριθμός αλλαγών δικτύου για απόρριψη stale confirm.
  int _statusRevision = 0;

  bool _isDisposed = false;

  // ✅ Debounce timer για σταθερότητα
  Timer? _debounceTimer;

  /// E120: καλείται όταν η σύνδεση επιβεβαιωθεί ως online.
  void Function()? onConfirmedOnline;

  bool get isOnline => _isOnline;
  bool get isOffline => !_isOnline;
  bool get isInitialized => _isInitialized;

  /// Offline **επιβεβαιωμένο** (μετά την αρχική ανάγνωση) — E24/E19.
  /// Μία πηγή αλήθειας για τις φραγές που απαιτούν σύνδεση.
  /// AUD-048: όσο εκκρεμεί επιβεβαίωση online μετά από αλλαγή δικτύου,
  /// δεν θεωρούμαστε επιβεβαιωμένα offline.
  bool get isConfirmedOffline =>
      _isInitialized && !_isOnline && !_isConfirmingOnline;

  static bool _hasConnection(List<ConnectivityResult> results) => results.any(
    (result) =>
        result == ConnectivityResult.wifi ||
        result == ConnectivityResult.mobile ||
        result == ConnectivityResult.ethernet,
  );

  Future<void> _initConnectivity() async {
    try {
      final result = await _connectivity.checkConnectivity();
      if (_isDisposed) return;
      _updateConnectionStatus(result);

      // ✅ Mark as initialized
      _isInitialized = true;
      notifyListeners();
      DebugConfig.print(
        '✅ ConnectivityService initialized: isOnline=$_isOnline',
      );
    } catch (e) {
      if (_isDisposed) return;
      DebugConfig.print('❌ Connectivity check error: $e');

      // AUD-048: μετά από αποτυχία αρχικού ελέγχου δεν μένει εκκρεμής
      // επιβεβαίωση online.
      _debounceTimer?.cancel();
      _statusRevision++;
      _isConfirmingOnline = false;

      // ✅ Even on error, mark as initialized
      _isInitialized = true;
      notifyListeners();
    }
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    final newIsOnline = _hasConnection(results);

    // ✅ Cancel any pending debounce timer
    _debounceTimer?.cancel();
    _statusRevision++;
    final revision = _statusRevision;

    // ✅ Αν αλλάζει από offline → online, περίμενε 2 δευτερόλεπτα
    if (!_isOnline && newIsOnline) {
      final wasConfirmingOnline = _isConfirmingOnline;
      _isConfirmingOnline = true;
      DebugConfig.print('🔄 Connection detected - waiting 2s to confirm...');

      _debounceTimer = Timer(const Duration(seconds: 2), () {
        // ✅ Double-check ότι είμαστε ακόμα online
        _confirmOnlineStatus(revision);
      });
      if (!wasConfirmingOnline && _isInitialized) {
        notifyListeners();
      }
      return;
    }

    // ✅ Αν αλλάζει σε offline, ενημέρωσε ΑΜΕΣΩΣ
    if (!newIsOnline) {
      final wasOnline = _isOnline;
      final wasConfirmingOnline = _isConfirmingOnline;
      _isOnline = false;
      _isConfirmingOnline = false;
      if ((wasOnline || wasConfirmingOnline) && _isInitialized) {
        notifyListeners();
      }
      if (wasOnline) {
        DebugConfig.print(
          '📴 Internet connection lost - switching to offline mode',
        );
      }
      return;
    }
  }

  Future<void> _confirmOnlineStatus(int revision) async {
    try {
      // ✅ Re-check connectivity
      final result = await _connectivity.checkConnectivity();
      if (_isDisposed || revision != _statusRevision) return;

      final isStillOnline = _hasConnection(result);

      if (isStillOnline && !_isOnline) {
        _isOnline = true;
        _isConfirmingOnline = false;
        notifyListeners();

        DebugConfig.print('✅ Internet connection restored (confirmed)');

        // E120: ευκαιρία για reconciliation του offline journal.
        try {
          onConfirmedOnline?.call();
        } catch (e) {
          DebugConfig.print('⚠️ onConfirmedOnline callback failed: $e');
        }
      } else {
        final wasConfirmingOnline = _isConfirmingOnline;
        _isConfirmingOnline = false;
        if (wasConfirmingOnline) notifyListeners();
        DebugConfig.print('⚠️ Connection unstable - staying offline');
      }
    } catch (e) {
      if (_isDisposed || revision != _statusRevision) return;
      final wasConfirmingOnline = _isConfirmingOnline;
      _isConfirmingOnline = false;
      if (wasConfirmingOnline) notifyListeners();
      DebugConfig.print('❌ Error confirming online status: $e');
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _debounceTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }
}
