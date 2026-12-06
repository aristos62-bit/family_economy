// ============================================================
// FILE: write_outcome_test.dart
// Path: test/unit/core/utils/write_outcome_test.dart
// Ρόλος: Έλεγχος της ενιαίας έκβασης εγγραφής (AUD-021).
// Καθαρό Dart — χωρίς Firebase init / widgets.
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/write_outcome.dart';

const Duration _shortTimeout = Duration(milliseconds: 20);

FirebaseException _firebaseError(String code) =>
    FirebaseException(plugin: 'test', code: code);

void main() {
  group('awaitWriteOutcome — επιτυχία', () {
    test('ολοκλήρωση εντός ορίου → confirmed', () async {
      final outcome = await awaitWriteOutcome(
        Future<void>.value(),
        timeout: _shortTimeout,
      );

      expect(outcome, WriteOutcome.confirmed);
    });
  });

  group('awaitWriteOutcome — offline / timeout', () {
    for (final code in <String>[
      'unavailable',
      'deadline-exceeded',
      'network-request-failed',
    ]) {
      test('$code → queued', () async {
        final outcome = await awaitWriteOutcome(
          Future<void>.error(_firebaseError(code)),
          timeout: _shortTimeout,
        );

        expect(outcome, WriteOutcome.queued);
      });
    }

    test('λήξη ορίου → queued', () async {
      final pending = Completer<void>();

      final outcome = await awaitWriteOutcome(
        pending.future,
        timeout: _shortTimeout,
      );

      expect(outcome, WriteOutcome.queued);
    });

    test('TimeoutException από το service → queued', () async {
      final outcome = await awaitWriteOutcome(
        Future<void>.error(TimeoutException('service')),
        timeout: _shortTimeout,
      );

      expect(outcome, WriteOutcome.queued);
    });
  });

  group('awaitWriteOutcome — αποτυχίες', () {
    test('permission-denied → denied', () async {
      final outcome = await awaitWriteOutcome(
        Future<void>.error(_firebaseError('permission-denied')),
        timeout: _shortTimeout,
      );

      expect(outcome, WriteOutcome.denied);
    });

    test('άλλος κωδικός Firestore → failed', () async {
      final outcome = await awaitWriteOutcome(
        Future<void>.error(_firebaseError('not-found')),
        timeout: _shortTimeout,
      );

      expect(outcome, WriteOutcome.failed);
    });

    test('μη-FirebaseException → failed', () async {
      final outcome = await awaitWriteOutcome(
        Future<void>.error(StateError('boom')),
        timeout: _shortTimeout,
      );

      expect(outcome, WriteOutcome.failed);
    });
  });

  group('awaitWriteOutcome — καθυστερημένο σφάλμα', () {
    test('σφάλμα μετά το timeout → callback, όχι αλλαγή έκβασης', () async {
      final pending = Completer<void>();
      Object? lateError;

      final outcome = await awaitWriteOutcome(
        pending.future,
        timeout: _shortTimeout,
        onLateError: (error) => lateError = error,
      );

      final error = _firebaseError('permission-denied');
      pending.completeError(error);
      await Future<void>.delayed(Duration.zero);

      expect(outcome, WriteOutcome.queued);
      expect(lateError, same(error));
    });

    test('επιτυχία μετά το timeout → κανένα callback', () async {
      final pending = Completer<void>();
      var called = false;

      final outcome = await awaitWriteOutcome(
        pending.future,
        timeout: _shortTimeout,
        onLateError: (_) => called = true,
      );

      pending.complete();
      await Future<void>.delayed(Duration.zero);

      expect(outcome, WriteOutcome.queued);
      expect(called, isFalse);
    });
  });

  group('awaitOnlineOutcome — επιτυχία', () {
    test('επιστρέφει το typed αποτέλεσμα', () async {
      final outcome = await awaitOnlineOutcome<int>(
        Future<int>.value(7),
        timeout: _shortTimeout,
      );

      expect(outcome, 7);
    });
  });

  group('awaitOnlineOutcome — αμφίσημη αποτυχία', () {
    test('timeout → null (όχι offline batch)', () async {
      final pending = Completer<int>();

      final outcome = await awaitOnlineOutcome<int>(
        pending.future,
        timeout: _shortTimeout,
      );

      expect(outcome, isNull);

      pending.complete(1);
      await Future<void>.delayed(Duration.zero);
    });

    test('TimeoutException από το service → null', () async {
      final outcome = await awaitOnlineOutcome<int>(
        Future<int>.error(TimeoutException('service')),
        timeout: const Duration(seconds: 5),
      );

      expect(outcome, isNull);
    });
  });

  group('awaitOnlineOutcome — σφάλματα', () {
    test('permission-denied → propagates για denied μήνυμα', () async {
      final error = _firebaseError('permission-denied');

      await expectLater(
        awaitOnlineOutcome<int>(
          Future<int>.error(error),
          timeout: const Duration(seconds: 5),
        ),
        throwsA(same(error)),
      );
    });

    test('unavailable → propagates (δεν γίνεται queued)', () async {
      final error = _firebaseError('unavailable');

      await expectLater(
        awaitOnlineOutcome<int>(
          Future<int>.error(error),
          timeout: const Duration(seconds: 5),
        ),
        throwsA(same(error)),
      );
    });

    test('καθυστερημένο σφάλμα μετά το timeout → callback', () async {
      final pending = Completer<int>();
      Object? lateError;

      final outcome = await awaitOnlineOutcome<int>(
        pending.future,
        timeout: _shortTimeout,
        onLateError: (error) => lateError = error,
      );

      final error = _firebaseError('aborted');
      pending.completeError(error);
      await Future<void>.delayed(Duration.zero);

      expect(outcome, isNull);
      expect(lateError, same(error));
    });
  });
}
