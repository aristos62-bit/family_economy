// ============================================================
// FILE: auth_session_watcher_test.dart
// Path: test/unit/core/services/auth_session_watcher_test.dart
// Ρόλος: Watcher αλλαγής auth state μετά την εκκίνηση (AUD-013).
// ============================================================

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/services/auth_session_watcher.dart';

void main() {
  Future<void> pumpFrames(WidgetTester tester, [int count = 4]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump();
    }
  }

  testWidgets('start είναι idempotent (μία ακρόαση)', (tester) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    var listens = 0;
    final watcher = AuthSessionWatcher(
      uidStream: () {
        listens++;
        return controller.stream;
      },
      finishLogout: (_) async {},
      detachLock: () {},
    );
    addTearDown(watcher.stop);

    watcher.start();
    watcher.start();

    expect(listens, 1);
    expect(watcher.isStarted, isTrue);

    watcher.stop();
    expect(watcher.isStarted, isFalse);
  });

  testWidgets('signedIn (null → A): μόνο ενημέρωση trackedUid, χωρίς πλοήγηση', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    final logoutCalls = <String>[];
    var loginCalls = 0;
    var appStartCalls = 0;
    var detachCalls = 0;
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (uid) async => logoutCalls.add(uid),
      detachLock: () => detachCalls++,
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      loginCalls++;
      return true;
    };
    watcher.onAccountSwitched = () {
      appStartCalls++;
      return true;
    };

    watcher.start();
    controller.add(null);
    controller.add('A');
    await pumpFrames(tester);

    expect(watcher.trackedUid, 'A');
    expect(logoutCalls, isEmpty);
    expect(loginCalls, 0);
    expect(appStartCalls, 0);
    expect(detachCalls, 0);
  });

  testWidgets('sessionExpired: finishLogout(A) → login → detachLock', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    final events = <String>[];
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (uid) async => events.add('logout:$uid'),
      detachLock: () => events.add('detach'),
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      events.add('login');
      return true;
    };
    watcher.onAccountSwitched = () {
      events.add('appStart');
      return true;
    };

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);
    expect(watcher.trackedUid, 'A');

    controller.add(null);
    await pumpFrames(tester);

    expect(events, ['logout:A', 'login', 'detach']);
    expect(watcher.trackedUid, isNull);
  });

  testWidgets('accountSwitched: finishLogout(A) → AppStart → detachLock', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    final events = <String>[];
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (uid) async => events.add('logout:$uid'),
      detachLock: () => events.add('detach'),
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      events.add('login');
      return true;
    };
    watcher.onAccountSwitched = () {
      events.add('appStart');
      return true;
    };

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);

    controller.add('B');
    await pumpFrames(tester);

    expect(events, ['logout:A', 'appStart', 'detach']);
    expect(watcher.trackedUid, 'B');
  });

  testWidgets(
    'accountSwitched υπερισχύει εκκρεμούς πλοήγησης στο login → AppStart',
    (tester) async {
      final controller = StreamController<String?>();
      addTearDown(() {
      unawaited(controller.close());
    });
      final logoutCalls = <String>[];
      var loginCalls = 0;
      var appStartCalls = 0;
      var detachCalls = 0;
      final watcher = AuthSessionWatcher(
        uidStream: () => controller.stream,
        finishLogout: (uid) async => logoutCalls.add(uid),
        detachLock: () => detachCalls++,
      );
      addTearDown(watcher.stop);
      // navigator μη έτοιμος → η πλοήγηση login μένει εκκρεμής σε retry.
      watcher.onSessionExpired = () {
        loginCalls++;
        return false;
      };
      watcher.onAccountSwitched = () {
        appStartCalls++;
        return true;
      };

      watcher.start();
      controller.add('A');
      await pumpFrames(tester, 2);

      controller.add(null);
      await pumpFrames(tester, 3);
      expect(loginCalls, greaterThan(0));
      expect(appStartCalls, 0);

      controller.add('B');
      controller.add('C');
      await pumpFrames(tester, 6);

      expect(logoutCalls, ['A', 'B']);
      expect(appStartCalls, 1);
      expect(detachCalls, 1);
      expect(watcher.trackedUid, 'C');

      final loginCallsAfter = loginCalls;
      await pumpFrames(tester, 3);
      expect(loginCalls, loginCallsAfter);
    },
  );

  testWidgets(
    'sign-in του B κατά το teardown του A → login nav, χωρίς AppStart',
    (tester) async {
      final controller = StreamController<String?>();
      addTearDown(() {
      unawaited(controller.close());
    });
      final teardownA = Completer<void>();
      final events = <String>[];
      var appStartCalls = 0;
      final watcher = AuthSessionWatcher(
        uidStream: () => controller.stream,
        finishLogout: (uid) {
          events.add('logout:$uid');
          return uid == 'A' ? teardownA.future : Future<void>.value();
        },
        detachLock: () => events.add('detach'),
      );
      addTearDown(watcher.stop);
      watcher.onSessionExpired = () {
        events.add('login');
        return true;
      };
      watcher.onAccountSwitched = () {
        appStartCalls++;
        events.add('appStart');
        return true;
      };

      watcher.start();
      controller.add('A');
      await pumpFrames(tester, 2);
      expect(watcher.trackedUid, 'A');

      controller.add(null);
      await pumpFrames(tester, 2);
      expect(events, ['logout:A']);

      controller.add('B');
      await pumpFrames(tester, 2);
      expect(watcher.trackedUid, 'B');
      expect(events, ['logout:A']);

      teardownA.complete();
      await pumpFrames(tester, 4);

      expect(events, ['logout:A', 'login', 'detach']);
      expect(appStartCalls, 0);
    },
  );

  testWidgets('expectedSignOut: καμία λήξη συνεδρίας· duplicate event κρατά το σημάδι', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    final logoutCalls = <String>[];
    var navigationCalls = 0;
    var detachCalls = 0;
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (uid) async => logoutCalls.add(uid),
      detachLock: () => detachCalls++,
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      navigationCalls++;
      return true;
    };
    watcher.onAccountSwitched = () {
      navigationCalls++;
      return true;
    };

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);

    watcher.markExpectedSignOut('A');
    controller.add('A'); // token refresh: none — δεν καταναλώνει το expected
    await pumpFrames(tester, 2);
    expect(watcher.expectedSignOutUid, 'A');

    controller.add(null);
    await pumpFrames(tester);

    expect(logoutCalls, isEmpty);
    expect(navigationCalls, 0);
    expect(detachCalls, 0);
    expect(watcher.trackedUid, isNull);
    expect(watcher.expectedSignOutUid, isNull);
  });

  testWidgets('clearExpectedSignOut → η έξοδος ξαναγίνεται sessionExpired', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    var logoutCalls = 0;
    var loginCalls = 0;
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (_) async => logoutCalls++,
      detachLock: () {},
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      loginCalls++;
      return true;
    };
    watcher.onAccountSwitched = () => true;

    watcher.markExpectedSignOut('A');
    watcher.clearExpectedSignOut('B'); // άλλος uid — δεν αγγίζει το σημάδι
    expect(watcher.expectedSignOutUid, 'A');
    watcher.clearExpectedSignOut('A');
    expect(watcher.expectedSignOutUid, isNull);

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);
    controller.add(null);
    await pumpFrames(tester);

    expect(logoutCalls, 1);
    expect(loginCalls, 1);
  });

  testWidgets('post-frame retry με ensureVisualUpdate μέχρι να είναι έτοιμος ο navigator', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    var attempts = 0;
    var logoutCalls = 0;
    var detachCalls = 0;
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (_) async => logoutCalls++,
      detachLock: () => detachCalls++,
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      attempts++;
      return attempts >= 3;
    };
    watcher.onAccountSwitched = () => true;

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);
    controller.add(null);
    await pumpFrames(tester, 8);

    expect(attempts, 3);
    expect(logoutCalls, 1);
    expect(detachCalls, 1);
  });

  testWidgets('stop() κατά το teardown → καμία πλοήγηση και κανένα detachLock', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    final teardown = Completer<void>();
    var finishCalls = 0;
    var navigationCalls = 0;
    var detachCalls = 0;
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (_) {
        finishCalls++;
        return teardown.future;
      },
      detachLock: () => detachCalls++,
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      navigationCalls++;
      return true;
    };
    watcher.onAccountSwitched = () {
      navigationCalls++;
      return true;
    };

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);
    controller.add(null);
    await pumpFrames(tester, 1);
    expect(finishCalls, 1);

    watcher.stop();
    teardown.complete();
    await pumpFrames(tester, 4);

    expect(watcher.isStarted, isFalse);
    expect(watcher.trackedUid, isNull);
    expect(navigationCalls, 0);
    expect(detachCalls, 0);
  });

  testWidgets('stop() ακυρώνει εκκρεμή post-frame πλοήγηση (generation)', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    var navigationAttempts = 0;
    var detachCalls = 0;
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (_) async {},
      detachLock: () => detachCalls++,
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      navigationAttempts++;
      return false; // navigator μη έτοιμος → retry
    };
    watcher.onAccountSwitched = () => true;

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);
    controller.add(null);
    await pumpFrames(tester, 3);
    expect(navigationAttempts, greaterThan(0));

    final attemptsBeforeStop = navigationAttempts;
    watcher.stop();
    await pumpFrames(tester, 4);

    expect(navigationAttempts, attemptsBeforeStop);
    expect(detachCalls, 0);
  });

  testWidgets('sessionExpired: detachGuard πριν το finishLogout', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    final events = <String>[];
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (uid) async => events.add('logout:$uid'),
      detachGuard: () async => events.add('guard'),
      detachLock: () => events.add('detach'),
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      events.add('login');
      return true;
    };
    watcher.onAccountSwitched = () {
      events.add('appStart');
      return true;
    };

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);

    controller.add(null);
    await pumpFrames(tester);

    expect(events, ['guard', 'logout:A', 'login', 'detach']);
  });

  testWidgets('accountSwitched: detachGuard πριν το finishLogout', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    final events = <String>[];
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (uid) async => events.add('logout:$uid'),
      detachGuard: () async => events.add('guard'),
      detachLock: () => events.add('detach'),
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      events.add('login');
      return true;
    };
    watcher.onAccountSwitched = () {
      events.add('appStart');
      return true;
    };

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);

    controller.add('B');
    await pumpFrames(tester);

    expect(events, ['guard', 'logout:A', 'appStart', 'detach']);
  });

  testWidgets('signedIn & expectedSignOut: καμία κλήση detachGuard', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    var guardCalls = 0;
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (_) async {},
      detachGuard: () async => guardCalls++,
      detachLock: () {},
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () => true;
    watcher.onAccountSwitched = () => true;

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);
    expect(guardCalls, 0);

    watcher.markExpectedSignOut('A');
    controller.add(null);
    await pumpFrames(tester);

    expect(guardCalls, 0);
  });

  testWidgets('αποτυχία detachGuard: συνεχίζει σε finishLogout και πλοήγηση', (
    tester,
  ) async {
    final controller = StreamController<String?>();
    addTearDown(() {
      unawaited(controller.close());
    });
    final events = <String>[];
    final watcher = AuthSessionWatcher(
      uidStream: () => controller.stream,
      finishLogout: (uid) async => events.add('logout:$uid'),
      detachGuard: () async {
        events.add('guard');
        throw StateError('guard failure');
      },
      detachLock: () => events.add('detach'),
    );
    addTearDown(watcher.stop);
    watcher.onSessionExpired = () {
      events.add('login');
      return true;
    };
    watcher.onAccountSwitched = () => true;

    watcher.start();
    controller.add('A');
    await pumpFrames(tester, 2);

    controller.add(null);
    await pumpFrames(tester);

    expect(events, ['guard', 'logout:A', 'login', 'detach']);
  });
}
