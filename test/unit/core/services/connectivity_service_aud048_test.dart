// ============================================================
// FILE: connectivity_service_aud048_test.dart
// Path: test/unit/core/services/connectivity_service_aud048_test.dart
// Ρόλος: AUD-048 — αρχική κατάσταση/εκκρεμής online επιβεβαίωση.
// ============================================================

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeConnectivity implements Connectivity {
  _FakeConnectivity({
    List<ConnectivityResult> initial = const [ConnectivityResult.none],
  }) : current = initial;

  List<ConnectivityResult> current;
  final StreamController<List<ConnectivityResult>> _changes =
      StreamController<List<ConnectivityResult>>.broadcast();
  final List<Completer<List<ConnectivityResult>>> queuedChecks = [];
  int checkCalls = 0;
  bool throwOnCheck = false;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() {
    checkCalls++;
    if (throwOnCheck) {
      return Future<List<ConnectivityResult>>.error(
        StateError('connectivity check failed'),
      );
    }
    if (queuedChecks.isNotEmpty) {
      return queuedChecks.removeAt(0).future;
    }
    return Future.value(List<ConnectivityResult>.of(current));
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => _changes.stream;

  void emit(List<ConnectivityResult> results) {
    current = results;
    _changes.add(results);
  }

  Future<void> close() => _changes.close();
}

void main() {
  testWidgets(
    'AUD-048: αρχικό online σε αναμονή δεν δηλώνει confirmed offline',
    (tester) async {
      final connectivity = _FakeConnectivity(
        initial: const [ConnectivityResult.wifi],
      );
      final service = ConnectivityService(connectivity: connectivity);
      var confirmedCallbacks = 0;
      service.onConfirmedOnline = () => confirmedCallbacks++;

      await tester.pump();

      expect(service.isInitialized, isTrue);
      expect(service.isOnline, isFalse);
      expect(service.isOffline, isTrue);
      expect(service.isConfirmedOffline, isFalse);
      expect(connectivity.checkCalls, 1);
      expect(confirmedCallbacks, 0);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(connectivity.checkCalls, 2);
      expect(service.isOnline, isTrue);
      expect(service.isConfirmedOffline, isFalse);
      expect(confirmedCallbacks, 1);

      service.dispose();
      await connectivity.close();
    },
  );

  testWidgets('AUD-048: αρχικό offline δηλώνει confirmed offline', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(
      initial: const [ConnectivityResult.none],
    );
    final service = ConnectivityService(connectivity: connectivity);

    await tester.pump();

    expect(service.isInitialized, isTrue);
    expect(service.isOnline, isFalse);
    expect(service.isConfirmedOffline, isTrue);
    expect(connectivity.checkCalls, 1);

    await tester.pump(const Duration(seconds: 2));

    expect(connectivity.checkCalls, 1);
    expect(service.isOnline, isFalse);
    expect(service.isConfirmedOffline, isTrue);

    service.dispose();
    await connectivity.close();
  });

  testWidgets('AUD-048: unstable αποτέλεσμα επιβεβαίωσης → confirmed offline', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(
      initial: const [ConnectivityResult.wifi],
    );
    final service = ConnectivityService(connectivity: connectivity);
    var confirmedCallbacks = 0;
    service.onConfirmedOnline = () => confirmedCallbacks++;

    await tester.pump();
    expect(service.isConfirmedOffline, isFalse);

    connectivity.current = const [ConnectivityResult.none];
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(connectivity.checkCalls, 2);
    expect(service.isOnline, isFalse);
    expect(service.isConfirmedOffline, isTrue);
    expect(confirmedCallbacks, 0);

    service.dispose();
    await connectivity.close();
  });

  testWidgets('AUD-048: σφάλμα επιβεβαίωσης → confirmed offline', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(
      initial: const [ConnectivityResult.wifi],
    );
    final service = ConnectivityService(connectivity: connectivity);

    await tester.pump();
    expect(service.isConfirmedOffline, isFalse);

    connectivity.throwOnCheck = true;
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(connectivity.checkCalls, 2);
    expect(service.isOnline, isFalse);
    expect(service.isConfirmedOffline, isTrue);

    service.dispose();
    await connectivity.close();
  });

  testWidgets('AUD-048: σφάλμα αρχικού ελέγχου → confirmed offline', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity()..throwOnCheck = true;
    final service = ConnectivityService(connectivity: connectivity);

    await tester.pump();

    expect(service.isInitialized, isTrue);
    expect(service.isOnline, isFalse);
    expect(service.isConfirmedOffline, isTrue);

    service.dispose();
    await connectivity.close();
  });

  testWidgets('AUD-048: offline κατά την αναμονή ακυρώνει το debounce', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(
      initial: const [ConnectivityResult.wifi],
    );
    final service = ConnectivityService(connectivity: connectivity);

    await tester.pump();
    expect(service.isConfirmedOffline, isFalse);

    connectivity.emit(const [ConnectivityResult.none]);
    await tester.pump();

    expect(service.isOnline, isFalse);
    expect(service.isConfirmedOffline, isTrue);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(connectivity.checkCalls, 1);
    expect(service.isOnline, isFalse);
    expect(service.isConfirmedOffline, isTrue);

    service.dispose();
    await connectivity.close();
  });

  testWidgets('AUD-048: stale confirm δεν επαναφέρει online μετά από offline', (
    tester,
  ) async {
    final connectivity = _FakeConnectivity(
      initial: const [ConnectivityResult.wifi],
    );
    final service = ConnectivityService(connectivity: connectivity);
    var confirmedCallbacks = 0;
    service.onConfirmedOnline = () => confirmedCallbacks++;

    await tester.pump();
    expect(service.isConfirmedOffline, isFalse);

    final pendingConfirm = Completer<List<ConnectivityResult>>();
    connectivity.queuedChecks.add(pendingConfirm);
    await tester.pump(const Duration(seconds: 2));

    expect(connectivity.checkCalls, 2);
    expect(pendingConfirm.isCompleted, isFalse);

    connectivity.emit(const [ConnectivityResult.none]);
    await tester.pump();

    expect(service.isOnline, isFalse);
    expect(service.isConfirmedOffline, isTrue);

    pendingConfirm.complete(const [ConnectivityResult.wifi]);
    await tester.pump();
    await tester.pump();

    expect(service.isOnline, isFalse);
    expect(service.isConfirmedOffline, isTrue);
    expect(confirmedCallbacks, 0);

    service.dispose();
    await connectivity.close();
  });

  testWidgets(
    'AUD-048: η μετάβαση σε αναμονή online ειδοποιεί τους listeners',
    (tester) async {
      final connectivity = _FakeConnectivity(
        initial: const [ConnectivityResult.none],
      );
      final service = ConnectivityService(connectivity: connectivity);
      var notifications = 0;
      service.addListener(() => notifications++);

      await tester.pump();
      expect(service.isConfirmedOffline, isTrue);
      notifications = 0;

      connectivity.emit(const [ConnectivityResult.mobile]);
      await tester.pump();

      expect(service.isOnline, isFalse);
      expect(service.isConfirmedOffline, isFalse);
      expect(notifications, 1);

      connectivity.emit(const [ConnectivityResult.none]);
      await tester.pump();

      expect(service.isOnline, isFalse);
      expect(service.isConfirmedOffline, isTrue);
      expect(notifications, 2);

      service.dispose();
      await connectivity.close();
    },
  );
}
