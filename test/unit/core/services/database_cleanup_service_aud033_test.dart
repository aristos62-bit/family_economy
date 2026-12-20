// ============================================================
// FILE: database_cleanup_service_aud033_test.dart
// Path: test/unit/core/services/database_cleanup_service_aud033_test.dart
// Ρόλος: Service-level tests για την αυτόματη εκκαθάριση tombstones
//        (AUD-033) με in-memory FakeFirebaseFirestore.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_economy/core/services/database_cleanup_service.dart';
import 'package:family_economy/core/utils/database_cleanup_policy.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const userId = 'user-1';
  final now = DateTime(2026, 12, 20, 12);

  late FakeFirebaseFirestore db;

  CollectionReference<Map<String, dynamic>> col(String name) =>
      db.collection('users').doc(userId).collection(name);

  DocumentReference<Map<String, dynamic>> userRef() =>
      db.collection('users').doc(userId);

  Timestamp ts(DateTime value) => Timestamp.fromDate(value);

  Future<void> seedUser({bool deletionPending = false}) {
    return userRef().set(<String, dynamic>{
      'deleted': deletionPending,
      'updated_at': ts(now),
    });
  }

  Future<void> seed(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) {
    return col(collection).doc(id).set(data);
  }

  DatabaseCleanupService buildService({
    DateTime? clockNow,
    Future<SharedPreferences> Function()? prefsLoader,
    Future<bool> Function()? pendingSessionCleanup,
    CleanupTokenClockReader? tokenClockReader,
  }) {
    final base = clockNow ?? now;
    return DatabaseCleanupService(
      userId: userId,
      firestore: db,
      prefsLoader: prefsLoader,
      pendingSessionCleanup: pendingSessionCleanup ?? () async => false,
      tokenClockReader:
          tokenClockReader ??
          () async => TokenClockTimes(
            issuedAt: base.subtract(const Duration(minutes: 5)),
            expirationAt: base.add(const Duration(minutes: 55)),
          ),
    );
  }

  Future<Set<String>> idsOf(String collection) async {
    final snap = await col(collection).get();
    return snap.docs.map((doc) => doc.id).toSet();
  }

  setUp(() {
    db = FakeFirebaseFirestore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('AUD-033 — runAutoPurgeIfDue', () {
    test('διαγράφει μόνο παλιά tombstones (180/365) και γράφει throttle', () async {
      await seedUser();
      final old = now.subtract(const Duration(days: 181));
      final recent = now.subtract(const Duration(days: 179));
      final annulledOld = now.subtract(const Duration(days: 200));
      final annulledExpired = now.subtract(const Duration(days: 366));

      await seed('transactions', 'tx-old', {
        'deleted': true,
        'updated_at': ts(old),
      });
      await seed('transactions', 'tx-recent', {
        'deleted': true,
        'updated_at': ts(recent),
      });
      await seed('transactions', 'tx-live', {
        'deleted': false,
        'updated_at': ts(old),
      });
      await seed('transactions', 'tx-no-updated', {'deleted': true});
      await seed('transactions', 'tx-annulled-keep', {
        'deleted': true,
        'updated_at': ts(annulledOld),
        'annulled_by_account_deleted': 'acc-1',
      });
      await seed('transactions', 'tx-annulled-purge', {
        'deleted': true,
        'updated_at': ts(annulledExpired),
        'annulled_by_account_deleted': 'acc-1',
      });

      await seed('notifications', 'n-old', {
        'deleted': true,
        'updated_at': ts(old),
      });
      await seed('notifications', 'n-recent', {
        'deleted': true,
        'updated_at': ts(recent),
      });
      await seed('budgets', 'b-old', {
        'deleted': true,
        'updated_at': ts(old),
      });
      await seed('tags', 'tag-old', {
        'deleted': true,
        'updated_at': ts(old),
      });
      await seed('tags', 'tag-recent', {
        'deleted': true,
        'updated_at': ts(recent),
      });

      final report = await buildService().runAutoPurgeIfDue(
        isOnline: true,
        nowOverride: now,
      );

      expect(report, isNotNull);
      expect(report!.outcome, CleanupOutcome.complete);
      expect(report.transactionsDeleted, 2);
      expect(report.notificationsDeleted, 1);
      expect(report.budgetsDeleted, 1);
      expect(report.tagsDeleted, 1);
      expect(report.totalDeleted, 5);

      expect(await idsOf('transactions'), <String>{
        'tx-recent',
        'tx-live',
        'tx-no-updated',
        'tx-annulled-keep',
      });
      expect(await idsOf('notifications'), <String>{'n-recent'});
      expect(await idsOf('budgets'), isEmpty);
      expect(await idsOf('tags'), <String>{'tag-recent'});

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getInt(CleanupPolicy.autoLastRunKey(userId)),
        now.millisecondsSinceEpoch,
      );
    });

    test('offline → null και καμία διαγραφή', () async {
      await seedUser();
      await seed('transactions', 'tx-old', {
        'deleted': true,
        'updated_at': ts(now.subtract(const Duration(days: 400))),
      });

      final report = await buildService().runAutoPurgeIfDue(
        isOnline: false,
        nowOverride: now,
      );

      expect(report, isNull);
      expect(await idsOf('transactions'), <String>{'tx-old'});
    });

    test('εκκρεμής εκκαθάριση συνεδρίας → null', () async {
      await seedUser();
      await seed('transactions', 'tx-old', {
        'deleted': true,
        'updated_at': ts(now.subtract(const Duration(days: 400))),
      });

      final report = await buildService(
        pendingSessionCleanup: () async => true,
      ).runAutoPurgeIfDue(isOnline: true, nowOverride: now);

      expect(report, isNull);
      expect(await idsOf('transactions'), <String>{'tx-old'});
    });

    test('εκκρεμής διαγραφή λογαριασμού → null', () async {
      await seedUser(deletionPending: true);
      await seed('transactions', 'tx-old', {
        'deleted': true,
        'updated_at': ts(now.subtract(const Duration(days: 400))),
      });

      final report = await buildService().runAutoPurgeIfDue(
        isOnline: true,
        nowOverride: now,
      );

      expect(report, isNull);
      expect(await idsOf('transactions'), <String>{'tx-old'});
    });

    test('λείπει το root user doc → null', () async {
      await seed('transactions', 'tx-old', {
        'deleted': true,
        'updated_at': ts(now.subtract(const Duration(days: 400))),
      });

      final report = await buildService().runAutoPurgeIfDue(
        isOnline: true,
        nowOverride: now,
      );

      expect(report, isNull);
      expect(await idsOf('transactions'), <String>{'tx-old'});
    });

    test('μη plausible token clock (ή σφάλμα reader) → null', () async {
      await seedUser();
      await seed('transactions', 'tx-old', {
        'deleted': true,
        'updated_at': ts(now.subtract(const Duration(days: 400))),
      });

      final wrongClock = await buildService(
        tokenClockReader: () async => TokenClockTimes(
          issuedAt: now.subtract(const Duration(days: 2)),
          expirationAt: now.subtract(const Duration(days: 1)),
        ),
      ).runAutoPurgeIfDue(isOnline: true, nowOverride: now);
      expect(wrongClock, isNull);

      final throwingReader = await buildService(
        tokenClockReader: () async => throw StateError('token'),
      ).runAutoPurgeIfDue(isOnline: true, nowOverride: now);
      expect(throwingReader, isNull);

      expect(await idsOf('transactions'), <String>{'tx-old'});
    });

    test('prefs loader fail → null', () async {
      await seedUser();
      await seed('transactions', 'tx-old', {
        'deleted': true,
        'updated_at': ts(now.subtract(const Duration(days: 400))),
      });

      final report = await buildService(
        prefsLoader: () async => throw StateError('prefs'),
      ).runAutoPurgeIfDue(isOnline: true, nowOverride: now);

      expect(report, isNull);
      expect(await idsOf('transactions'), <String>{'tx-old'});
    });

    test('throttle 7 ημερών: δεύτερη κλήση skip, μετά 8 ημέρες τρέχει', () async {
      await seedUser();
      await seed('transactions', 'tx-old', {
        'deleted': true,
        'updated_at': ts(now.subtract(const Duration(days: 400))),
      });

      final first = await buildService().runAutoPurgeIfDue(
        isOnline: true,
        nowOverride: now,
      );
      expect(first, isNotNull);
      expect(first!.transactionsDeleted, 1);

      await seed('transactions', 'tx-old-2', {
        'deleted': true,
        'updated_at': ts(now.subtract(const Duration(days: 400))),
      });

      final second = await buildService().runAutoPurgeIfDue(
        isOnline: true,
        nowOverride: now.add(const Duration(days: 3)),
      );
      expect(second, isNull);
      expect(await idsOf('transactions'), <String>{'tx-old-2'});

      final later = now.add(const Duration(days: 8));
      final third = await buildService(
        clockNow: later,
      ).runAutoPurgeIfDue(isOnline: true, nowOverride: later);
      expect(third, isNotNull);
      expect(third!.transactionsDeleted, 1);
      expect(await idsOf('transactions'), isEmpty);
    });

    test('throttled: έξοδος πριν από token clock/pending session', () async {
      await seedUser();
      await seed('transactions', 'tx-old', {
        'deleted': true,
        'updated_at': ts(now.subtract(const Duration(days: 400))),
      });
      SharedPreferences.setMockInitialValues(<String, Object>{
        CleanupPolicy.autoLastRunKey(userId): now.millisecondsSinceEpoch,
      });

      var tokenCalls = 0;
      var pendingCalls = 0;
      final report = await buildService(
        pendingSessionCleanup: () async {
          pendingCalls += 1;
          return false;
        },
        tokenClockReader: () async {
          tokenCalls += 1;
          return TokenClockTimes(
            issuedAt: now.subtract(const Duration(minutes: 5)),
            expirationAt: now.add(const Duration(minutes: 55)),
          );
        },
      ).runAutoPurgeIfDue(
        isOnline: true,
        nowOverride: now.add(const Duration(days: 3)),
      );

      expect(report, isNull);
      expect(tokenCalls, 0);
      expect(pendingCalls, 0);
      expect(await idsOf('transactions'), <String>{'tx-old'});
    });

    test('χωρίς tombstones επιστρέφει report με 0 διαγραφές', () async {
      await seedUser();
      await seed('transactions', 'tx-live', {
        'deleted': false,
        'updated_at': ts(now.subtract(const Duration(days: 400))),
      });

      final report = await buildService().runAutoPurgeIfDue(
        isOnline: true,
        nowOverride: now,
      );

      expect(report, isNotNull);
      expect(report!.outcome, CleanupOutcome.complete);
      expect(report.totalDeleted, 0);
      expect(await idsOf('transactions'), <String>{'tx-live'});
    });
  });

  group('AUD-033 — manual cleanup regression', () {
    test('performCleanup συνεχίζει να διαγράφει παλιά deleted', () async {
      await seedUser();
      await seed('transactions', 'tx-old', {
        'deleted': true,
        'updated_at': ts(now.subtract(const Duration(days: 40))),
      });

      final report = await buildService().performCleanup(
        const CleanupOptions(cleanCategories: false, cleanOilTank: false),
      );

      expect(report.outcome, CleanupOutcome.complete);
      expect(report.transactionsDeleted, 1);
      expect(await idsOf('transactions'), isEmpty);
    });
  });
}
