// ============================================================
// FILE: stats4_policy_test.dart
// Path: test/unit/core/utils/stats4_policy_test.dart
// Ρόλος: Έλεγχος της πολιτικής stats4 + του κανόνα TransactionModel.isExpenseMovement.
// Καθαρό Dart — χωρίς Firebase.
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/stats4_policy.dart';
import 'package:family_economy/models/budget_model.dart';
import 'package:family_economy/providers/transactions_provider.dart';

BudgetModel _budget({
  String uuid = 'b1',
  String? name = Stats4Policy.budgetName,
  String budgetType = 'category',
  String? categoryId = 'c1',
  String? accountId,
  DateTime? start,
  DateTime? end,
  bool deleted = false,
}) {
  return BudgetModel(
    uuid: uuid,
    userId: 'u1',
    name: name,
    budgetType: budgetType,
    categoryId: categoryId,
    accountId: accountId,
    periodType: 'monthly',
    startDate: start ?? DateTime(2026, 12, 1),
    endDate: end ?? DateTime(2026, 12, 31),
    amount: 10,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
    deleted: deleted,
  );
}

TransactionModel _tx({
  String type = 'expense',
  String? transferGroupId,
}) {
  return TransactionModel(
    id: 't1',
    userId: 'u1',
    accountId: 'a1',
    categoryId: 'c1',
    transferGroupId: transferGroupId,
    amount: 5,
    date: DateTime(2026, 12, 1),
    transactionType: type,
  );
}

void main() {
  final today = DateTime(2026, 12, 9, 15, 30);

  group('inclusiveDays', () {
    test('ίδια ημέρα = 1', () {
      expect(
        Stats4Policy.inclusiveDays(DateTime(2026, 12, 9), DateTime(2026, 12, 9)),
        1,
      );
    });

    test('εύρος που περνά αλλαγή ώρας (1/1 → 1/6) = 152', () {
      expect(
        Stats4Policy.inclusiveDays(DateTime(2026, 1, 1), DateTime(2026, 6, 1)),
        152,
      );
    });

    test('δίσεκτο έτος 28/2 → 1/3 = 3', () {
      expect(
        Stats4Policy.inclusiveDays(DateTime(2028, 2, 28), DateTime(2028, 3, 1)),
        3,
      );
    });

    test('πλήρες έτος 2026 = 365', () {
      expect(
        Stats4Policy.inclusiveDays(DateTime(2026, 1, 1), DateTime(2026, 12, 31)),
        365,
      );
    });
  });

  group('loadRange', () {
    test('όλο το ιστορικό: από το κατώτατο όριο έως σήμερα (χωρίς ώρα)', () {
      final r = Stats4Policy.loadRange(
        type: Stats4AverageWindowType.allHistory,
        today: today,
      );
      expect(r, (Stats4Policy.historyFloor, DateTime(2026, 12, 9)));
    });

    test('τρέχον έτος: 1/1 έως σήμερα', () {
      final r = Stats4Policy.loadRange(
        type: Stats4AverageWindowType.currentYear,
        today: today,
      );
      expect(r, (DateTime(2026, 1, 1), DateTime(2026, 12, 9)));
    });

    test('προσαρμογή: η λήξη κόβεται στη σήμερα', () {
      final r = Stats4Policy.loadRange(
        type: Stats4AverageWindowType.custom,
        today: today,
        customStart: DateTime(2026, 11, 1),
        customEnd: DateTime(2027, 1, 5),
      );
      expect(r, (DateTime(2026, 11, 1), DateTime(2026, 12, 9)));
    });
  });

  group('resolveWindow', () {
    test('τρέχον έτος: αρχή = πρώτο έξοδο όταν είναι μετά την 1/1', () {
      final r = Stats4Policy.resolveWindow(
        type: Stats4AverageWindowType.currentYear,
        today: today,
        firstExpenseDate: DateTime(2026, 3, 14, 18, 0),
      );
      expect(r.window!.start, DateTime(2026, 3, 14));
      expect(r.window!.end, DateTime(2026, 12, 9));
      expect(r.window!.days, 271);
    });

    test('τρέχον έτος: πρώτο έξοδο πριν την 1/1 → 1/1', () {
      final r = Stats4Policy.resolveWindow(
        type: Stats4AverageWindowType.currentYear,
        today: today,
        firstExpenseDate: DateTime(2025, 6, 1),
      );
      expect(r.window!.start, DateTime(2026, 1, 1));
    });

    test('όλο το ιστορικό: από το πρώτο έξοδο', () {
      final r = Stats4Policy.resolveWindow(
        type: Stats4AverageWindowType.allHistory,
        today: today,
        firstExpenseDate: DateTime(2025, 11, 20),
      );
      expect(r.window!.start, DateTime(2025, 11, 20));
      expect(r.window!.days, 385);
    });

    test('χωρίς έξοδα → noExpenses', () {
      final r = Stats4Policy.resolveWindow(
        type: Stats4AverageWindowType.allHistory,
        today: today,
        firstExpenseDate: null,
      );
      expect(r.window, isNull);
      expect(r.issue, Stats4WindowIssue.noExpenses);
    });

    test('προσαρμογή ελλιπής → customIncomplete', () {
      final r = Stats4Policy.resolveWindow(
        type: Stats4AverageWindowType.custom,
        today: today,
        firstExpenseDate: DateTime(2026, 1, 1),
        customStart: DateTime(2026, 11, 1),
      );
      expect(r.issue, Stats4WindowIssue.customIncomplete);
    });

    test('προσαρμογή με αρχή μετά τη λήξη → customInvalid', () {
      final r = Stats4Policy.resolveWindow(
        type: Stats4AverageWindowType.custom,
        today: today,
        firstExpenseDate: null,
        customStart: DateTime(2026, 11, 20),
        customEnd: DateTime(2026, 11, 10),
      );
      expect(r.issue, Stats4WindowIssue.customInvalid);
    });

    test('προσαρμογή: ακριβώς οι ημερομηνίες του χρήστη, λήξη ≤ σήμερα', () {
      final r = Stats4Policy.resolveWindow(
        type: Stats4AverageWindowType.custom,
        today: today,
        firstExpenseDate: null,
        customStart: DateTime(2026, 12, 1),
        customEnd: DateTime(2027, 1, 31),
      );
      expect(r.window!.start, DateTime(2026, 12, 1));
      expect(r.window!.end, DateTime(2026, 12, 9));
      expect(r.window!.days, 9);
    });
  });

  group('υπολογισμός ορίου', () {
    test('dailyAverage με 0 ημέρες δεν διαιρεί με το μηδέν', () {
      expect(Stats4Policy.dailyAverage(100, 0), 0.0);
    });

    test('suggested: 10 €/ημέρα × 30 ημέρες × (1 − 10%) = 270', () {
      expect(
        Stats4Policy.suggested(dailyAvg: 10, periodDays: 30, goalPct: 10),
        270.0,
      );
    });

    test('suggested στρογγυλοποιείται σε λεπτά', () {
      expect(
        Stats4Policy.suggested(dailyAvg: 10 / 3, periodDays: 10, goalPct: 10),
        30.0,
      );
    });
  });

  group('replaceableUuids', () {
    final start = DateTime(2026, 12, 1);
    final end = DateTime(2026, 12, 31);

    List<String> run(List<BudgetModel> existing) =>
        Stats4Policy.replaceableUuids(
          existing: existing,
          start: start,
          end: end,
        );

    test('ταιριάζει ίδιο όνομα + ίδιο εύρος + όλοι οι λογαριασμοί', () {
      expect(run([_budget(uuid: 'x')]), ['x']);
    });

    test('αγνοεί διαγραμμένα, άλλο όνομα, άλλο λογαριασμό, άλλες ημερομηνίες', () {
      expect(
        run([
          _budget(uuid: 'deleted', deleted: true),
          _budget(uuid: 'name', name: 'Άλλος'),
          _budget(uuid: 'acc', accountId: 'a1'),
          _budget(uuid: 'dates', start: DateTime(2026, 11, 1)),
        ]),
        isEmpty,
      );
    });

    test('περιλαμβάνει legacy total budget ίδιας ομάδας για αντικατάσταση', () {
      expect(
        run([
          _budget(uuid: 'total', budgetType: 'total', categoryId: null),
        ]),
        ['total'],
      );
    });
  });

  group('exclusionsLabel', () {
    test('κενή λίστα → null και αγνοεί κενά/κενά strings', () {
      expect(Stats4Policy.exclusionsLabel(const []), isNull);
      expect(Stats4Policy.exclusionsLabel(['  ', '']), isNull);
    });

    test('μία/πολλές σημειώσεις μέχρι το όριο', () {
      expect(
        Stats4Policy.exclusionsLabel(['Λογαριασμός: Κάρτα']),
        'Εξαιρούνται: Λογαριασμός: Κάρτα',
      );
      expect(
        Stats4Policy.exclusionsLabel([
          'Λογαριασμός: Κάρτα',
          'Κατηγορία: Σπίτι',
        ]),
        'Εξαιρούνται: Λογαριασμός: Κάρτα, Κατηγορία: Σπίτι',
      );
    });

    test('πάνω από το όριο → +N ακόμη και clamp max<1 σε 1', () {
      expect(
        Stats4Policy.exclusionsLabel([
          'Λογαριασμός: Α',
          'Λογαριασμός: Β',
          'Κατηγορία: Γ',
          'Κατηγορία: Δ',
        ]),
        'Εξαιρούνται: Λογαριασμός: Α, Λογαριασμός: Β, Κατηγορία: Γ +1 ακόμη',
      );
      expect(
        Stats4Policy.exclusionsLabel(
          ['Λογαριασμός: Α', 'Λογαριασμός: Β'],
          max: 0,
        ),
        'Εξαιρούνται: Λογαριασμός: Α +1 ακόμη',
      );
      expect(
        Stats4Policy.exclusionsLabel(
          ['Λογαριασμός: Α', 'Λογαριασμός: Β'],
          max: 2,
        ),
        'Εξαιρούνται: Λογαριασμός: Α, Λογαριασμός: Β',
      );
    });
  });

  group('TransactionModel.isExpenseMovement', () {
    test('έξοδο = true', () => expect(_tx().isExpenseMovement, isTrue));

    test('έσοδο = false',
        () => expect(_tx(type: 'income').isExpenseMovement, isFalse));

    test('μεταφορά (transaction_type) = false',
        () => expect(_tx(type: 'transfer').isExpenseMovement, isFalse));

    test('μεταφορά (transfer_group_id) = false',
        () => expect(_tx(transferGroupId: 'g1').isExpenseMovement, isFalse));
  });
}
