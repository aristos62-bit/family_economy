import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_economy/core/services/session_cleanup_service.dart';
import 'package:family_economy/core/utils/session_cleanup_policy.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SessionCleanupService buildService({
    bool isWeb = false,
    String? currentUid,
    Future<void> Function()? clearCache,
    Future<void> Function()? cancelNotifications,
    void Function()? resetCallbacks,
    Future<SharedPreferences> Function()? prefsLoader,
  }) {
    return SessionCleanupService(
      isWeb: isWeb,
      prefsLoader: prefsLoader ?? SharedPreferences.getInstance,
      currentUid: () => currentUid,
      clearCache: clearCache ?? () async {},
      cancelNotifications: cancelNotifications ?? () async {},
      resetCallbacks: resetCallbacks ?? () {},
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('markPending / cancelPending', () {
    test('γράφει logout pending', () async {
      final service = buildService(currentUid: 'user-1');
      await service.markPending(SessionCleanupMode.logout, 'user-1');

      final prefs = await SharedPreferences.getInstance();
      final pending = SessionCleanupPolicy.decodePending(
        prefs.getString(SessionCleanupPolicy.pendingKey),
      );
      expect(pending, isNotNull);
      expect(pending!.mode, SessionCleanupMode.logout);
      expect(pending.uid, 'user-1');
    });

    test('deletion δεν υποβαθμίζεται από μεταγενέστερο logout', () async {
      final service = buildService(currentUid: 'user-1');
      await service.markPending(SessionCleanupMode.deletion, 'user-1');
      await service.markPending(SessionCleanupMode.logout, 'user-1');

      final prefs = await SharedPreferences.getInstance();
      final pending = SessionCleanupPolicy.decodePending(
        prefs.getString(SessionCleanupPolicy.pendingKey),
      );
      expect(pending!.mode, SessionCleanupMode.deletion);
    });

    test('νέος χρήστης αντικαθιστά παλιό pending', () async {
      final service = buildService(currentUid: 'user-2');
      await service.markPending(SessionCleanupMode.deletion, 'user-1');
      await service.markPending(SessionCleanupMode.logout, 'user-2');

      final prefs = await SharedPreferences.getInstance();
      final pending = SessionCleanupPolicy.decodePending(
        prefs.getString(SessionCleanupPolicy.pendingKey),
      );
      expect(pending!.mode, SessionCleanupMode.logout);
      expect(pending.uid, 'user-2');
    });

    test('κενό uid δεν γράφει τίποτα', () async {
      final service = buildService(currentUid: 'user-1');
      await service.markPending(SessionCleanupMode.logout, '  ');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNull);
    });

    test('cancelPending αφαιρεί την εγγραφή', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.logout,
            uid: 'user-1',
          ),
        ),
      });

      final service = buildService(currentUid: 'user-1');
      await service.cancelPending();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNull);
    });

    test('αποτυχία prefs δεν πετάει', () async {
      final service = buildService(
        prefsLoader: () async => throw StateError('prefs'),
      );

      await expectLater(
        service.markPending(SessionCleanupMode.logout, 'user-1'),
        completes,
      );
      await expectLater(service.cancelPending(), completes);
    });
  });

  group('runStartupCleanup', () {
    test('χωρίς pending → καμία ενέργεια', () async {
      var cacheCalls = 0;
      final service = buildService(
        currentUid: 'user-1',
        clearCache: () async => cacheCalls++,
      );

      await service.runStartupCleanup(authConfirmed: true);

      expect(cacheCalls, 0);
    });

    test('authConfirmed=false → pending μένει', () async {
      var cacheCalls = 0;
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.logout,
            uid: 'user-1',
          ),
        ),
      });

      final service = buildService(
        currentUid: null,
        clearCache: () async => cacheCalls++,
      );

      await service.runStartupCleanup(authConfirmed: false);

      final prefs = await SharedPreferences.getInstance();
      expect(cacheCalls, 0);
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNotNull);
    });

    test('ίδιος χρήστης → cancelPending χωρίς cache', () async {
      var cacheCalls = 0;
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.logout,
            uid: 'user-1',
          ),
        ),
      });

      final service = buildService(
        currentUid: 'user-1',
        clearCache: () async => cacheCalls++,
      );

      await service.runStartupCleanup(authConfirmed: true);

      final prefs = await SharedPreferences.getInstance();
      expect(cacheCalls, 0);
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNull);
    });

    test('κατεστραμμένο pending → αφαιρείται χωρίς wipe', () async {
      var cacheCalls = 0;
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: 'broken',
      });

      final service = buildService(
        currentUid: null,
        clearCache: () async => cacheCalls++,
      );

      await service.runStartupCleanup(authConfirmed: true);

      final prefs = await SharedPreferences.getInstance();
      expect(cacheCalls, 0);
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNull);
    });

    test('logout χωρίς χρήστη → cache, prefs μένουν, pending φεύγει', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.logout,
            uid: 'user-1',
          ),
        ),
        'chart_order_user-1': <String>['graf_1'],
        'theme_mode': 'dark',
      });

      var cacheCalls = 0;
      final service = buildService(
        currentUid: null,
        clearCache: () async => cacheCalls++,
      );

      await service.runStartupCleanup(authConfirmed: true);

      final prefs = await SharedPreferences.getInstance();
      expect(cacheCalls, 1);
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNull);
      expect(prefs.getStringList('chart_order_user-1'), isNotNull);
      expect(prefs.getString('theme_mode'), 'dark');
    });

    test('logout στο Web → καμία κλήση cache, pending φεύγει', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.logout,
            uid: 'user-1',
          ),
        ),
      });

      var cacheCalls = 0;
      final service = buildService(
        isWeb: true,
        currentUid: null,
        clearCache: () async => cacheCalls++,
      );

      await service.runStartupCleanup(authConfirmed: true);

      final prefs = await SharedPreferences.getInstance();
      expect(cacheCalls, 0);
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNull);
    });

    test('deletion χωρίς χρήστη → prefs + cache, globals μένουν', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.deletion,
            uid: 'user-1',
          ),
        ),
        'chart_order_user-1': <String>['graf_1'],
        'chart_visibility_user-1': <String>['true'],
        'graf1_period_user-1': 'Μήνας',
        'excluded_accounts_user-1': <String>['acc-1'],
        'chart_order_user-2': <String>['graf_2'],
        'theme_mode': 'dark',
        'crypto_watched_ids': <String>['BTC'],
        'firestore_legacy_web_cache_cleared_v1': true,
      });

      var cacheCalls = 0;
      final service = buildService(
        currentUid: null,
        clearCache: () async => cacheCalls++,
      );

      await service.runStartupCleanup(authConfirmed: true);

      final prefs = await SharedPreferences.getInstance();
      expect(cacheCalls, 1);
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNull);
      expect(prefs.getStringList('chart_order_user-1'), isNull);
      expect(prefs.getStringList('chart_visibility_user-1'), isNull);
      expect(prefs.getString('graf1_period_user-1'), isNull);
      expect(prefs.getStringList('excluded_accounts_user-1'), isNull);
      expect(prefs.getStringList('chart_order_user-2'), isNotNull);
      expect(prefs.getString('theme_mode'), 'dark');
      expect(prefs.getStringList('crypto_watched_ids'), isNotNull);
      expect(prefs.getBool('firestore_legacy_web_cache_cleared_v1'), isTrue);
    });

    test('deletion με άλλο χρήστη → παλιά prefs φεύγουν, νέα μένουν', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.deletion,
            uid: 'user-1',
          ),
        ),
        'chart_order_user-1': <String>['graf_1'],
        'chart_order_user-2': <String>['graf_2'],
      });

      final service = buildService(currentUid: 'user-2');

      await service.runStartupCleanup(authConfirmed: true);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNull);
      expect(prefs.getStringList('chart_order_user-1'), isNull);
      expect(prefs.getStringList('chart_order_user-2'), isNotNull);
    });

    test('cache fail σε logout → pending μένει', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.logout,
            uid: 'user-1',
          ),
        ),
      });

      final service = buildService(
        currentUid: null,
        clearCache: () async => throw StateError('cache'),
      );

      await service.runStartupCleanup(authConfirmed: true);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNotNull);
    });

    test('cache fail σε deletion → prefs φεύγουν, pending μένει', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.deletion,
            uid: 'user-1',
          ),
        ),
        'chart_order_user-1': <String>['graf_1'],
      });

      final service = buildService(
        currentUid: null,
        clearCache: () async => throw StateError('cache'),
      );

      await service.runStartupCleanup(authConfirmed: true);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('chart_order_user-1'), isNull);
      expect(prefs.getString(SessionCleanupPolicy.pendingKey), isNotNull);
    });

    test('prefs loader fail → δεν πετάει', () async {
      final service = buildService(
        prefsLoader: () async => throw StateError('prefs'),
      );

      await expectLater(
        service.runStartupCleanup(authConfirmed: true),
        completes,
      );
    });
  });

  group('hasPendingCleanup (AUD-033)', () {
    test('χωρίς pending → false', () async {
      final service = buildService();
      expect(await service.hasPendingCleanup(), isFalse);
    });

    test('με valid pending → true', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.logout,
            uid: 'user-1',
          ),
        ),
      });

      final service = buildService();
      expect(await service.hasPendingCleanup(), isTrue);
    });

    test('με κατεστραμμένο pending → true ώστε να μη τρέξει auto purge', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SessionCleanupPolicy.pendingKey: 'broken',
      });

      final service = buildService();
      expect(await service.hasPendingCleanup(), isTrue);
    });

    test('αποτυχία prefs → true (συντηρητικό)', () async {
      final service = buildService(
        prefsLoader: () async => throw StateError('prefs'),
      );
      expect(await service.hasPendingCleanup(), isTrue);
    });
  });

  group('deleteUserPrefs', () {
    test('διαγράφει μόνο τα κλειδιά του uid', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'chart_order_user-1': <String>['graf_1'],
        'graf2_period_user-1': 'Εβδομάδα',
        'chart_order_user-2': <String>['graf_2'],
        'theme_mode': 'light',
      });

      final service = buildService();
      final ok = await service.deleteUserPrefs('user-1');

      final prefs = await SharedPreferences.getInstance();
      expect(ok, isTrue);
      expect(prefs.getStringList('chart_order_user-1'), isNull);
      expect(prefs.getString('graf2_period_user-1'), isNull);
      expect(prefs.getStringList('chart_order_user-2'), isNotNull);
      expect(prefs.getString('theme_mode'), 'light');
    });

    test('αποτυχία φόρτωσης → false', () async {
      final service = buildService(
        prefsLoader: () async => throw StateError('prefs'),
      );

      expect(await service.deleteUserPrefs('user-1'), isFalse);
    });

    test('κενό uid → true χωρίς ενέργεια', () async {
      final service = buildService();
      expect(await service.deleteUserPrefs(''), isTrue);
    });
  });

  group('completeImmediateCleanup', () {
    test('καθαρίζει ειδοποιήσεις και callbacks', () async {
      var notifications = 0;
      var resets = 0;
      final service = buildService(
        cancelNotifications: () async => notifications++,
        resetCallbacks: () => resets++,
      );

      await service.completeImmediateCleanup();

      expect(notifications, 1);
      expect(resets, 1);
    });

    test('αποτυχία ειδοποιήσεων δεν εμποδίζει το reset', () async {
      var resets = 0;
      final service = buildService(
        cancelNotifications: () async => throw StateError('notifications'),
        resetCallbacks: () => resets++,
      );

      await service.completeImmediateCleanup();

      expect(resets, 1);
    });
  });

  group('finishLogout / finishDeletion', () {
    test('finishLogout γράφει logout pending, notifications/callbacks, χωρίς διαγραφή prefs', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'chart_order_user-1': <String>['graf_1'],
      });
      var notifications = 0;
      var resets = 0;
      final service = buildService(
        currentUid: 'user-1',
        cancelNotifications: () async => notifications++,
        resetCallbacks: () => resets++,
      );

      await service.finishLogout('user-1');

      final prefs = await SharedPreferences.getInstance();
      final pending = SessionCleanupPolicy.decodePending(
        prefs.getString(SessionCleanupPolicy.pendingKey),
      );
      expect(pending, isNotNull);
      expect(pending!.mode, SessionCleanupMode.logout);
      expect(pending.uid, 'user-1');
      expect(notifications, 1);
      expect(resets, 1);
      expect(prefs.getStringList('chart_order_user-1'), isNotNull);
    });

    test('finishDeletion γράφει deletion pending και διαγράφει μόνο per-uid prefs', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'chart_order_user-1': <String>['graf_1'],
        'graf2_period_user-1': 'μήνας',
        'chart_order_user-2': <String>['graf_2'],
        'theme_mode': 'light',
      });
      var notifications = 0;
      var resets = 0;
      final service = buildService(
        currentUid: 'user-1',
        cancelNotifications: () async => notifications++,
        resetCallbacks: () => resets++,
      );

      await service.finishDeletion('user-1');

      final prefs = await SharedPreferences.getInstance();
      final pending = SessionCleanupPolicy.decodePending(
        prefs.getString(SessionCleanupPolicy.pendingKey),
      );
      expect(pending, isNotNull);
      expect(pending!.mode, SessionCleanupMode.deletion);
      expect(pending.uid, 'user-1');
      expect(notifications, 1);
      expect(resets, 1);
      expect(prefs.getStringList('chart_order_user-1'), isNull);
      expect(prefs.getString('graf2_period_user-1'), isNull);
      expect(prefs.getStringList('chart_order_user-2'), isNotNull);
      expect(prefs.getString('theme_mode'), 'light');
    });

    test('finishDeletion με αποτυχία notifications συνεχίζει στα prefs', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'chart_order_user-1': <String>['graf_1'],
      });
      var resets = 0;
      final service = buildService(
        currentUid: 'user-1',
        cancelNotifications: () async => throw StateError('notifications'),
        resetCallbacks: () => resets++,
      );

      await service.finishDeletion('user-1');

      final prefs = await SharedPreferences.getInstance();
      final pending = SessionCleanupPolicy.decodePending(
        prefs.getString(SessionCleanupPolicy.pendingKey),
      );
      expect(pending, isNotNull);
      expect(pending!.mode, SessionCleanupMode.deletion);
      expect(resets, 1);
      expect(prefs.getStringList('chart_order_user-1'), isNull);
    });
  });
}
