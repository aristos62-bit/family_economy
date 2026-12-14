// ============================================================
// FILE: movement_sum_guard_test.dart
// Path: test/unit/core/utils/movement_sum_guard_test.dart
// Ρόλος: E127 — αρχιτεκτονικός φρουρός του SPoT:
// - κάθε επιφάνεια έχει καταχώρηση στο μητρώο και χρησιμοποιείται,
// - κανένα UI αρχείο δεν αθροίζει ποσά κίνησης τοπικά (`+= ...amount`),
// - οι παλιές διπλές συναθροίσεις δεν επέστρεψαν στον provider.
// ============================================================

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/movement_sum_policy.dart';

List<File> _dartFiles(String root) => Directory(root)
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'))
    .toList();

/// Αθροίσεις ποσού κίνησης εκτός του policy: `x += t.amount`,
/// `total = total + t.amount`, `s + r.amount.abs()` — ανεξάρτητα από τη γραφή
/// (F3). Ο δέκτης περιορίζεται σε ονόματα κίνησης/γραμμής, ώστε να μη
/// μπερδεύονται ποσά που δεν είναι κίνηση (π.χ. `b.amount` = προϋπολογισμός).
final RegExp _localAmountSum = RegExp(
  r'(?:\+=|\+)\s*\(?\s*'
  r'(?:movement|transaction|trans|row|tx|trx|m|t|r)\.amount(?:\.abs\(\))?\b',
);

/// F3: `fold`/`reduce` πάνω σε ποσά κίνησης. Τα ορίσματα σπάνε σε γραμμές, γι'
/// αυτό ο έλεγχος γίνεται σε μονόχωρο αντίγραφο του αρχείου.
final RegExp _localAmountFold = RegExp(
  r'\.(?:fold|reduce)(?:<[^>]*>)?\([^;]{0,200}?'
  r'(?:movement|transaction|trans|row|tx|trx|m|t|r)\.amount(?:\.abs\(\))?\b',
);

/// F3: `map((t) => t.amount)` που καταλήγει σε `fold`/`reduce`.
final RegExp _localAmountMapReduce = RegExp(
  r'\.map\(\s*\(?\s*'
  r'(?:movement|transaction|trans|row|tx|trx|m|t|r)\s*\)?\s*=>\s*'
  r'(?:movement|transaction|trans|row|tx|trx|m|t|r)\.amount(?:\.abs\(\))?\s*\)'
  r'\s*\.(?:reduce|fold)\b',
);

void main() {
  test('κάθε MovementSurface έχει καταχώρηση στο μητρώο', () {
    for (final surface in MovementSurface.values) {
      expect(
        MovementSumPolicy.surfaces.containsKey(surface),
        isTrue,
        reason: 'λείπει spec για $surface',
      );
    }
    expect(
      MovementSumPolicy.surfaces.length,
      MovementSurface.values.length,
    );
  });

  test('κάθε MovementSurface χρησιμοποιείται στο lib/', () {
    final sources = _dartFiles('lib')
        .where((file) => !file.path.endsWith('movement_sum_policy.dart'))
        .map((file) => file.readAsStringSync())
        .join('\n');

    for (final surface in MovementSurface.values) {
      expect(
        sources.contains('MovementSurface.${surface.name}'),
        isTrue,
        reason: '$surface δεν χρησιμοποιείται πουθενά στο lib/',
      );
    }
  });

  test('καμία τοπική άθροιση ποσού κίνησης στο lib/', () {
    final offenders = <String>[];
    for (final file in _dartFiles('lib')) {
      if (file.path.endsWith('movement_sum_policy.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (_localAmountSum.hasMatch(lines[i])) {
          offenders.add('${file.path}:${i + 1}: ${lines[i].trim()}');
        }
      }

      // F3: fold/reduce/map — σε μονόχωρο κείμενο, γιατί τα ορίσματα σπάνε.
      final flat = lines.join(' ').replaceAll(RegExp(r'\s+'), ' ');
      if (_localAmountFold.hasMatch(flat) ||
          _localAmountMapReduce.hasMatch(flat)) {
        offenders.add('${file.path}: fold/reduce/map πάνω σε .amount');
      }
    }

    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  // F3: αυτοέλεγχος του guard — αν το regex χαλάσει, πρέπει να φαίνεται.
  group('F3: το guard πιάνει όλες τις γραφές τοπικής άθροισης', () {
    test('πρόσθεση με += ή με ανάθεση (ανεξάρτητα από όνομα)', () {
      expect(_localAmountSum.hasMatch('total += t.amount.abs();'), isTrue);
      expect(_localAmountSum.hasMatch('total = total + t.amount;'), isTrue);
      expect(_localAmountSum.hasMatch('income = income + r.amount;'), isTrue);
      expect(
        _localAmountSum.hasMatch('total + movement.amount.abs();'),
        isTrue,
      );
    });

    test('fold / reduce / map πάνω σε ποσά κίνησης', () {
      expect(
        _localAmountFold.hasMatch(
          'final sum = txs.fold(0.0, (a, t) => a + t.amount);',
        ),
        isTrue,
      );
      expect(
        _localAmountFold.hasMatch(
          'final sum = txs.fold<double>(0, (a, tx) => a + tx.amount.abs());',
        ),
        isTrue,
      );
      expect(
        _localAmountMapReduce.hasMatch(
          'txs.where((t) => true).map((t) => t.amount).reduce((a, b) => a + b)',
        ),
        isTrue,
      );
      expect(
        _localAmountMapReduce.hasMatch(
          'txs.map((tx) => tx.amount.abs()).fold(0.0, (a, b) => a + b)',
        ),
        isTrue,
      );
    });

    test('δεν πιάνει ποσά που δεν είναι ποσό κίνησης', () {
      expect(_localAmountSum.hasMatch('subSum + amount'), isFalse);
      expect(_localAmountSum.hasMatch('total + r.suggestedBudget'), isFalse);
      expect(_localAmountSum.hasMatch('totalAmount += b.amount;'), isFalse);
      expect(_localAmountSum.hasMatch('total += budget.amount;'), isFalse);
      expect(
        _localAmountFold.hasMatch(
          'final t = results.fold(0.0, (s, r) => s + r.suggestedBudget);',
        ),
        isFalse,
      );
      expect(
        _localAmountFold.hasMatch(
          'final t = rows.fold(0.0, (s, r) => s + r.suggestedBudget);',
        ),
        isFalse,
      );
      // Η «νόμιμη» διαδρομή: άθροισμα γραμμών μέσω sumAmounts.
      expect(
        _localAmountFold.hasMatch(
          'MovementSumPolicy.sumAmounts(rows.map((r) => r.amount))',
        ),
        isFalse,
      );
    });
  });

  test('ο provider δεν ξαναπέκτησε διπλά φίλτρα/αθροίσματα', () {
    final source =
        File('lib/providers/transactions_provider.dart').readAsStringSync();

    for (final removed in <String>[
      'getFilteredTransactionsForPeriod',
      'getIncomeTransactions',
      'getExpenseTransactions',
      'groupByCategory',
      'groupBySubcategory',
    ]) {
      expect(
        source.contains(removed),
        isFalse,
        reason: '$removed πρέπει να λείπει — η πηγή είναι το MovementSumPolicy',
      );
    }
  });
}
