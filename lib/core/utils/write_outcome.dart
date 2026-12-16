// ============================================================
// FILE: write_outcome.dart
// Path: lib/core/utils/write_outcome.dart
// Ρόλος: Ενιαία έκβαση εγγραφής κίνησης (AUD-021).
// - Καθαρή λογική: μόνο αναμονή και ταξινόμηση — καμία Firestore κλήση.
// - confirmed: ο server επιβεβαίωσε την εγγραφή.
// - queued: η εγγραφή έμεινε στην τοπική ουρά (offline/timeout).
// - denied: οι κανόνες ασφαλείας αρνήθηκαν την εγγραφή.
// - failed: οποιοδήποτε άλλο σφάλμα.
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/user_doc_policy.dart';
import 'debug_config.dart';

/// Έκβαση μιας εγγραφής, όπως τη βλέπει η UI.
enum WriteOutcome {
  /// Ο server επιβεβαίωσε την εγγραφή.
  confirmed,

  /// Δεν επιβεβαιώθηκε εγκαίρως· η εγγραφή είναι στην τοπική ουρά.
  queued,

  /// Οι κανόνες ασφαλείας αρνήθηκαν την εγγραφή.
  denied,

  /// Αποτυχία που δεν είναι ούτε offline ούτε άρνηση κανόνων.
  failed,
}

/// Έκβαση μιας ομαδικής εγγραφής που μπορεί να χωριστεί σε πολλά chunks.
///
/// Τα [confirmedChunks] μετράνε **commits/chunks** που επιβεβαιώθηκαν — όχι
/// έγγραφα. Το [totalChunks] είναι το σύνολο των commits που ξεκίνησαν.
class WriteOutcomeResult {
  const WriteOutcomeResult({
    required this.outcome,
    required this.confirmedChunks,
    required this.totalChunks,
  });

  /// Αποτέλεσμα ενός μόνο commit.
  const WriteOutcomeResult.single(WriteOutcome outcome)
    : outcome = outcome,
      confirmedChunks = outcome == WriteOutcome.confirmed ? 1 : 0,
      totalChunks = 1;

  /// Καμία εγγραφή — επιτυχία χωρίς commits.
  const WriteOutcomeResult.empty()
    : outcome = WriteOutcome.confirmed,
      confirmedChunks = 0,
      totalChunks = 0;

  final WriteOutcome outcome;

  /// Πόσα chunks/commits επιβεβαιώθηκαν από τον server.
  final int confirmedChunks;

  /// Πόσα chunks/commits ξεκίνησαν συνολικά.
  final int totalChunks;

  /// Ένα μέρος επιβεβαιώθηκε και κάποιο άλλο δεν επιβεβαιώθηκε.
  bool get partial => confirmedChunks > 0 && outcome != WriteOutcome.confirmed;

  /// Συνδυασμός αποτελεσμάτων: αθροίζει chunks και κρατά τη χειρότερη
  /// έκβαση με σειρά `denied > failed > queued > confirmed`.
  static WriteOutcomeResult combine(Iterable<WriteOutcomeResult> results) {
    var outcome = WriteOutcome.confirmed;
    var confirmedChunks = 0;
    var totalChunks = 0;

    for (final result in results) {
      confirmedChunks += result.confirmedChunks;
      totalChunks += result.totalChunks;
      if (_priority(result.outcome) > _priority(outcome)) {
        outcome = result.outcome;
      }
    }

    return WriteOutcomeResult(
      outcome: outcome,
      confirmedChunks: confirmedChunks,
      totalChunks: totalChunks,
    );
  }

  static int _priority(WriteOutcome outcome) => switch (outcome) {
    WriteOutcome.confirmed => 0,
    WriteOutcome.queued => 1,
    WriteOutcome.failed => 2,
    WriteOutcome.denied => 3,
  };
}

/// Περιμένει την [write] έως [timeout] και ταξινομεί την έκβαση.
///
/// Η [write] πρέπει να έχει ήδη ξεκινήσει. Αν λήξει το όριο, το future
/// συνεχίζει κανονικά· τυχόν σφάλμα που φτάνει αργότερα περνά μόνο από
/// το [onLateError] (default: log χωρίς ποσά/IDs), γιατί το `Future.timeout`
/// αγνοεί τα μεταγενέστερα σφάλματα.
///
/// Το timeout σημαίνει «δεν ξέρουμε ακόμη»: η εγγραφή μπορεί να είναι στην
/// τοπική ουρά, γι' αυτό επιστρέφεται [WriteOutcome.queued] και όχι
/// [WriteOutcome.confirmed].
Future<WriteOutcome> awaitWriteOutcome<T>(
  Future<T> write, {
  Duration timeout = const Duration(seconds: 3),
  void Function(Object error)? onLateError,
}) async {
  var timedOut = false;

  unawaited(
    write.then<void>(
      (_) {},
      onError: (Object error) {
        if (!timedOut) return;
        if (onLateError != null) {
          onLateError(error);
          return;
        }
        final code = error is FirebaseException ? error.code : null;
        DebugConfig.print(
          'Write queued; late error${code == null ? '' : ' (code=$code)'}',
        );
      },
    ),
  );

  try {
    await write.timeout(
      timeout,
      onTimeout: () {
        timedOut = true;
        throw const _WriteTimeout();
      },
    );
    return WriteOutcome.confirmed;
  } on _WriteTimeout {
    DebugConfig.print('Write not confirmed in time — queued');
    return WriteOutcome.queued;
  } on TimeoutException {
    // Το ίδιο το service έληξε πριν το δικό μας όριο.
    DebugConfig.print('Write timed out — queued');
    return WriteOutcome.queued;
  } on FirebaseException catch (error) {
    switch (UserDocPolicy.writeErrorKind(error.code)) {
      case WriteErrorKind.offline:
        return WriteOutcome.queued;
      case WriteErrorKind.denied:
        return WriteOutcome.denied;
      case WriteErrorKind.other:
        return WriteOutcome.failed;
    }
  } catch (_) {
    return WriteOutcome.failed;
  }
}

/// Περιμένει ένα **online** transaction και επιστρέφει το typed αποτέλεσμά
/// του ή `null` όταν λήξει το όριο.
///
/// Δεν ταξινομεί την έκβαση: μια αμφίσημη αποτυχία (timeout, `unavailable`,
/// `aborted`, άλλο σφάλμα εκτός `permission-denied`) σημαίνει «δεν ξέρουμε»
/// και η UI δεν πρέπει να στείλει offline batch — μόνο μήνυμα και reload.
/// Τυχόν σφάλμα που φτάνει μετά το timeout περνά από το [onLateError].
Future<T?> awaitOnlineOutcome<T>(
  Future<T> write, {
  required Duration timeout,
  void Function(Object error)? onLateError,
}) async {
  var timedOut = false;

  unawaited(
    write.then<void>(
      (_) {},
      onError: (Object error) {
        if (!timedOut) return;
        if (onLateError != null) {
          onLateError(error);
          return;
        }
        final code = error is FirebaseException ? error.code : null;
        DebugConfig.print(
          'Online write finished late; error${code == null ? '' : ' (code=$code)'}',
        );
      },
    ),
  );

  try {
    return await write.timeout(
      timeout,
      onTimeout: () {
        timedOut = true;
        throw const _WriteTimeout();
      },
    );
  } on _WriteTimeout {
    DebugConfig.print('Online write not confirmed in time');
    return null;
  } on TimeoutException {
    DebugConfig.print('Online write timed out');
    return null;
  }
}

/// Εσωτερικό σήμα λήξης του δικού μας ορίου — δεν διαρρέει στον caller.
class _WriteTimeout implements Exception {
  const _WriteTimeout();
}
