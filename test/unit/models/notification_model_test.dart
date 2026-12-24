// ============================================================
// FILE: notification_model_test.dart
// Path: test/unit/models/notification_model_test.dart
// Ρόλος: E171 — hasSameContent (ουσιαστική σύγκριση χωρίς audit timestamps).
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/models/notification_model.dart';

NotificationModel model({
  String uuid = 'n1',
  String message = 'Μήνυμα',
  DateTime? scheduledFor,
  DateTime? deliveredAt,
  DateTime? createdAt,
  DateTime? updatedAt,
  bool isRecurring = false,
  String? frequency,
  int? frequencyInterval,
  bool skipWeekends = false,
  String? seriesId,
  int? occurrenceIndex,
  DateTime? recurringEndAt,
  int? maxOccurrences,
}) {
  final base = DateTime(2026, 12, 24, 10);
  return NotificationModel(
    uuid: uuid,
    userId: 'u1',
    deviceId: 'dev1',
    type: 'reminder',
    title: 'Υπενθύμιση',
    message: message,
    scheduledFor: scheduledFor ?? base,
    deliveredAt: deliveredAt,
    createdAt: createdAt ?? base,
    updatedAt: updatedAt ?? base,
    lastModifiedDeviceId: 'dev1',
    deleted: false,
    isRecurring: isRecurring,
    frequency: frequency,
    frequencyInterval: frequencyInterval,
    skipWeekends: skipWeekends,
    seriesId: seriesId,
    occurrenceIndex: occurrenceIndex,
    recurringEndAt: recurringEndAt,
    maxOccurrences: maxOccurrences,
  );
}

void main() {
  group('E171 NotificationModel.hasSameContent', () {
    test('ίδιο περιεχόμενο με διαφορετικά createdAt/updatedAt → true', () {
      final a = model(
        createdAt: DateTime(2026, 12, 24, 10),
        updatedAt: DateTime(2026, 12, 24, 10),
      );
      final b = model(
        createdAt: DateTime(2026, 12, 24, 11),
        updatedAt: DateTime(2026, 12, 24, 12),
      );

      expect(a.hasSameContent(b), isTrue);
      expect(b.hasSameContent(a), isTrue);
    });

    test('αλλαγή message/uuid/scheduledFor → false', () {
      final base = model();
      expect(base.hasSameContent(model(message: 'Άλλο')), isFalse);
      expect(base.hasSameContent(model(uuid: 'n2')), isFalse);
      expect(
        base.hasSameContent(
          model(scheduledFor: DateTime(2026, 12, 24, 11)),
        ),
        isFalse,
      );
    });

    test('null/non-null deliveredAt → false', () {
      final pending = model();
      final delivered = model(
        deliveredAt: DateTime(2026, 12, 24, 10, 5),
      );

      expect(pending.hasSameContent(delivered), isFalse);
      expect(delivered.hasSameContent(pending), isFalse);
      expect(
        delivered.hasSameContent(
          model(deliveredAt: DateTime(2026, 12, 24, 10, 5)),
        ),
        isTrue,
      );
    });

    test('recurring πεδία συγκρίνονται', () {
      final base = model(
        isRecurring: true,
        frequency: 'daily',
        frequencyInterval: 1,
        seriesId: 'n1',
        occurrenceIndex: 0,
        maxOccurrences: 5,
      );
      expect(
        base.hasSameContent(
          model(
            isRecurring: true,
            frequency: 'daily',
            frequencyInterval: 1,
            seriesId: 'n1',
            occurrenceIndex: 0,
            maxOccurrences: 5,
          ),
        ),
        isTrue,
      );
      expect(
        base.hasSameContent(
          model(
            isRecurring: true,
            frequency: 'weekly',
            frequencyInterval: 1,
            seriesId: 'n1',
            occurrenceIndex: 0,
            maxOccurrences: 5,
          ),
        ),
        isFalse,
      );
    });
  });
}
