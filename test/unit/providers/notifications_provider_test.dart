// ============================================================
// FILE: notifications_provider_test.dart
// Path: test/unit/providers/notifications_provider_test.dart
// Ρόλος: E171 — offline-first υπενθυμίσεις: typed outcomes, atomic spawn,
// guards, catch-up/startup reschedule χωρίς αναμονή server.
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/models/notification_model.dart';
import 'package:family_economy/providers/notifications_provider.dart';
import 'package:family_economy/services/notifications_service.dart';

class FakeNotificationsService extends NotificationsService {
  FakeNotificationsService() : super.forTesting();

  bool hasPermission = true;
  bool throwOnSchedule = false;
  bool throwOnCancel = false;
  List<PendingNotificationRequest> pending = [];

  final List<String> scheduled = [];
  final List<String> cancelled = [];
  final List<String> cancelledByIds = [];
  int hasPermissionsCalls = 0;

  void reset() {
    scheduled.clear();
    cancelled.clear();
    cancelledByIds.clear();
    hasPermissionsCalls = 0;
    pending = [];
  }

  @override
  Future<bool> hasPermissions() async {
    hasPermissionsCalls++;
    return hasPermission;
  }

  @override
  Future<void> scheduleNotification(NotificationModel notification) async {
    if (throwOnSchedule) {
      throw Exception('schedule failed');
    }
    scheduled.add(notification.uuid);
  }

  @override
  Future<void> cancelNotification(String notificationUuid) async {
    if (throwOnCancel) {
      throw Exception('cancel failed');
    }
    cancelled.add(notificationUuid);
  }

  @override
  Future<void> cancelNotificationById(int id) async {
    cancelledByIds.add('$id');
  }

  @override
  Future<List<PendingNotificationRequest>> getPendingNotifications() async =>
      pending;
}

void main() {
  const userId = 'u1';

  late FakeFirebaseFirestore db;
  late FakeNotificationsService service;
  final providers = <NotificationsProvider>[];

  CollectionReference<Map<String, dynamic>> notificationsRef() =>
      db.collection('users').doc(userId).collection('notifications');

  Future<void> seedNotification(
    String id, {
    String message = 'Μήνυμα',
    DateTime? scheduledFor,
    DateTime? deliveredAt,
    bool deleted = false,
    bool isRecurring = false,
    String frequency = 'daily',
    String? seriesId,
    int? occurrenceIndex,
    DateTime? recurringEndAt,
    int? maxOccurrences,
  }) {
    final scheduled =
        scheduledFor ?? DateTime.now().add(const Duration(hours: 2));
    return notificationsRef().doc(id).set(<String, dynamic>{
      'user_id': userId,
      'device_id': 'dev1',
      'type': 'reminder',
      'title': 'Υπενθύμιση',
      'message': message,
      'scheduled_for': Timestamp.fromDate(scheduled),
      'related_id': null,
      'related_type': null,
      'delivered_at': deliveredAt == null
          ? null
          : Timestamp.fromDate(deliveredAt),
      'read_at': null,
      'dismissed_at': null,
      'created_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'updated_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'last_modified_device_id': 'dev1',
      'deleted': deleted,
      'is_recurring': isRecurring,
      'frequency': isRecurring ? frequency : null,
      'frequency_interval': isRecurring ? 1 : null,
      'skip_weekends': false,
      'series_id': isRecurring ? (seriesId ?? id) : null,
      'occurrence_index': isRecurring ? (occurrenceIndex ?? 0) : null,
      'recurring_end_at': recurringEndAt == null
          ? null
          : Timestamp.fromDate(recurringEndAt),
      'max_occurrences': maxOccurrences,
    });
  }

  NotificationsProvider createProvider({
    Duration writeTimeout = const Duration(seconds: 3),
    Future<void> Function(WriteBatch)? commitBatch,
  }) {
    final provider = NotificationsProvider(
      userId: userId,
      db: db,
      notificationsService: service,
      writeTimeout: writeTimeout,
      commitBatch: commitBatch,
    );
    providers.add(provider);
    return provider;
  }

  Future<void> waitForLoaded(NotificationsProvider provider) async {
    for (var i = 0; i < 50 && provider.isLoading; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(provider.isLoading, isFalse);
  }

  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  FirebaseException deniedError() =>
      FirebaseException(plugin: 'test', code: 'permission-denied');

  setUp(() {
    db = FakeFirebaseFirestore();
    service = FakeNotificationsService();
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    for (final provider in providers) {
      provider.dispose();
    }
    providers.clear();
  });

  group('E171 create/update/delete — typed outcomes & local schedule flag', () {
    test('create timeout (offline) → queued, local schedule γίνεται', () async {
      final pending = Completer<void>();
      var commitCalls = 0;
      final provider = createProvider(
        writeTimeout: const Duration(milliseconds: 20),
        commitBatch: (batch) {
          commitCalls++;
          return pending.future;
        },
      );
      await waitForLoaded(provider);
      service.reset();

      final created = await provider.createNotification(
        title: 'Υπενθύμιση',
        message: 'Νέο',
        scheduledFor: DateTime.now().add(const Duration(hours: 1)),
      );

      expect(commitCalls, 1);
      expect(created.uuid, isNotEmpty);
      expect(created.result.outcome, WriteOutcome.queued);
      expect(created.localScheduleFailed, isFalse);
      expect(service.scheduled, [created.uuid]);
      expect(service.cancelled, isEmpty);
    });

    test('create confirmed αλλά χωρίς άδεια → αποθηκεύεται, warning flag',
        () async {
      service.hasPermission = false;
      final provider = createProvider();
      await waitForLoaded(provider);
      service.reset();

      final created = await provider.createNotification(
        title: 'Υπενθύμιση',
        message: 'Χωρίς άδεια',
        scheduledFor: DateTime.now().add(const Duration(hours: 1)),
      );

      expect(created.result.outcome, WriteOutcome.confirmed);
      expect(created.localScheduleFailed, isTrue);
      expect(service.scheduled, isEmpty);

      final doc = await notificationsRef().doc(created.uuid).get();
      expect(doc.exists, isTrue);
      expect(doc.data()!['message'], 'Χωρίς άδεια');
    });

    test('create validation πριν από κάθε write', () async {
      var commitCalls = 0;
      final provider = createProvider(
        commitBatch: (batch) {
          commitCalls++;
          return batch.commit();
        },
      );
      await waitForLoaded(provider);

      await expectLater(
        provider.createNotification(
          title: 'Υπενθύμιση',
          message: 'Λάθος',
          scheduledFor: DateTime.now().add(const Duration(hours: 1)),
          isRecurring: true,
          frequency: 'yearly',
          maxOccurrences: 2,
        ),
        throwsException,
      );

      expect(commitCalls, 0);
      expect((await notificationsRef().get()).docs, isEmpty);
    });

    test('update confirmed + τοπική αποτυχία schedule → flag, αποθηκευμένο',
        () async {
      await seedNotification('n1', message: 'Παλιό');
      final provider = createProvider();
      await waitForLoaded(provider);
      service.reset();
      service.throwOnSchedule = true;

      final updated = await provider.updateNotification(
        notificationId: 'n1',
        message: 'Νέο',
      );

      expect(updated.result.outcome, WriteOutcome.confirmed);
      expect(updated.localScheduleFailed, isTrue);
      expect(service.cancelled, contains('n1'));
      expect(service.scheduled, isEmpty);

      final doc = await notificationsRef().doc('n1').get();
      expect(doc.data()!['message'], 'Νέο');
    });

    test('update validation πριν από κάθε write', () async {
      await seedNotification('n1');
      var commitCalls = 0;
      final provider = createProvider(
        commitBatch: (batch) {
          commitCalls++;
          return batch.commit();
        },
      );
      await waitForLoaded(provider);

      await expectLater(
        provider.updateNotification(
          notificationId: 'n1',
          isRecurring: true,
          frequency: 'weekly',
        ),
        throwsException,
      );

      expect(commitCalls, 0);
      final doc = await notificationsRef().doc('n1').get();
      expect(doc.data()!['updated_at'], isA<Timestamp>());
    });

    test('delete denied → rollback τοπικής ειδοποίησης, doc ανέπαφο',
        () async {
      await seedNotification('n-del');
      final provider = createProvider(
        commitBatch: (batch) async => throw deniedError(),
      );
      await waitForLoaded(provider);
      service.reset();

      final deleted = await provider.deleteNotification('n-del');

      expect(deleted.result.outcome, WriteOutcome.denied);
      expect(deleted.localScheduleFailed, isFalse);
      expect(service.cancelled, ['n-del']);
      expect(service.scheduled, ['n-del']);

      final doc = await notificationsRef().doc('n-del').get();
      expect(doc.data()!['deleted'], isFalse);
    });
  });

  group('E172 Windows — παράλειψη τοπικού προγραμματισμού', () {
    test('create confirmed → localScheduleFailed false χωρίς κλήση service',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      // Ακόμη κι αν το service θα ανέφερε έλλειψη άδειας, στα Windows δεν
      // καλείται καθόλου: δεν είναι αποτυχία τοπικού προγραμματισμού.
      service.hasPermission = false;
      service.throwOnSchedule = true;
      final provider = createProvider();
      await waitForLoaded(provider);
      service.reset();

      final created = await provider.createNotification(
        title: 'Υπενθύμιση',
        message: 'Windows',
        scheduledFor: DateTime.now().add(const Duration(hours: 1)),
      );

      expect(created.result.outcome, WriteOutcome.confirmed);
      expect(created.localScheduleFailed, isFalse);
      expect(service.hasPermissionsCalls, 0);
      expect(service.scheduled, isEmpty);
      final doc = await notificationsRef().doc(created.uuid).get();
      expect(doc.exists, isTrue);
      expect(doc.data()!['message'], 'Windows');
    });

    test('create offline (timeout) → queued, localScheduleFailed false',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final pending = Completer<void>();
      final provider = createProvider(
        writeTimeout: const Duration(milliseconds: 20),
        commitBatch: (batch) => pending.future,
      );
      await waitForLoaded(provider);
      service.reset();

      final created = await provider.createNotification(
        title: 'Υπενθύμιση',
        message: 'Offline Windows',
        scheduledFor: DateTime.now().add(const Duration(hours: 1)),
      );

      expect(created.result.outcome, WriteOutcome.queued);
      expect(created.localScheduleFailed, isFalse);
      expect(service.hasPermissionsCalls, 0);
      expect(service.scheduled, isEmpty);
    });
  });

  group('E171 atomic deliver plan — skip / markAsDelivered / guards', () {
    test('skipRecurringOccurrence: ένα atomic commit (τρέχον + επόμενο)',
        () async {
      await seedNotification(
        'rec1',
        isRecurring: true,
        maxOccurrences: 3,
        occurrenceIndex: 0,
      );
      var commitCalls = 0;
      final provider = createProvider(
        commitBatch: (batch) {
          commitCalls++;
          return batch.commit();
        },
      );
      await waitForLoaded(provider);
      service.reset();

      final skipped = await provider.skipRecurringOccurrence('rec1');
      await settle();

      expect(skipped.result.outcome, WriteOutcome.confirmed);
      expect(skipped.result.totalChunks, 1);
      expect(skipped.localScheduleFailed, isFalse);
      expect(commitCalls, 1);
      expect(service.cancelled, ['rec1']);
      expect(service.scheduled, hasLength(1));
      final nextUuid = service.scheduled.single;
      expect(nextUuid, isNot('rec1'));

      final current = await notificationsRef().doc('rec1').get();
      expect(current.data()!['deleted'], isTrue);
      expect(current.data()!['delivered_at'], isA<Timestamp>());
      expect(current.data()!['dismissed_at'], isA<Timestamp>());

      final all = await notificationsRef().get();
      final nextDocs = all.docs.where((d) => d.id == nextUuid).toList();
      expect(nextDocs, hasLength(1));
      final next = nextDocs.single.data();
      expect(next['series_id'], 'rec1');
      expect(next['occurrence_index'], 1);
      expect(next['deleted'], isFalse);
      expect(next['delivered_at'], isNull);
      final scheduledFor = next['scheduled_for'] as Timestamp;
      expect(scheduledFor.toDate().isAfter(DateTime.now()), isTrue);
    });

    test('markAsDelivered δεν περιμένει server· spawn τοπικά αμέσως',
        () async {
      await seedNotification(
        'rec2',
        isRecurring: true,
        maxOccurrences: 3,
      );
      final gate = Completer<void>();
      final batches = <WriteBatch>[];
      final provider = createProvider(
        writeTimeout: const Duration(seconds: 5),
        commitBatch: (batch) async {
          batches.add(batch);
          await gate.future;
          await batch.commit();
        },
      );
      await waitForLoaded(provider);
      service.reset();

      await provider
          .markAsDelivered('rec2')
          .timeout(const Duration(milliseconds: 500));
      await settle();

      expect(batches, hasLength(1));
      expect(service.cancelled, ['rec2']);
      expect(service.scheduled, hasLength(1));
      final nextUuid = service.scheduled.single;
      expect(nextUuid, isNot('rec2'));

      // Ακόμη δεν έχει επιβεβαιωθεί το commit — η τοπική εργασία έγινε ήδη.
      expect((await notificationsRef().doc('rec2').get()).data()!['delivered_at'],
          isNull);

      gate.complete();
      await settle();

      final current = await notificationsRef().doc('rec2').get();
      expect(current.data()!['delivered_at'], isA<Timestamp>());
      expect(current.data()!['deleted'], isFalse);
      final nextDoc = await notificationsRef().doc(nextUuid).get();
      expect(nextDoc.exists, isTrue);
      expect(nextDoc.data()!['occurrence_index'], 1);
    });

    test('stop condition → batch μόνο τρέχοντος, κανένα επόμενο', () async {
      await seedNotification(
        'rec-end',
        isRecurring: true,
        maxOccurrences: 1,
      );
      var commitCalls = 0;
      final provider = createProvider(
        commitBatch: (batch) {
          commitCalls++;
          return batch.commit();
        },
      );
      await waitForLoaded(provider);
      service.reset();

      final skipped = await provider.skipRecurringOccurrence('rec-end');
      await settle();

      expect(skipped.result.outcome, WriteOutcome.confirmed);
      expect(skipped.result.totalChunks, 1);
      expect(commitCalls, 1);
      expect(service.cancelled, ['rec-end']);
      expect(service.scheduled, isEmpty);

      final all = await notificationsRef().get();
      expect(all.docs, hasLength(1));
      final current = all.docs.single.data();
      expect(current['deleted'], isTrue);
      expect(current['delivered_at'], isA<Timestamp>());
    });

    test('guards: ήδη delivered / άγνωστο → καμία γραφή ή τοπική κλήση',
        () async {
      await seedNotification(
        'done1',
        deliveredAt: DateTime.now().subtract(const Duration(hours: 1)),
      );
      var commitCalls = 0;
      final provider = createProvider(
        commitBatch: (batch) {
          commitCalls++;
          return batch.commit();
        },
      );
      await waitForLoaded(provider);
      service.reset();

      await provider.markAsDelivered('done1');
      await provider.markAsDelivered('ghost');
      await settle();

      expect(commitCalls, 0);
      expect(service.cancelled, isEmpty);
      expect(service.scheduled, isEmpty);

      final skipped = await provider.skipRecurringOccurrence('done1');
      expect(skipped.result.outcome, WriteOutcome.confirmed);
      expect(skipped.result.totalChunks, 0);
      expect(skipped.result.confirmedChunks, 0);
      expect(commitCalls, 0);
    });

    test('in-progress lock: διπλό markAsDelivered → ένα μόνο commit', () async {
      await seedNotification(
        'rec-lock',
        isRecurring: true,
        maxOccurrences: 3,
      );
      final gate = Completer<void>();
      var commitCalls = 0;
      final provider = createProvider(
        writeTimeout: const Duration(seconds: 5),
        commitBatch: (batch) async {
          commitCalls++;
          await gate.future;
          await batch.commit();
        },
      );
      await waitForLoaded(provider);
      service.reset();

      await provider.markAsDelivered('rec-lock');
      await provider.markAsDelivered('rec-lock');
      await settle();

      expect(commitCalls, 1);
      expect(service.cancelled, ['rec-lock']);
      expect(service.scheduled, hasLength(1));

      gate.complete();
      await settle();

      // Μετά το commit, ο guard delivered_at μπλοκάρει νέα γραφή.
      await provider.markAsDelivered('rec-lock');
      await settle();
      expect(commitCalls, 1);
      expect(service.cancelled, hasLength(1));
    });

    test('skip denied → rollback (cancel next + reschedule current)',
        () async {
      await seedNotification(
        'rec-deny',
        isRecurring: true,
        maxOccurrences: 3,
      );
      var commitCalls = 0;
      final provider = createProvider(
        commitBatch: (batch) async {
          commitCalls++;
          throw deniedError();
        },
      );
      await waitForLoaded(provider);
      service.reset();

      final skipped = await provider.skipRecurringOccurrence('rec-deny');
      await settle();

      expect(skipped.result.outcome, WriteOutcome.denied);
      expect(commitCalls, 1);
      expect(service.scheduled, hasLength(2));
      final nextUuid = service.scheduled.first;
      expect(nextUuid, isNot('rec-deny'));
      expect(service.scheduled.last, 'rec-deny');
      expect(service.cancelled, ['rec-deny', nextUuid]);

      final current = await notificationsRef().doc('rec-deny').get();
      expect(current.data()!['deleted'], isFalse);
      expect(current.data()!['delivered_at'], isNull);
    });
  });

  group('E171 startup reschedule & catch-up', () {
    test('πρώτα future diff reschedule, μετά catch-up χωρίς αναμονή server',
        () async {
      final now = DateTime.now();
      await seedNotification(
        'miss1',
        scheduledFor: now.subtract(const Duration(hours: 3)),
        isRecurring: true,
        maxOccurrences: 3,
      );
      await seedNotification(
        'fut1',
        scheduledFor: now.add(const Duration(hours: 2)),
      );
      final gate = Completer<void>();
      final batches = <WriteBatch>[];
      final provider = createProvider(
        writeTimeout: const Duration(milliseconds: 40),
        commitBatch: (batch) async {
          batches.add(batch);
          await gate.future;
          await batch.commit();
        },
      );
      await waitForLoaded(provider);
      service.reset();

      // 300ms debounce του startup reschedule + περιθώριο για timeout.
      await Future<void>.delayed(const Duration(milliseconds: 380));
      await settle();

      expect(batches, hasLength(1));
      expect(service.scheduled, hasLength(2));
      expect(service.scheduled.first, 'fut1');
      final nextUuid = service.scheduled.last;
      expect(nextUuid, isNot('miss1'));
      expect(service.cancelled, contains('miss1'));
      // Το commit είναι ακόμη pending — τοπική εργασία έγινε χωρίς server.
      expect(gate.isCompleted, isFalse);

      gate.complete();
      await settle();

      final missed = await notificationsRef().doc('miss1').get();
      expect(missed.data()!['delivered_at'], isA<Timestamp>());
      final nextDoc = await notificationsRef().doc(nextUuid).get();
      expect(nextDoc.exists, isTrue);
      expect(nextDoc.data()!['series_id'], 'miss1');
    });
  });

  group('E171 deleteRecurringSeries', () {
    test('soft delete όλων των εμφανίσεων σε ένα batch', () async {
      await seedNotification(
        'series-root',
        isRecurring: true,
        maxOccurrences: 5,
        seriesId: 'series-root',
      );
      await seedNotification(
        'series-child',
        isRecurring: true,
        maxOccurrences: 5,
        seriesId: 'series-root',
        occurrenceIndex: 1,
      );
      var commitCalls = 0;
      final provider = createProvider(
        commitBatch: (batch) {
          commitCalls++;
          return batch.commit();
        },
      );
      await waitForLoaded(provider);
      service.reset();

      final deleted = await provider.deleteRecurringSeries('series-root');
      await settle();

      expect(deleted.result.outcome, WriteOutcome.confirmed);
      expect(deleted.result.totalChunks, 1);
      expect(deleted.result.confirmedChunks, 1);
      expect(commitCalls, 1);
      expect(
        service.cancelled,
        containsAll(['series-root', 'series-child']),
      );
      expect(service.scheduled, isEmpty);

      final root = await notificationsRef().doc('series-root').get();
      final child = await notificationsRef().doc('series-child').get();
      expect(root.data()!['deleted'], isTrue);
      expect(child.data()!['deleted'], isTrue);
    });
  });
}
