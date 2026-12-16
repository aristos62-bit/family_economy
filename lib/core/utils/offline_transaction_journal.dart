// ============================================================
// FILE: offline_transaction_journal.dart
// Path: lib/core/utils/offline_transaction_journal.dart
// Ρόλος: Καθαρό μοντέλο/κωδικοποίηση του τοπικού journal κινήσεων
// που περιμένουν συγχρονισμό (E120).
// - Χωρίς Flutter, Firebase, providers ή I/O.
// - Περιέχει μόνο IDs/τύπο/κατάσταση — ποτέ ποσά ή σημειώσεις.
// ============================================================

import 'dart:convert';

/// Είδος εγγραφής που παρακολουθεί το journal.
enum OfflineTransactionJournalKind {
  /// Άμεση δημιουργία (income/expense).
  create,

  /// Επεξεργασία υπάρχουσας κίνησης.
  edit,

  /// Δημιουργία προγραμματισμένης κίνησης.
  scheduledCreate,

  /// Offline διαγραφή (soft delete) υπάρχουσας κίνησης.
  delete,
}

/// Κατάσταση εγγραφής journal.
enum OfflineTransactionJournalStatus { pending, rejected }

/// Αιτία απόρριψης από τον server/reconciler.
enum OfflineTransactionRejectReason {
  categoryMissing,
  categoryDeleted,
  subcategoryMissing,
  subcategoryDeleted,
  unknown,
}

/// Μία εγγραφή journal.
class OfflineTransactionJournalEntry {
  const OfflineTransactionJournalEntry({
    required this.txId,
    required this.kind,
    required this.createdAt,
    this.categoryId,
    this.subcategoryId,
    this.status = OfflineTransactionJournalStatus.pending,
    this.rejectReason,
  });

  /// Doc id της κίνησης (ή του σκέλους για scheduled create).
  final String txId;

  final OfflineTransactionJournalKind kind;

  /// Αναφορές την ώρα της εγγραφής — μόνο IDs.
  final String? categoryId;
  final String? subcategoryId;

  /// ISO-8601 τοπική ώρα δημιουργίας της εγγραφής.
  final String createdAt;

  final OfflineTransactionJournalStatus status;
  final OfflineTransactionRejectReason? rejectReason;

  bool get isPending => status == OfflineTransactionJournalStatus.pending;
  bool get isRejected => status == OfflineTransactionJournalStatus.rejected;

  OfflineTransactionJournalEntry copyWith({
    OfflineTransactionJournalStatus? status,
    OfflineTransactionRejectReason? rejectReason,
  }) {
    return OfflineTransactionJournalEntry(
      txId: txId,
      kind: kind,
      categoryId: categoryId,
      subcategoryId: subcategoryId,
      createdAt: createdAt,
      status: status ?? this.status,
      rejectReason: rejectReason ?? this.rejectReason,
    );
  }

  Map<String, Object?> toJson() {
    // AUD-026: ρητό wire format, όχι `Enum.name`. Οι τιμές συμφωνούν με το
    // fromJson και με εγγραφές των εκδόσεων ≤ 2.4.11.
    return <String, Object?>{
      'tx': txId,
      'kind': switch (kind) {
        OfflineTransactionJournalKind.create => 'create',
        OfflineTransactionJournalKind.edit => 'edit',
        OfflineTransactionJournalKind.scheduledCreate => 'scheduledCreate',
        OfflineTransactionJournalKind.delete => 'delete',
      },
      'cat': categoryId,
      'sub': subcategoryId,
      'at': createdAt,
      'status': switch (status) {
        OfflineTransactionJournalStatus.pending => 'pending',
        OfflineTransactionJournalStatus.rejected => 'rejected',
      },
      'reason': switch (rejectReason) {
        null => null,
        OfflineTransactionRejectReason.categoryMissing => 'categoryMissing',
        OfflineTransactionRejectReason.categoryDeleted => 'categoryDeleted',
        OfflineTransactionRejectReason.subcategoryMissing =>
          'subcategoryMissing',
        OfflineTransactionRejectReason.subcategoryDeleted =>
          'subcategoryDeleted',
        OfflineTransactionRejectReason.unknown => 'unknown',
      },
    };
  }

  static OfflineTransactionJournalEntry? fromJson(Object? value) {
    if (value is! Map) return null;

    final txId = value['tx'];
    if (txId is! String || txId.trim().isEmpty) return null;

    final kindName = value['kind'];
    final kind = switch (kindName) {
      'create' => OfflineTransactionJournalKind.create,
      'edit' => OfflineTransactionJournalKind.edit,
      'scheduledCreate' => OfflineTransactionJournalKind.scheduledCreate,
      'delete' => OfflineTransactionJournalKind.delete,
      _ => null,
    };
    if (kind == null) return null;

    final createdAt = value['at'];
    final statusName = value['status'];
    final status = switch (statusName) {
      'pending' => OfflineTransactionJournalStatus.pending,
      'rejected' => OfflineTransactionJournalStatus.rejected,
      _ => null,
    };

    final reasonName = value['reason'];
    final reason = switch (reasonName) {
      'categoryMissing' => OfflineTransactionRejectReason.categoryMissing,
      'categoryDeleted' => OfflineTransactionRejectReason.categoryDeleted,
      'subcategoryMissing' => OfflineTransactionRejectReason.subcategoryMissing,
      'subcategoryDeleted' => OfflineTransactionRejectReason.subcategoryDeleted,
      'unknown' => OfflineTransactionRejectReason.unknown,
      _ => null,
    };

    final categoryId = value['cat'];
    final subcategoryId = value['sub'];

    return OfflineTransactionJournalEntry(
      txId: txId.trim(),
      kind: kind,
      createdAt: createdAt is String && createdAt.trim().isNotEmpty
          ? createdAt
          : DateTime.now().toIso8601String(),
      categoryId: categoryId is String && categoryId.trim().isNotEmpty
          ? categoryId.trim()
          : null,
      subcategoryId: subcategoryId is String && subcategoryId.trim().isNotEmpty
          ? subcategoryId.trim()
          : null,
      status: status ?? OfflineTransactionJournalStatus.pending,
      rejectReason: reason,
    );
  }
}

/// Κωδικοποίηση/αποκωδικοποίηση της λίστας journal.
class OfflineTransactionJournal {
  OfflineTransactionJournal._();

  static const int recordVersion = 1;

  /// Όριο ασφαλείας για τα τοπικά δεδομένα.
  static const int maxEntries = 50;

  /// Πλήρες κλειδί SharedPreferences για χρήστη.
  static String storageKey(String uid) => 'offline_tx_journal_$uid';

  static String encode(List<OfflineTransactionJournalEntry> entries) {
    final limited = _trim(entries);
    return jsonEncode(<String, Object>{
      'v': recordVersion,
      'items': limited.map((e) => e.toJson()).toList(),
    });
  }

  /// AUD-047: όριο [maxEntries] με προτεραιότητα στα pending — πρώτα
  /// θυσιάζονται τα παλαιότερα rejected, μετά τα παλαιότερα pending.
  static List<OfflineTransactionJournalEntry> _trim(
    List<OfflineTransactionJournalEntry> entries,
  ) {
    if (entries.length <= maxEntries) return entries;
    final result = List<OfflineTransactionJournalEntry>.of(entries);
    var excess = result.length - maxEntries;
    for (var i = 0; i < result.length && excess > 0; i++) {
      if (result[i].isRejected) {
        result.removeAt(i);
        i--;
        excess--;
      }
    }
    while (result.length > maxEntries) {
      result.removeAt(0);
    }
    return result;
  }

  /// Επιστρέφει κενή λίστα για κενή/κατεστραμμένη εγγραφή.
  static List<OfflineTransactionJournalEntry> decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const <OfflineTransactionJournalEntry>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return const <OfflineTransactionJournalEntry>[];
      }
      if (decoded['v'] != recordVersion) {
        return const <OfflineTransactionJournalEntry>[];
      }

      final items = decoded['items'];
      if (items is! List) return const <OfflineTransactionJournalEntry>[];

      final result = <OfflineTransactionJournalEntry>[];
      for (final item in items) {
        final entry = OfflineTransactionJournalEntry.fromJson(item);
        if (entry != null) result.add(entry);
      }
      return result;
    } catch (_) {
      return const <OfflineTransactionJournalEntry>[];
    }
  }

  /// Προσθήκη/αντικατάσταση με βάση `txId` + `kind`.
  ///
  /// Μία νεότερη εγγραφή για το ίδιο doc αντικαθιστά την παλιά, ώστε το
  /// journal να μην επαναλαμβάνει την ίδια κίνηση.
  static List<OfflineTransactionJournalEntry> upsert(
    List<OfflineTransactionJournalEntry> entries,
    OfflineTransactionJournalEntry entry,
  ) {
    final result = entries
        .where((e) => !(e.txId == entry.txId && e.kind == entry.kind))
        .toList()
      ..add(entry);

    return _trim(result);
  }

  static List<OfflineTransactionJournalEntry> remove(
    List<OfflineTransactionJournalEntry> entries, {
    required String txId,
    required OfflineTransactionJournalKind kind,
  }) {
    return entries
        .where((e) => !(e.txId == txId && e.kind == kind))
        .toList();
  }
}
