// ============================================================
// FILE: notifications_provider.dart (OFFLINE-FIRST)
// Path: lib/providers/notifications_provider.dart
// Ρόλος: Firestore listener + Offline-first local scheduling
// ✅ IMPROVED: diff-based reschedule on startup (no cancelAll sweep)
// ✅ IMPROVED: cancel local on delivered
// ✅ IMPROVED: fewer service calls, better logs, stable "now"
// ✅ IMPROVED: best-effort permission checks for local scheduling
// ✅ IMPROVED: recurring fields persisted (create/update)
// ✅ NEW: recurring engine (spawn next occurrence on delivered) + catch-up on startup
// ✅ NEW: autonomous recurring engine (periodic catch-up while app is running)
// ✅ NEW: REQUIRED stop condition for recurring (end date OR max occurrences)
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/models/notification_model.dart';
import 'package:family_economy/services/notifications_service.dart';

class NotificationsProvider extends ChangeNotifier {
  final String userId;

  final FirebaseFirestore? _injectedDb;
  FirebaseFirestore? _dbInstance;

  /// E171: lazy πρόσβαση στη Firestore (ίδιο πρότυπο με TagsProvider) ώστε
  /// τα tests να δίνουν FakeFirebaseFirestore χωρίς να αγγίζουν το singleton.
  FirebaseFirestore get _db =>
      _injectedDb ?? (_dbInstance ??= FirebaseFirestore.instance);

  final Future<void> Function(WriteBatch) _commitBatch;
  final NotificationsService _service;
  final Duration _writeTimeout;

  CollectionReference<Map<String, dynamic>> _notificationsCol() =>
      _db.collection('users').doc(userId).collection('notifications');

  StreamSubscription<QuerySnapshot>? _subscription;

  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  String? _error;

  bool _didInitialReschedule = false;
  Timer? _rescheduleDebounce;

  // ✅ NEW: autonomous recurring catch-up timer
  Timer? _autoRecurringTimer;
  Timer? _autoRecurringInitialTimer;

  // ✅ Guard to prevent duplicate catch-up processing (offline-safe)
  final Set<String> _catchUpInProgress = <String>{};

  bool _disposed = false;

  NotificationsProvider({
    required this.userId,
    FirebaseFirestore? db,
    Future<void> Function(WriteBatch)? commitBatch,
    NotificationsService? notificationsService,
    Duration writeTimeout = const Duration(seconds: 3),
  }) : _injectedDb = db,
       _commitBatch = commitBatch ?? ((batch) => batch.commit()),
       _service = notificationsService ?? NotificationsService(),
       _writeTimeout = writeTimeout {
    _initListener();

    // ✅ NEW: start autonomous recurring engine
    _startAutoRecurringEngine();
  }

  // ============================================================
  // GETTERS
  // ============================================================

  List<NotificationModel> get allNotifications => _notifications;

  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasNotifications => _notifications.isNotEmpty;

  // ✅ Get notifications for specific date
  List<NotificationModel> getNotificationsForDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);

    return _notifications
        .where((n) {
      return !n.deleted &&
          n.scheduledFor.isAfter(
            startOfDay.subtract(const Duration(seconds: 1)),
          ) &&
          n.scheduledFor.isBefore(
            endOfDay.add(const Duration(seconds: 1)),
          );
    })
        .toList()
      ..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));
  }

  // ✅ Pending = not delivered and not deleted
  List<NotificationModel> get pendingNotifications {
    return _notifications.where((n) => n.isPending).toList()
      ..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));
  }

  List<NotificationModel> get notificationsDueNow {
    return _notifications.where((n) => n.shouldShowNow).toList();
  }

  // ============================================================
  // REAL-TIME LISTENER
  // ============================================================

  void _initListener() {
    DebugConfig.print('→ NotificationsProvider: start listener (userId=$userId)');

    _subscription = _notificationsCol()
        .where('deleted', isEqualTo: false)
        .snapshots()
        .listen(
      _onNotificationsChanged,
      onError: _onError,
    );
    DebugConfig.print('→ NotificationsProvider: listener (FILTERED: deleted=false) initialized for userId=$userId');
  }

  void _onNotificationsChanged(QuerySnapshot snapshot) {
    try {
      final parsed =
      snapshot.docs.map((doc) => NotificationModel.fromFirestore(doc)).toList();

      _notifications = parsed;

      _isLoading = false;
      _error = null;
      notifyListeners();

      DebugConfig.print(
        '✅ Notifications loaded: ${_notifications.length} '
            '(fromCache=${snapshot.metadata.isFromCache}, '
            'pendingWrites=${snapshot.metadata.hasPendingWrites})',
      );

      // ✅ 1-time initial reschedule (debounced)
      if (!_didInitialReschedule) {
        _didInitialReschedule = true;

        _rescheduleDebounce?.cancel();
        _rescheduleDebounce = Timer(const Duration(milliseconds: 300), () {
          // ignore: unawaited_futures
          _rescheduleFutureLocalNotificationsOnce();
        });
      }
    } catch (e) {
      DebugConfig.print('🔴 Error parsing notifications: $e');
      _error = 'Αποτυχία φόρτωσης ειδοποιήσεων. Δοκιμάστε ξανά.';
      _isLoading = false;
      notifyListeners();
    }
  }

  void _onError(Object error) {
    DebugConfig.print('🔴 Notifications listener error: $error');
    _error = 'Αποτυχία φόρτωσης ειδοποιήσεων. Δοκιμάστε ξανά.';
    _isLoading = false;
    notifyListeners();
  }

  // ============================================================
  // STARTUP RESCHEDULE (DIFF-BASED)
  // ============================================================

  Future<void> _rescheduleFutureLocalNotificationsOnce() async {
    // E171: πρώτα το diff-based local reschedule (χωρίς server), μετά catch-up.
    // Offline pending writes στο catch-up δεν πρέπει να μπλοκάρουν/ματαιώνουν
    // τον επαναπρογραμματισμό των μελλοντικών τοπικών ειδοποιήσεων.
    try {
      final now = DateTime.now();

      // Future + not deleted + pending
      final future = _notifications
          .where((n) => !n.deleted && n.isPending && n.scheduledFor.isAfter(now))
          .toList()
        ..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));

      DebugConfig.print('🔁 Reschedule (startup): ${future.length} future reminders');

      // Αν δεν έχουμε permissions, skip local reschedule
      final hasPerm = await _service.hasPermissions();
      if (!hasPerm) {
        DebugConfig.print('⚠️ No notification permissions. Skipping local reschedule.');
      } else {
        // Pending from plugin
        final pending = await _service.getPendingNotifications();

        // Desired ids from Firestore list
        final desiredIds = future.map((n) => _stableIdFromUuid(n.uuid)).toSet();

        // 1) Cancel pending we don't want
        for (final p in pending) {
          if (!desiredIds.contains(p.id)) {
            final uuid = _uuidFromPayloadOrNull(p);
            try {
              if (uuid != null) {
                await _service.cancelNotification(uuid);
              } else {
                await _service.cancelNotificationById(p.id);
              }
            } catch (e) {
              DebugConfig.print(
                '⚠️ Reschedule cancel failed (id=${p.id}, uuid=${uuid ?? "null"}): $e',
              );
            }
          }
        }

        // 2) Schedule desired that are missing
        final pendingIds = pending.map((p) => p.id).toSet();
        for (final n in future) {
          final id = _stableIdFromUuid(n.uuid);
          if (!pendingIds.contains(id)) {
            await _service.scheduleNotification(n);
          }
        }

        DebugConfig.print('✅ Reschedule complete (diff-based)');
      }
    } catch (e) {
      DebugConfig.print('⚠️ Reschedule failed: $e');
    }

    if (_disposed) return;

    try {
      await _catchUpMissedRecurring(DateTime.now());
    } catch (e) {
      DebugConfig.print('⚠️ Startup catch-up failed: $e');
    }
  }

  // ✅ stable-id (same algo as service)
  int _stableIdFromUuid(String uuid) {
    const int fnvPrime = 16777619;
    const int fnvOffset = 2166136261;

    var hash = fnvOffset;
    for (final c in uuid.codeUnits) {
      hash ^= c;
      hash = (hash * fnvPrime) & 0xFFFFFFFF;
    }
    return hash & 0x7FFFFFFF;
  }

  String? _uuidFromPayloadOrNull(PendingNotificationRequest p) {
    final payload = p.payload;
    if (payload == null || payload.trim().isEmpty) return null;
    return payload.trim();
  }

  // ============================================================
  // ✅ AUTONOMOUS RECURRING ENGINE (NO TAP NEEDED)
  // ============================================================

  void _startAutoRecurringEngine() {
    // prevent duplicates (hot-restart safety)
    _autoRecurringTimer?.cancel();

    // Run soon once (after a tiny delay) to avoid racing initial build
    _autoRecurringInitialTimer?.cancel();
    _autoRecurringInitialTimer = Timer(const Duration(seconds: 3), () async {
      if (_disposed) return;
      try {
        final now = DateTime.now();

        // ✅ 1) Catch-up missed recurring
        await _catchUpMissedRecurring(now);

        // ✅ 2) Auto-deliver overdue non-recurring (so pending doesn't stay forever)
        await _autoDeliverOverdueNonRecurring(now);
      } catch (e) {
        DebugConfig.print('⚠️ Auto engine initial run failed: $e');
      }
    });

    // Then keep running periodically
    _autoRecurringTimer = Timer.periodic(const Duration(minutes: 2), (_) async {
      if (_disposed) return;
      try {
        // avoid work if still loading first snapshot
        if (_isLoading) return;

        final now = DateTime.now();

        // ✅ 1) Catch-up missed recurring
        await _catchUpMissedRecurring(now);

        // ✅ 2) Auto-deliver overdue non-recurring
        await _autoDeliverOverdueNonRecurring(now);
      } catch (e) {
        DebugConfig.print('⚠️ Auto engine periodic run failed: $e');
      }
    });

    DebugConfig.print('🤖 Auto engine started (every 2 minutes)');
  }


  // ============================================================
  // RECURRING ENGINE HELPERS
  // ============================================================

  DateTime _shiftToMondayIfWeekend(DateTime dt) {
    // Saturday = 6, Sunday = 7
    if (dt.weekday == DateTime.saturday) return dt.add(const Duration(days: 2));
    if (dt.weekday == DateTime.sunday) return dt.add(const Duration(days: 1));
    return dt;
  }

  DateTime _safeAddMonths(DateTime base, int monthsToAdd) {
    final y = base.year;
    final m = base.month + monthsToAdd;

    final targetYear = y + ((m - 1) ~/ 12);
    final targetMonth = ((m - 1) % 12) + 1;

    final lastDay = DateTime(targetYear, targetMonth + 1, 0).day;
    final day = base.day <= lastDay ? base.day : lastDay;

    return DateTime(
      targetYear,
      targetMonth,
      day,
      base.hour,
      base.minute,
      base.second,
      base.millisecond,
      base.microsecond,
    );
  }

  DateTime _computeNextOccurrence(NotificationModel n) {
    final freq = (n.frequency ?? 'daily').trim();
    final interval = (n.frequencyInterval ?? 1).clamp(1, 365);

    DateTime next;
    switch (freq) {
      case 'weekly':
        next = n.scheduledFor.add(Duration(days: 7 * interval));
        break;
      case 'monthly':
        next = _safeAddMonths(n.scheduledFor, interval);
        break;
      case 'daily':
      default:
        next = n.scheduledFor.add(Duration(days: interval));
        break;
    }

    if (n.skipWeekends) {
      next = _shiftToMondayIfWeekend(next);
    }

    return next;
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isNextAllowedByStopCondition({
    required NotificationModel current,
    required DateTime nextScheduledFor,
  }) {
    // If neither is present, treat as "not allowed" (because recurring must have stop condition)
    final hasEnd = current.recurringEndAt != null;
    final hasMax = (current.maxOccurrences ?? 0) > 0;

    if (!hasEnd && !hasMax) return false;

    var ok = true;

    // ✅ end date (inclusive by date)
    if (hasEnd) {
      final endOnly = _dateOnly(current.recurringEndAt!);
      final nextOnly = _dateOnly(nextScheduledFor);
      if (nextOnly.isAfter(endOnly)) ok = false;
    }

    // ✅ max occurrences: occurrenceIndex starts at 0 (root). Total allowed = maxOccurrences.
    if (hasMax) {
      final nextIndex = (current.occurrenceIndex ?? 0) + 1;
      final max = current.maxOccurrences!;
      // indices allowed: 0 .. max-1
      if (nextIndex >= max) ok = false;
    }

    return ok;
  }

  /// E171: υπολογίζει την επόμενη εμφάνιση της σειράς ή null αν σταματά.
  NotificationModel? _buildNextRecurringOccurrence(
    NotificationModel current,
    DateTime now,
  ) {
    if (!current.isRecurring) return null;
    if (current.deleted) return null;

    // compute next
    var nextScheduledFor = _computeNextOccurrence(current);

    // ensure it's in the future (guard to avoid loops)
    int guard = 0;
    while (!nextScheduledFor.isAfter(now) && guard < 10) {
      final temp = current.copyWith(scheduledFor: nextScheduledFor);
      nextScheduledFor = _computeNextOccurrence(temp);
      guard++;
    }

    // ✅ stop condition check (MUST stop if out of bounds)
    if (!_isNextAllowedByStopCondition(
      current: current,
      nextScheduledFor: nextScheduledFor,
    )) {
      DebugConfig.print(
        '⛔ Recurring stopped (series=${current.seriesId ?? current.uuid}) '
            'next=$nextScheduledFor endAt=${current.recurringEndAt} maxOcc=${current.maxOccurrences}',
      );
      return null;
    }

    final newUuid = _notificationsCol().doc().id;
    final seriesId = current.seriesId ?? current.uuid;

    return NotificationModel(
      uuid: newUuid,
      userId: userId,
      deviceId: current.deviceId,
      type: current.type,
      title: current.title,
      message: current.message,
      scheduledFor: nextScheduledFor,
      relatedId: current.relatedId,
      relatedType: current.relatedType,
      deliveredAt: null,
      readAt: null,
      dismissedAt: null,
      createdAt: now,
      updatedAt: now,
      lastModifiedDeviceId: current.lastModifiedDeviceId,
      deleted: false,

      isRecurring: true,
      frequency: current.frequency,
      frequencyInterval: current.frequencyInterval ?? 1,
      skipWeekends: current.skipWeekends,

      seriesId: seriesId,
      occurrenceIndex: (current.occurrenceIndex ?? 0) + 1,

      // ✅ stop condition propagated
      recurringEndAt: current.recurringEndAt,
      maxOccurrences: current.maxOccurrences,
    );
  }

  Future<void> _catchUpMissedRecurring(DateTime now) async {
    // Grace so we don't race with "due now"
    final grace = now.subtract(const Duration(minutes: 2));

    final missed = _notifications
        .where(
          (n) =>
      !n.deleted &&
          n.isRecurring &&
          n.isPending &&
          n.scheduledFor.isBefore(grace),
    )
        .toList()
      ..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));

    if (missed.isEmpty) return;

    // guard: avoid huge loops on startup
    final toProcess = missed.length > 25 ? missed.take(25).toList() : missed;

    // ✅ Filter out ones already being processed (prevents double spawn in offline)
    final filtered = <NotificationModel>[];
    for (final n in toProcess) {
      if (_catchUpInProgress.contains(n.uuid)) continue;
      filtered.add(n);
    }

    if (filtered.isEmpty) return;

    DebugConfig.print('🧹 Catch-up missed recurring: ${filtered.length}');

    for (final n in filtered) {
      // E171: το markAsDelivered κρατά μόνο του το lock και δεν περιμένει server.
      try {
        await markAsDelivered(n.uuid);
      } catch (e) {
        DebugConfig.print('⚠️ Catch-up failed for ${n.uuid}: $e');
      }
    }
  }

  // ✅ NEW: auto-deliver overdue NON-recurring notifications (offline-safe)
  Future<void> _autoDeliverOverdueNonRecurring(DateTime now) async {
    // Same grace window as recurring catch-up to avoid racing "due now"
    final grace = now.subtract(const Duration(minutes: 2));

    final overdue = _notifications
        .where(
          (n) =>
      !n.deleted &&
          !n.isRecurring &&
          n.isPending &&
          n.scheduledFor.isBefore(grace),
    )
        .toList()
      ..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));

    if (overdue.isEmpty) return;

    // Guard: avoid huge loops on startup
    final toProcess = overdue.length > 25 ? overdue.take(25).toList() : overdue;

    // Reuse existing guard set to prevent double processing (offline-safe)
    final filtered = <NotificationModel>[];
    for (final n in toProcess) {
      if (_catchUpInProgress.contains(n.uuid)) continue;
      filtered.add(n);
    }

    if (filtered.isEmpty) return;

    DebugConfig.print('🧾 Auto-deliver overdue non-recurring: ${filtered.length}');

    for (final n in filtered) {
      // E171: το markAsDelivered κρατά μόνο του το lock και δεν περιμένει server.
      try {
        await markAsDelivered(n.uuid);
      } catch (e) {
        DebugConfig.print('⚠️ Auto-deliver failed for ${n.uuid}: $e');
      }
    }
  }

  // ============================================================
  // E171: WRITE OUTCOME + LOCAL SCHEDULE HELPERS
  // ============================================================

  Future<WriteOutcomeResult> _commit(
    WriteBatch batch, {
    required String label,
    required int opCount,
  }) async {
    try {
      final outcome = await awaitWriteOutcome(
        _commitBatch(batch),
        timeout: _writeTimeout,
        onLateError: (error) {
          final code = error is FirebaseException ? error.code : null;
          DebugConfig.print(
            '⚠️ $label: late error${code == null ? '' : ' (code=$code)'}',
          );
        },
      );

      switch (outcome) {
        case WriteOutcome.confirmed:
          DebugConfig.print('✅ $label: server confirmed $opCount writes');
          break;
        case WriteOutcome.queued:
          DebugConfig.print('⏱️ $label timeout (offline) - queued for sync');
          break;
        case WriteOutcome.denied:
          DebugConfig.print('⚠️ $label: denied by rules');
          break;
        case WriteOutcome.failed:
          DebugConfig.print('⚠️ $label: failed');
          break;
      }
      return WriteOutcomeResult.single(outcome);
    } catch (_) {
      DebugConfig.print('⚠️ $label: commit failed');
      return const WriteOutcomeResult.single(WriteOutcome.failed);
    }
  }

  Future<void> _cancelLocalBestEffort(String notificationId) async {
    try {
      await _service.cancelNotification(notificationId);
    } catch (e) {
      DebugConfig.print('⚠️ Local cancel failed ($notificationId): $e');
    }
  }

  /// Επιστρέφει true αν ο τοπικός προγραμματισμός απέτυχε.
  Future<bool> _scheduleLocalBestEffort(
    NotificationModel notification, {
    required String label,
  }) async {
    // Στο Web και στα Windows δεν υπάρχουν τοπικές ειδοποιήσεις:
    // δεν είναι αποτυχία (E171 follow-up / E172).
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.windows) {
      return false;
    }

    try {
      final hasPerm = await _service.hasPermissions();
      if (!hasPerm) {
        DebugConfig.print(
          '⚠️ No permissions -> skipping local schedule ($label): ${notification.uuid}',
        );
        return true;
      }
      await _service.scheduleNotification(notification);
      return false;
    } catch (e) {
      DebugConfig.print(
        '⚠️ Local schedule failed ($label): ${notification.uuid}: $e',
      );
      return true;
    }
  }

  /// E171: διαβάζει το τρέχον μοντέλο πριν τη γραφή, χτίζει ένα atomic
  /// WriteBatch (τρέχον + πιθανή επόμενη εμφάνιση) και επιστρέφει null όταν
  /// δεν επιτρέπεται καμία εγγραφή (άγνωστο/διαγραμμένο/ήδη delivered).
  ({WriteBatch batch, NotificationModel current, NotificationModel? next, int opCount})?
  _buildDeliverPlan(
    String notificationId, {
    required bool hideCurrent,
    required DateTime now,
  }) {
    NotificationModel? current;
    for (final n in _notifications) {
      if (n.uuid == notificationId) {
        current = n;
        break;
      }
    }
    if (current == null) return null;
    if (current.deleted) return null;
    if (current.deliveredAt != null) return null;

    final next = _buildNextRecurringOccurrence(current, now);
    final col = _notificationsCol();
    final batch = _db.batch();
    final stamp = Timestamp.now();
    batch.update(col.doc(notificationId), <String, dynamic>{
      'delivered_at': stamp,
      if (hideCurrent) 'dismissed_at': stamp,
      if (hideCurrent) 'deleted': true,
      'updated_at': FieldValue.serverTimestamp(),
    });
    if (next != null) {
      batch.set(col.doc(next.uuid), next.toMap());
    }

    return (
      batch: batch,
      current: current,
      next: next,
      opCount: next == null ? 1 : 2,
    );
  }

  ({
    Future<WriteOutcomeResult> outcome,
    Future<bool> localScheduleFailed,
    NotificationModel current,
    NotificationModel? next,
  })?
  _startDeliverOccurrence(
    String notificationId, {
    required bool hideCurrent,
    required String label,
  }) {
    final now = DateTime.now();
    final plan = _buildDeliverPlan(
      notificationId,
      hideCurrent: hideCurrent,
      now: now,
    );
    if (plan == null) return null;

    // Ξεκινά πρώτα το Firestore commit (atomic batch) πριν από κάθε await.
    final outcomeFuture = _commit(
      plan.batch,
      label: label,
      opCount: plan.opCount,
    );

    // Παράλληλα η τοπική εργασία — χωρίς αναμονή server.
    final localFailedFuture = () async {
      await _cancelLocalBestEffort(notificationId);
      final next = plan.next;
      if (next == null) return false;
      return _scheduleLocalBestEffort(next, label: '$label next');
    }();

    return (
      outcome: outcomeFuture,
      localScheduleFailed: localFailedFuture,
      current: plan.current,
      next: plan.next,
    );
  }

  Future<void> _rollbackLocalDeliver(
    NotificationModel current,
    NotificationModel? next,
  ) async {
    if (next != null) {
      await _cancelLocalBestEffort(next.uuid);
    }
    if (!current.deleted &&
        current.deliveredAt == null &&
        current.scheduledFor.isAfter(DateTime.now())) {
      await _scheduleLocalBestEffort(current, label: 'rollback deliver');
    }
  }

  Future<void> _finishDeliverOccurrence(
    String notificationId,
    ({
      Future<WriteOutcomeResult> outcome,
      Future<bool> localScheduleFailed,
      NotificationModel current,
      NotificationModel? next,
    }) started,
  ) async {
    try {
      final result = await started.outcome;
      final localFailed = await started.localScheduleFailed;
      if (result.outcome == WriteOutcome.denied ||
          result.outcome == WriteOutcome.failed) {
        await _rollbackLocalDeliver(started.current, started.next);
      }
      if (localFailed) {
        DebugConfig.print(
          '⚠️ Deliver: local schedule failed (id=$notificationId)',
        );
      }
      DebugConfig.print(
        '✅ Notification marked as delivered: $notificationId (${result.outcome})',
      );
    } catch (e) {
      DebugConfig.print('⚠️ Deliver finish failed ($notificationId): $e');
    } finally {
      _catchUpInProgress.remove(notificationId);
    }
  }


  // ============================================================
  // CRUD OPERATIONS (OFFLINE-FIRST local scheduling)
  // ============================================================

  /// Create new notification (offline-first)
  ///
  /// E171: επιστρέφει typed έκβαση + flag αποτυχίας τοπικού προγραμματισμού.
  Future<({String uuid, WriteOutcomeResult result, bool localScheduleFailed})>
  createNotification({
    required String title,
    required String message,
    required DateTime scheduledFor,
    String type = 'reminder',
    String? relatedId,
    String? relatedType,

    // ✅ recurring
    bool isRecurring = false,
    String? frequency, // daily|weekly|monthly
    int? frequencyInterval, // 1,2,3...
    bool skipWeekends = false,

    // ✅ REQUIRED stop condition (when recurring)
    DateTime? recurringEndAt, // date-only preferred
    int? maxOccurrences, // total (including root)
  }) async {
    final now = DateTime.now();

    // ✅ Validate recurring constraints (only daily/weekly/monthly)
    if (isRecurring) {
      const allowed = {'daily', 'weekly', 'monthly'};
      final f = (frequency ?? '').trim();
      if (!allowed.contains(f)) {
        throw Exception('Invalid frequency. Use: daily | weekly | monthly');
      }
      if ((frequencyInterval ?? 1) <= 0) {
        throw Exception('Invalid frequency_interval (must be >= 1)');
      }

      // ✅ stop condition required: end date OR max occurrences
      final hasEnd = recurringEndAt != null;
      final hasMax = (maxOccurrences ?? 0) > 0;
      if (!hasEnd && !hasMax) {
        throw Exception('Recurring requires end date OR max occurrences');
      }
      if (hasEnd && hasMax) {
        // keep safe: allow but it will stop on whichever triggers first
        DebugConfig.print('⚠️ Recurring has BOTH endAt and maxOccurrences; will stop by both limits.');
      }
      if (hasEnd) {
        final endOnly = DateTime(recurringEndAt.year, recurringEndAt.month, recurringEndAt.day);
        final firstOnly = DateTime(scheduledFor.year, scheduledFor.month, scheduledFor.day);
        if (endOnly.isBefore(firstOnly)) {
          throw Exception('Recurring end date cannot be before first occurrence');
        }
        recurringEndAt = endOnly;
      }
      if (hasMax && (maxOccurrences ?? 0) < 1) {
        throw Exception('maxOccurrences must be >= 1');
      }
    } else {
      recurringEndAt = null;
      maxOccurrences = null;
    }

    final col = _notificationsCol();
    final uuid = col.doc().id;

    final notification = NotificationModel(
      uuid: uuid,
      userId: userId,
      type: type,
      title: title,
      message: message,
      scheduledFor: scheduledFor,
      relatedId: relatedId,
      relatedType: relatedType,
      deliveredAt: null,
      readAt: null,
      dismissedAt: null,
      createdAt: now,
      updatedAt: now,
      deleted: false,

      // ✅ RECURRING
      isRecurring: isRecurring,
      frequency: isRecurring ? frequency : null,
      frequencyInterval: isRecurring ? (frequencyInterval ?? 1) : null,
      skipWeekends: isRecurring ? skipWeekends : false,

      // ✅ SERIES (only for recurring)
      seriesId: isRecurring ? uuid : null,
      occurrenceIndex: isRecurring ? 0 : null,

      // ✅ STOP CONDITION
      recurringEndAt: isRecurring ? recurringEndAt : null,
      maxOccurrences: isRecurring ? maxOccurrences : null,
    );

    // 1) Ξεκινά πρώτα το Firestore write (offline → pending writes)
    final batch = _db.batch();
    batch.set(col.doc(uuid), notification.toMap());
    final outcomeFuture = _commit(
      batch,
      label: 'Notification create',
      opCount: 1,
    );

    // 2) Τοπικός προγραμματισμός best-effort, χωρίς abort του write
    final localFailedFuture = _scheduleLocalBestEffort(
      notification,
      label: 'create',
    );

    final result = await outcomeFuture;
    final localFailed = await localFailedFuture;

    if (result.outcome == WriteOutcome.denied ||
        result.outcome == WriteOutcome.failed) {
      await _cancelLocalBestEffort(uuid);
    }

    DebugConfig.print(
      '✅ Notification created: $uuid (${result.outcome}, localFailed=$localFailed)',
    );
    return (
      uuid: uuid,
      result: result,
      localScheduleFailed: localFailed,
    );
  }

  /// Update existing notification (offline-first)
  ///
  /// E171: επιστρέφει typed έκβαση + flag αποτυχίας τοπικού προγραμματισμού.
  Future<({WriteOutcomeResult result, bool localScheduleFailed})>
  updateNotification({
    required String notificationId,
    String? title,
    String? message,
    DateTime? scheduledFor,

    // ✅ recurring (optional)
    bool? isRecurring,
    String? frequency,
    int? frequencyInterval,
    bool? skipWeekends,

    // ✅ stop condition (optional)
    DateTime? recurringEndAt,
    int? maxOccurrences,
  }) async {
    final now = DateTime.now();

    final existing = _notifications.cast<NotificationModel?>().firstWhere(
          (n) => n?.uuid == notificationId,
      orElse: () => null,
    );

    final newTitle = title ?? existing?.title ?? 'Υπενθύμιση';
    final newMessage = message ?? existing?.message ?? '';
    final newScheduledFor = scheduledFor ?? existing?.scheduledFor ?? now;

    // ✅ Determine final recurring state (keep existing if null)
    final finalIsRecurring = isRecurring ?? existing?.isRecurring ?? false;

    // ✅ Determine final stop condition values (keep existing if null)
    DateTime? finalEndAt = recurringEndAt ?? existing?.recurringEndAt;
    int? finalMaxOcc = maxOccurrences ?? existing?.maxOccurrences;

    if (finalIsRecurring) {
      const allowed = {'daily', 'weekly', 'monthly'};
      final f = (frequency ?? existing?.frequency ?? '').trim();
      if (!allowed.contains(f)) {
        throw Exception('Invalid frequency. Use: daily | weekly | monthly');
      }
      final interval = frequencyInterval ?? existing?.frequencyInterval ?? 1;
      if (interval <= 0) {
        throw Exception('Invalid frequency_interval (must be >= 1)');
      }

      // ✅ stop condition required
      final hasEnd = finalEndAt != null;
      final hasMax = (finalMaxOcc ?? 0) > 0;
      if (!hasEnd && !hasMax) {
        throw Exception('Recurring requires end date OR max occurrences');
      }
      if (hasEnd) {
        final endOnly = DateTime(finalEndAt.year, finalEndAt.month, finalEndAt.day);
        final firstOnly = DateTime(newScheduledFor.year, newScheduledFor.month, newScheduledFor.day);
        if (endOnly.isBefore(firstOnly)) {
          throw Exception('Recurring end date cannot be before first occurrence');
        }
        finalEndAt = endOnly;
      }
      if (hasMax && (finalMaxOcc ?? 0) < 1) {
        throw Exception('maxOccurrences must be >= 1');
      }
    } else {
      finalEndAt = null;
      finalMaxOcc = null;
    }

    final localUpdated = NotificationModel(
      uuid: notificationId,
      userId: userId,
      type: existing?.type ?? 'reminder',
      title: newTitle,
      message: newMessage,
      scheduledFor: newScheduledFor,
      relatedId: existing?.relatedId,
      relatedType: existing?.relatedType,
      deliveredAt: existing?.deliveredAt,
      readAt: existing?.readAt,
      dismissedAt: existing?.dismissedAt,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      deleted: existing?.deleted ?? false,

      // ✅ RECURRING
      isRecurring: finalIsRecurring,
      frequency: finalIsRecurring ? (frequency ?? existing?.frequency) : null,
      frequencyInterval: finalIsRecurring
          ? (frequencyInterval ?? existing?.frequencyInterval ?? 1)
          : null,
      skipWeekends: finalIsRecurring
          ? (skipWeekends ?? existing?.skipWeekends ?? false)
          : false,

      // (seriesId/occurrenceIndex αφήνονται ως έχουν)
      seriesId: existing?.seriesId,
      occurrenceIndex: existing?.occurrenceIndex,

      // ✅ STOP CONDITION
      recurringEndAt: finalIsRecurring ? finalEndAt : null,
      maxOccurrences: finalIsRecurring ? finalMaxOcc : null,
    );

    // Firestore update map
    final updates = <String, dynamic>{
      'updated_at': FieldValue.serverTimestamp(),
    };

    if (title != null) updates['title'] = title;
    if (message != null) updates['message'] = message;
    if (scheduledFor != null) {
      updates['scheduled_for'] = Timestamp.fromDate(scheduledFor);
    }

    // ✅ recurring updates
    if (isRecurring != null) updates['is_recurring'] = isRecurring;
    if (frequency != null) updates['frequency'] = frequency;
    if (frequencyInterval != null) updates['frequency_interval'] = frequencyInterval;
    if (skipWeekends != null) updates['skip_weekends'] = skipWeekends;

    // ✅ stop condition updates
    // IMPORTANT: keep Firestore consistent when recurring stays ON.
    // If user chose end_date -> max_occurrences should be null (and vice versa).
    if (finalIsRecurring) {
      updates['recurring_end_at'] = finalEndAt == null
          ? null
          : Timestamp.fromDate(
        DateTime(finalEndAt.year, finalEndAt.month, finalEndAt.day),
      );

      updates['max_occurrences'] = finalMaxOcc; // can be null
    }

    // If caller explicitly turned off recurring -> clear stop fields
    if (isRecurring == false) {
      updates['recurring_end_at'] = null;
      updates['max_occurrences'] = null;
    }

    // 1) Ξεκινά πρώτα το Firestore write
    final col = _notificationsCol();
    final batch = _db.batch();
    batch.update(col.doc(notificationId), updates);
    final outcomeFuture = _commit(
      batch,
      label: 'Notification update',
      opCount: 1,
    );

    // 2) Τοπικός sync best-effort (cancel → schedule αν είναι στο μέλλον)
    final localFailedFuture = () async {
      await _cancelLocalBestEffort(notificationId);
      if (newScheduledFor.isBefore(now)) {
        DebugConfig.print('⚠️ Update scheduledFor in the past -> local not scheduled');
        return false;
      }
      return _scheduleLocalBestEffort(localUpdated, label: 'update');
    }();

    final result = await outcomeFuture;
    final localFailed = await localFailedFuture;

    if (result.outcome == WriteOutcome.denied ||
        result.outcome == WriteOutcome.failed) {
      await _cancelLocalBestEffort(notificationId);
      if (existing != null &&
          !existing.deleted &&
          existing.deliveredAt == null &&
          existing.scheduledFor.isAfter(DateTime.now())) {
        await _scheduleLocalBestEffort(existing, label: 'rollback update');
      }
    }

    DebugConfig.print(
      '✅ Notification updated + local sync: $notificationId '
      '(${result.outcome}, localFailed=$localFailed)',
    );
    return (result: result, localScheduleFailed: localFailed);
  }

  /// Delete notification (soft delete) + cancel local
  ///
  /// E171: typed έκβαση + best-effort rollback τοπικής ειδοποίησης.
  Future<({WriteOutcomeResult result, bool localScheduleFailed})>
  deleteNotification(String notificationId) async {
    final existing = _notifications.cast<NotificationModel?>().firstWhere(
          (n) => n?.uuid == notificationId,
      orElse: () => null,
    );

    // 1) Ξεκινά πρώτα το Firestore write
    final col = _notificationsCol();
    final batch = _db.batch();
    batch.update(col.doc(notificationId), {
      'deleted': true,
      'updated_at': FieldValue.serverTimestamp(),
    });
    final outcomeFuture = _commit(
      batch,
      label: 'Notification delete',
      opCount: 1,
    );

    // 2) Cancel local best-effort
    final localDoneFuture = _cancelLocalBestEffort(notificationId);

    final result = await outcomeFuture;
    await localDoneFuture;

    if (result.outcome == WriteOutcome.denied ||
        result.outcome == WriteOutcome.failed) {
      if (existing != null &&
          !existing.deleted &&
          existing.deliveredAt == null &&
          existing.scheduledFor.isAfter(DateTime.now())) {
        await _scheduleLocalBestEffort(existing, label: 'rollback delete');
      }
    }

    DebugConfig.print(
      '✅ Notification deleted + local cancelled: $notificationId (${result.outcome})',
    );
    return (result: result, localScheduleFailed: false);
  }

  /// ✅ Skip ONE recurring occurrence without breaking the series:
  /// - atomic WriteBatch: τρέχον deleted+delivered, επόμενη εμφάνιση created
  /// - cancel local τρέχοντος + schedule επόμενης (best-effort)
  /// Offline-safe (pending writes ok)
  Future<({WriteOutcomeResult result, bool localScheduleFailed})>
  skipRecurringOccurrence(String notificationId) async {
    if (_catchUpInProgress.contains(notificationId)) {
      return (
        result: const WriteOutcomeResult.empty(),
        localScheduleFailed: false,
      );
    }
    _catchUpInProgress.add(notificationId);

    try {
      final started = _startDeliverOccurrence(
        notificationId,
        hideCurrent: true,
        label: 'Skip recurring occurrence',
      );
      if (started == null) {
        return (
          result: const WriteOutcomeResult.empty(),
          localScheduleFailed: false,
        );
      }

      final result = await started.outcome;
      final localFailed = await started.localScheduleFailed;

      if (result.outcome == WriteOutcome.denied ||
          result.outcome == WriteOutcome.failed) {
        await _rollbackLocalDeliver(started.current, started.next);
      }

      DebugConfig.print(
        '✅ Recurring occurrence skipped: $notificationId (${result.outcome})',
      );
      return (result: result, localScheduleFailed: localFailed);
    } finally {
      _catchUpInProgress.remove(notificationId);
    }
  }

  /// Delete entire recurring series (soft delete) + cancel local for all occurrences
  /// ✅ Offline-first: cache-first query, fallback to server when available
  ///
  /// E171: chunks ≤450, όλα τα commits ξεκινούν πριν το πρώτο await και η
  /// έκβαση συνδυάζεται με WriteOutcomeResult.combine.
  Future<({WriteOutcomeResult result, bool localScheduleFailed})>
  deleteRecurringSeries(String seriesId) async {
    final sid = seriesId.trim();
    if (sid.isEmpty) {
      return (
        result: const WriteOutcomeResult.empty(),
        localScheduleFailed: false,
      );
    }

    DebugConfig.print('🗑️ Deleting recurring series: $sid');

    final col = _notificationsCol();

    QuerySnapshot<Map<String, dynamic>>? qSnap;

    // ✅ 1) Cache-first (true offline-safe), με timeout στο server fallback
    try {
      qSnap = await col
          .where('series_id', isEqualTo: sid)
          .get(const GetOptions(source: Source.cache))
          .timeout(_writeTimeout);
    } catch (e) {
      DebugConfig.print('⚠️ Series query cache failed, fallback to server: $e');
      try {
        qSnap = await col
            .where('series_id', isEqualTo: sid)
            .get()
            .timeout(_writeTimeout);
      } catch (e2) {
        DebugConfig.print('⚠️ Series query failed, using in-memory list: $e2');
      }
    }

    // Build unique document ids (avoid duplicates + include root)
    final ids = <String>{};
    if (qSnap != null) {
      for (final d in qSnap.docs) {
        ids.add(d.id);
      }
    }
    // Ό,τι γνωρίζουμε ήδη in-memory για τη σειρά (offline-safe)
    for (final n in _notifications) {
      if ((n.seriesId ?? n.uuid) == sid) {
        ids.add(n.uuid);
      }
    }

    // Backward/edge-case safety:
    // Ensure the "root" doc (id == sid) is also included even if series_id missing.
    ids.add(sid);

    final finalIds = ids.toList();

    // ✅ 2) Ξεκινά τα commits πρώτα, παράλληλα με local cancel
    final futures = <Future<WriteOutcomeResult>>[];
    const int chunkSize = 450;
    for (var i = 0; i < finalIds.length; i += chunkSize) {
      final chunk = finalIds.sublist(
        i,
        (i + chunkSize) > finalIds.length ? finalIds.length : (i + chunkSize),
      );

      final batch = _db.batch();
      for (final id in chunk) {
        batch.update(col.doc(id), {
          'deleted': true,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      futures.add(
        _commit(
          batch,
          label: 'Delete recurring series',
          opCount: chunk.length,
        ),
      );
    }

    final localCancels = Future.wait([
      for (final id in finalIds) _cancelLocalBestEffort(id),
    ]);

    final outcomes = await Future.wait(futures);
    final result = WriteOutcomeResult.combine(outcomes);
    await localCancels;

    if (result.outcome == WriteOutcome.denied ||
        result.outcome == WriteOutcome.failed) {
      final now = DateTime.now();
      for (final n in _notifications) {
        if (finalIds.contains(n.uuid) &&
            !n.deleted &&
            n.deliveredAt == null &&
            n.scheduledFor.isAfter(now)) {
          await _scheduleLocalBestEffort(n, label: 'rollback series delete');
        }
      }
    }

    DebugConfig.print(
      '✅ Recurring series deleted: $sid (count=${finalIds.length}, ${result.outcome})',
    );
    return (result: result, localScheduleFailed: false);
  }

  /// Mark delivered (+ cancel local + atomic spawn next recurring)
  ///
  /// E171: ξεκινά το atomic WriteBatch + τοπική εργασία και επιστρέφει χωρίς
  /// να περιμένει server (offline-safe για startup/catch-up/tap).
  Future<void> markAsDelivered(String notificationId) async {
    if (_catchUpInProgress.contains(notificationId)) return;
    _catchUpInProgress.add(notificationId);

    final started = _startDeliverOccurrence(
      notificationId,
      hideCurrent: false,
      label: 'Mark notification delivered',
    );
    if (started == null) {
      _catchUpInProgress.remove(notificationId);
      return;
    }

    // Το outcome/log/rollback τρέχει στο παρασκήνιο — χωρίς αναμονή server.
    unawaited(_finishDeliverOccurrence(notificationId, started));
  }

  /// Mark read
  Future<void> markAsRead(String notificationId) async {
    try {
      await _notificationsCol().doc(notificationId).update({
        'read_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });

      DebugConfig.print('✅ Notification marked as read: $notificationId');
    } catch (e) {
      DebugConfig.print('🔴 Error marking notification as read: $e');
      rethrow;
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _disposed = true;
    _catchUpInProgress.clear();
    _autoRecurringInitialTimer?.cancel();
    _autoRecurringTimer?.cancel();
    _rescheduleDebounce?.cancel();
    _subscription?.cancel();
    super.dispose();
  }
}
