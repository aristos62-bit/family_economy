// E167: ο E120 reconciler στήνεται μετά τα Firestore settings και τον
// καθαρισμό cache, και πριν το runApp.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('E167: σειρά εκκίνησης του _setupOfflineReconciler', () {
    final source = File('lib/main.dart').readAsStringSync();
    const call = '_setupOfflineReconciler(connectivityService);';

    final callIndex = source.indexOf(call);
    expect(callIndex, isNot(-1));
    expect(source.lastIndexOf(call), callIndex, reason: 'μία μόνο κλήση');

    for (final step in const [
      'FirebaseFirestore.instance.settings = Settings(',
      'SessionCleanupService.instance.runStartupCleanup(',
      'await _clearLegacyWebCacheIfNeeded();',
      'FirebaseFirestore.setLoggingEnabled(',
    ]) {
      final index = source.indexOf(step);
      expect(index, isNot(-1), reason: step);
      expect(index, lessThan(callIndex), reason: step);
    }

    // Το πρώτο runApp του αρχείου είναι του ErrorApp· ζητείται το κύριο.
    expect(
      source.indexOf('DebugConfig.startup("runApp starting");'),
      greaterThan(callIndex),
    );
  });
}
