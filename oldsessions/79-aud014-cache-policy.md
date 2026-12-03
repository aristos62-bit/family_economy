# Session 79 (2026-12-03) — AUD-014: πολιτική cache Firestore ανά πλατφόρμα

> **Κεφάλαιο 79/79** · **Ημερομηνία:** 2026-12-03 · **Έκδοση:** `2.3.23+30` · **Εύρημα:** AUD-014/SEC-014

## Στόχος

Μείωση της έκθεσης των οικονομικών δεδομένων στο τοπικό cache του
Firestore, χωρίς να χαθεί το offline-first σε Android/Windows.

## Αποφάσεις

1. **1Α:** Web memory-only cache· Android/Windows persistent.
2. **2Α:** όριο cache **100 MB** (`104857600` bytes), όχι unlimited.
3. **3Α:** μόνο AUD-014· το logout/cache wipe μένει **AUD-016**.

## Αλλαγές

- Νέο `lib/core/utils/firestore_cache_policy.dart` (pure, χωρίς Flutter/Firebase):
  - `persistenceEnabled(isWeb)` → `false` στο Web, `true` αλλού.
  - `cacheSizeBytes = 104857600` και `minCacheSizeBytes = 1048576`.
  - `shouldClearLegacyWebCache(isWeb, flagSet)` και key
    `firestore_legacy_web_cache_cleared_v1`.
- `lib/main.dart`:
  - `Settings` από την policy· persistence ανά πλατφόρμα, cache 100 MB.
  - Web: one-time `clearPersistence()` μετά τα settings και πριν την πρώτη
    ανάγνωση, με timeout 5 s· flag μόνο σε επιτυχία, retry στην επόμενη
    εκκίνηση. Best-effort, δεν μπλοκάρει το startup (L18).
  - `DebugConfig` logs χωρίς ποσά/IDs/περιεχόμενο εγγράφων.
- Νέο `test/unit/core/utils/firestore_cache_policy_test.dart` — 8 tests.
- Docs: `DESIGN.md` §1.1/§2.4/§4.1/§5.8/§7.3/§8.3/§11 (L19, L39),
  `README.md:5/48`, `error_list.md` AUD-014 → ✅ FIXED.
- `pubspec.yaml`: **2.3.23+30**.

## Τι δεν άλλαξε

- `AuthService.signOut`, `DeletionGuardService`, `SessionLockService`,
  `AppLockPolicy`.
- Firestore rules, schema, indexes, providers, UI, navigation.
- Καμία νέα εξάρτηση.

## Edge cases

- Web multi-tab: cleanup μπορεί να αποτύχει με `failed-precondition` →
  retry next launch.
- Web reload: χάνεται το memory cache· δεν υπάρχει service worker, άρα
  το offline-after-reload δεν λειτουργούσε ήδη.
- Επανάληψη bootstrap: settings best-effort· cleanup μόνο αν λείπει το flag.
- Cache 100 MB: eviction σε πολύ μεγάλο ιστορικό → περισσότερα reads,
  καμία απώλεια δεδομένων (server source of truth).
- `clearPersistence()` δεν είναι secure erase — τεκμηριώνεται.

## Quality gates

- `flutter analyze`: **No issues found**.
- `flutter test`: **476/476** (468 + 8 νέα).
- `flutter build apk --debug`: ✅ (build 2.3.23+30).
- `flutter build web`: ✅.
- `firestore.rules`: χωρίς αλλαγή.

## Device test

Device test: POCO X3 ✅ (build 2.3.23+30)

## Ανοιχτά

- **AUD-016:** εκκαθάριση cache/prefs σε αποσύνδεση/διαγραφή — εκτός scope.
- **Windows at-rest:** unencrypted cache· προστασία μόνο με BitLocker
  (DESIGN §11 L39).
- **Web multi-tab:** cleanup retry· memory-only cache ανά tab.

## Αρχεία

- `lib/core/utils/firestore_cache_policy.dart` (νέο)
- `lib/main.dart`
- `test/unit/core/utils/firestore_cache_policy_test.dart` (νέο)
- `DESIGN.md`, `README.md`, `error_list.md`, `oldsessions.md`, `pubspec.yaml`
