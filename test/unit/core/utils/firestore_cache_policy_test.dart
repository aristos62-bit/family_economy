import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/firestore_cache_policy.dart';

void main() {
  group('FirestoreCachePolicy.persistenceEnabled', () {
    test('Web → memory-only (false)', () {
      expect(FirestoreCachePolicy.persistenceEnabled(isWeb: true), isFalse);
    });

    test('Android/Windows → persistent (true)', () {
      expect(FirestoreCachePolicy.persistenceEnabled(isWeb: false), isTrue);
    });
  });

  group('FirestoreCachePolicy.cacheSizeBytes', () {
    test('είναι 100 MB', () {
      expect(FirestoreCachePolicy.cacheSizeBytes, 104857600);
    });

    test('είναι εντός του εύρους 1 MB–100 MB του SDK', () {
      expect(
        FirestoreCachePolicy.cacheSizeBytes,
        inInclusiveRange(FirestoreCachePolicy.minCacheSizeBytes, 104857600),
      );
    });
  });

  group('FirestoreCachePolicy.shouldClearLegacyWebCache', () {
    test('Web χωρίς flag → cleanup', () {
      expect(
        FirestoreCachePolicy.shouldClearLegacyWebCache(
          isWeb: true,
          flagSet: false,
        ),
        isTrue,
      );
    });

    test('Web με flag → κανένα cleanup', () {
      expect(
        FirestoreCachePolicy.shouldClearLegacyWebCache(
          isWeb: true,
          flagSet: true,
        ),
        isFalse,
      );
    });

    test('Android/Windows → κανένα cleanup', () {
      expect(
        FirestoreCachePolicy.shouldClearLegacyWebCache(
          isWeb: false,
          flagSet: false,
        ),
        isFalse,
      );
    });
  });

  test('legacyWebCacheClearedKey είναι σταθερό', () {
    expect(
      FirestoreCachePolicy.legacyWebCacheClearedKey,
      'firestore_legacy_web_cache_cleared_v1',
    );
  });
}
