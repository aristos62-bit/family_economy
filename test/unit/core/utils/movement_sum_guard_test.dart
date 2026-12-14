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

/// Αθροίσεις ποσού κίνησης εκτός του policy: `x += t.amount`, `x += tx.amount.abs()`.
final RegExp _localAmountSum = RegExp(
  r'\b\w+\s*\+=\s*(?:t|tx|trx|m|movement|trans|transaction)\.amount(?:\.abs\(\))?\s*;',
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
    }

    expect(offenders, isEmpty, reason: offenders.join('\n'));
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
