import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:family_economy/core/utils/session_cleanup_policy.dart';

void main() {
  group('SessionCleanupPolicy encode/decode', () {
    test('roundtrip logout', () {
      const pending = SessionCleanupPending(
        mode: SessionCleanupMode.logout,
        uid: 'user-1',
      );
      final decoded = SessionCleanupPolicy.decodePending(
        SessionCleanupPolicy.encodePending(pending),
      );

      expect(decoded, isNotNull);
      expect(decoded!.mode, SessionCleanupMode.logout);
      expect(decoded.uid, 'user-1');
    });

    test('roundtrip deletion', () {
      const pending = SessionCleanupPending(
        mode: SessionCleanupMode.deletion,
        uid: 'user-2',
      );
      final decoded = SessionCleanupPolicy.decodePending(
        SessionCleanupPolicy.encodePending(pending),
      );

      expect(decoded!.mode, SessionCleanupMode.deletion);
      expect(decoded.uid, 'user-2');
    });

    test('AUD-026: encode γράφει ρητά logout/deletion', () {
      final logout = jsonDecode(
        SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.logout,
            uid: 'user-1',
          ),
        ),
      ) as Map<String, dynamic>;
      final deletion = jsonDecode(
        SessionCleanupPolicy.encodePending(
          const SessionCleanupPending(
            mode: SessionCleanupMode.deletion,
            uid: 'user-2',
          ),
        ),
      ) as Map<String, dynamic>;

      expect(logout['mode'], 'logout');
      expect(deletion['mode'], 'deletion');
      expect(logout['v'], 1);
      expect(deletion['v'], 1);
    });

    test('AUD-026: decode τιμής γραμμένης από την 2.4.11', () {
      final decoded = SessionCleanupPolicy.decodePending(
        '{"v":1,"mode":"deletion","uid":"user-legacy"}',
      );

      expect(decoded, isNotNull);
      expect(decoded!.mode, SessionCleanupMode.deletion);
      expect(decoded.uid, 'user-legacy');
    });

    test('null/κενό → null', () {
      expect(SessionCleanupPolicy.decodePending(null), isNull);
      expect(SessionCleanupPolicy.decodePending(''), isNull);
      expect(SessionCleanupPolicy.decodePending('   '), isNull);
    });

    test('κατεστραμμένο JSON → null', () {
      expect(SessionCleanupPolicy.decodePending('{not-json'), isNull);
    });

    test('άγνωστη έκδοση → null', () {
      expect(
        SessionCleanupPolicy.decodePending(
          '{"v":2,"mode":"logout","uid":"user-1"}',
        ),
        isNull,
      );
    });

    test('άγνωστο mode → null', () {
      expect(
        SessionCleanupPolicy.decodePending(
          '{"v":1,"mode":"other","uid":"user-1"}',
        ),
        isNull,
      );
    });

    test('κενό uid → null', () {
      expect(
        SessionCleanupPolicy.decodePending('{"v":1,"mode":"logout","uid":""}'),
        isNull,
      );
    });

    test('λείπον πεδίο → null', () {
      expect(
        SessionCleanupPolicy.decodePending('{"v":1,"mode":"logout"}'),
        isNull,
      );
    });
  });

  group('SessionCleanupPolicy.startupAction', () {
    const pending = SessionCleanupPending(
      mode: SessionCleanupMode.logout,
      uid: 'user-1',
    );
    const deletion = SessionCleanupPending(
      mode: SessionCleanupMode.deletion,
      uid: 'user-1',
    );

    test('χωρίς pending → none', () {
      expect(
        SessionCleanupPolicy.startupAction(
          pending: null,
          currentUid: 'user-1',
          authConfirmed: true,
        ),
        SessionCleanupAction.none,
      );
    });

    test('χωρίς επιβεβαιωμένο auth state → none', () {
      expect(
        SessionCleanupPolicy.startupAction(
          pending: pending,
          currentUid: null,
          authConfirmed: false,
        ),
        SessionCleanupAction.none,
      );
    });

    test('ίδιος χρήστης → cancelPending', () {
      expect(
        SessionCleanupPolicy.startupAction(
          pending: pending,
          currentUid: 'user-1',
          authConfirmed: true,
        ),
        SessionCleanupAction.cancelPending,
      );
    });

    test('ίδιος χρήστης με deletion → cancelPending', () {
      expect(
        SessionCleanupPolicy.startupAction(
          pending: deletion,
          currentUid: 'user-1',
          authConfirmed: true,
        ),
        SessionCleanupAction.cancelPending,
      );
    });

    test('logout χωρίς χρήστη → clearCache', () {
      expect(
        SessionCleanupPolicy.startupAction(
          pending: pending,
          currentUid: null,
          authConfirmed: true,
        ),
        SessionCleanupAction.clearCache,
      );
    });

    test('logout με άλλο χρήστη → clearCache', () {
      expect(
        SessionCleanupPolicy.startupAction(
          pending: pending,
          currentUid: 'user-2',
          authConfirmed: true,
        ),
        SessionCleanupAction.clearCache,
      );
    });

    test('deletion χωρίς χρήστη → clearCacheAndPrefs', () {
      expect(
        SessionCleanupPolicy.startupAction(
          pending: deletion,
          currentUid: null,
          authConfirmed: true,
        ),
        SessionCleanupAction.clearCacheAndPrefs,
      );
    });

    test('deletion με άλλο χρήστη → clearCacheAndPrefs', () {
      expect(
        SessionCleanupPolicy.startupAction(
          pending: deletion,
          currentUid: 'user-2',
          authConfirmed: true,
        ),
        SessionCleanupAction.clearCacheAndPrefs,
      );
    });
  });

  group('SessionCleanupPolicy cache/πλατφόρμα', () {
    test('Web → no-op', () {
      expect(
        SessionCleanupPolicy.shouldClearFirestoreCache(isWeb: true),
        isFalse,
      );
    });

    test('Android/Windows → καθαρισμός', () {
      expect(
        SessionCleanupPolicy.shouldClearFirestoreCache(isWeb: false),
        isTrue,
      );
    });

    test('pending key είναι σταθερό', () {
      expect(SessionCleanupPolicy.pendingKey, 'session_cleanup_pending_v1');
    });
  });

  group('SessionCleanupPolicy.isUserScopedKey', () {
    const uid = 'uid-123';

    test('δέχεται όλα τα per-uid κλειδιά', () {
      expect(
        SessionCleanupPolicy.isUserScopedKey('chart_order_$uid', uid),
        isTrue,
      );
      expect(
        SessionCleanupPolicy.isUserScopedKey('chart_visibility_$uid', uid),
        isTrue,
      );
      expect(
        SessionCleanupPolicy.isUserScopedKey('excluded_accounts_$uid', uid),
        isTrue,
      );
      // AUD-009: σημάδι έμπιστης συσκευής.
      expect(
        SessionCleanupPolicy.isUserScopedKey('trusted_device_$uid', uid),
        isTrue,
      );
      for (var i = 1; i <= 6; i++) {
        expect(
          SessionCleanupPolicy.isUserScopedKey('graf${i}_period_$uid', uid),
          isTrue,
        );
      }
      // AUD-033: χρονόμετρο αυτόματης εκκαθάρισης tombstones.
      expect(
        SessionCleanupPolicy.isUserScopedKey('auto_cleanup_last_run_$uid', uid),
        isTrue,
      );
    });

    test('απορρίπτει κλειδιά άλλου uid', () {
      expect(
        SessionCleanupPolicy.isUserScopedKey('chart_order_uid-999', uid),
        isFalse,
      );
      expect(
        SessionCleanupPolicy.isUserScopedKey('graf1_period_uid-999', uid),
        isFalse,
      );
      expect(
        SessionCleanupPolicy.isUserScopedKey('trusted_device_uid-999', uid),
        isFalse,
      );
      expect(
        SessionCleanupPolicy.isUserScopedKey(
          'auto_cleanup_last_run_uid-999',
          uid,
        ),
        isFalse,
      );
    });

    test('απορρίπτει global κλειδιά', () {
      for (final key in SessionCleanupPolicy.preservedGlobalKeys) {
        expect(SessionCleanupPolicy.isUserScopedKey(key, uid), isFalse);
      }
    });

    test('απορρίπτει μη έγκυρες περιόδους', () {
      expect(
        SessionCleanupPolicy.isUserScopedKey('graf_period_$uid', uid),
        isFalse,
      );
      expect(
        SessionCleanupPolicy.isUserScopedKey('grafX_period_$uid', uid),
        isFalse,
      );
      expect(
        SessionCleanupPolicy.isUserScopedKey('graf1_period_', uid),
        isFalse,
      );
      expect(SessionCleanupPolicy.isUserScopedKey('period_$uid', uid), isFalse);
    });

    test('κενό uid → false', () {
      expect(SessionCleanupPolicy.isUserScopedKey('chart_order_', ''), isFalse);
    });
  });

  group('SessionCleanupPolicy.canRemovePending', () {
    test('logout αφαιρείται με cache ok και prefs fail', () {
      expect(
        SessionCleanupPolicy.canRemovePending(
          mode: SessionCleanupMode.logout,
          cacheOk: true,
          prefsOk: false,
        ),
        isTrue,
      );
    });

    test('logout δεν αφαιρείται με cache fail', () {
      expect(
        SessionCleanupPolicy.canRemovePending(
          mode: SessionCleanupMode.logout,
          cacheOk: false,
          prefsOk: true,
        ),
        isFalse,
      );
    });

    test('deletion αφαιρείται μόνο με cache και prefs ok', () {
      expect(
        SessionCleanupPolicy.canRemovePending(
          mode: SessionCleanupMode.deletion,
          cacheOk: true,
          prefsOk: true,
        ),
        isTrue,
      );
      expect(
        SessionCleanupPolicy.canRemovePending(
          mode: SessionCleanupMode.deletion,
          cacheOk: true,
          prefsOk: false,
        ),
        isFalse,
      );
      expect(
        SessionCleanupPolicy.canRemovePending(
          mode: SessionCleanupMode.deletion,
          cacheOk: false,
          prefsOk: true,
        ),
        isFalse,
      );
    });
  });

  group('SessionCleanupPolicy.strongerMode', () {
    test('deletion δεν υποβαθμίζεται σε logout', () {
      expect(
        SessionCleanupPolicy.strongerMode(
          SessionCleanupMode.deletion,
          SessionCleanupMode.logout,
        ),
        SessionCleanupMode.deletion,
      );
    });

    test('logout αναβαθμίζεται σε deletion', () {
      expect(
        SessionCleanupPolicy.strongerMode(
          SessionCleanupMode.logout,
          SessionCleanupMode.deletion,
        ),
        SessionCleanupMode.deletion,
      );
    });

    test('logout + logout → logout', () {
      expect(
        SessionCleanupPolicy.strongerMode(
          SessionCleanupMode.logout,
          SessionCleanupMode.logout,
        ),
        SessionCleanupMode.logout,
      );
    });
  });
}
