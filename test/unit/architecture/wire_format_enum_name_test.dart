// ============================================================
// FILE: wire_format_enum_name_test.dart
// Path: test/unit/architecture/wire_format_enum_name_test.dart
// Ρόλος: AUD-026 — φύλακας κατά της χρήσης `Enum.name` ως wire format
// στα μονοπάτια της δεξαμενής (Firestore `tank_type` / `dimensions_by_type`).
// ============================================================

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Directory _findProjectRoot() {
  var dir = Directory.current;
  for (var i = 0; i < 10; i++) {
    final separator = Platform.pathSeparator;
    if (File('${dir.path}${separator}pubspec.yaml').existsSync() &&
        Directory('${dir.path}${separator}lib').existsSync()) {
      return dir;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  throw StateError(
    'Δεν βρέθηκε η ρίζα του project (pubspec.yaml + lib/). '
    'Τρέξε το test από τη ρίζα: flutter test',
  );
}

String _relativePath(Directory root, File file) {
  final separator = Platform.pathSeparator;
  final prefix = root.path.endsWith(separator)
      ? root.path
      : '${root.path}$separator';
  return file.path
      .substring(prefix.length)
      .replaceAll(Platform.pathSeparator, '/');
}

void main() {
  test('AUD-026: κανένα Enum.name σε wire-format μονοπάτι δεξαμενής', () {
    final root = _findProjectRoot();
    final libDir = Directory('${root.path}${Platform.pathSeparator}lib');
    final violations = <String>[];
    var scanned = 0;

    final files = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));

    for (final file in files) {
      final content = file.readAsStringSync();
      final isTarget = content.contains('TankType') ||
          content.contains('tank_type') ||
          content.contains('dimensionsByType');
      if (!isTarget) continue;
      scanned++;

      final lines = content.split('\n');
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final code = line.split('//').first;
        if (!code.contains('.name')) continue;
        if (!code.contains('type') && !code.contains('Type')) continue;
        if (line.contains('// enum-name-ok:')) continue;

        violations.add(
          '${_relativePath(root, file)}:${i + 1}: .name σε wire-format '
          'μονοπάτι. Αν είναι πεδίο μοντέλου (όχι enum), πρόσθεσε '
          '// enum-name-ok: <λόγος>.',
        );
      }
    }

    expect(
      scanned,
      greaterThanOrEqualTo(3),
      reason: 'Ο έλεγχος δεν βρήκε αρχεία-στόχους (TankType/tank_type/'
          'dimensionsByType) — ελέγξε ότι τρέχει από τη ρίζα του project.',
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
