# 136 — AUD-013: αντίδραση σε αλλαγή auth state μετά την εκκίνηση

**Ημερομηνία:** 2026-12-22 · **Έκδοση:** 2.4.28+68 · **Ευρήματα:** AUD-013 ✅ FIXED (SEC-013)

## Πλαίσιο

- Το external security audit (AUD-013 / SEC-013, Info) εντόπισε ότι μετά την εκκίνηση η εφαρμογή δεν αντιδρούσε σε αλλαγή auth state (λήξη/ανάκληση συνεδρίας, αλλαγή λογαριασμού, έξοδος από άλλη καρτέλα).
- Υλοποίηση σε δύο φάσεις σε `main` (`0e5f7e1`, `781dc5b`) + δύο διορθώσεις ελέγχου κώδικα και docs (`6e61c60`).
- Η Φάση 3 (resume `getIdToken(true)` throttle 5′/timeout 10s· `user-not-found` → `finishDeletion`, λοιποί κωδικοί ανάκλησης (και `invalid-user-token`) → `finishLogout`· έλεγχος generation/trackedUid μετά το await· `signOutIfCurrent`) **deferred** — εκτός αυτού του κεφαλαίου.

## Αποφάσεις / Αλλαγές

### Φάση 1 (`0e5f7e1`) — εκκαθάριση & μήνυμα

- `SessionCleanupService.finishLogout(uid)` / `finishDeletion(uid)`: ολοκληρώνουν άμεσα την εκκρεμή εκκαθάριση (per-uid prefs μόνο σε deletion, notifications, callbacks reset, cache στο επόμενο startup) με best-effort.
- `MessagePolicy.sessionExpired`: σταθερό μήνυμα «Η συνεδρία έληξε…» (→ `LoginRegisterPage(initialMessage: …)`).

### Φάση 2 (`781dc5b`) — watcher, expected sign-out, `initialMessage`

- Νέο καθαρό `AuthSessionPolicy` (`core/utils/auth_session_policy.dart`): `decide(trackedUid, nextUid, expectedSignOutUid)` → `none` / `signedIn` / `expectedSignOut` / `sessionExpired` / `accountSwitched`.
- Νέος `AuthSessionWatcher` (`core/services/auth_session_watcher.dart`): ακούει `idTokenChanges().map(uid)`· `start()` idempotent· `stop()` sync με generation guard· `markExpectedSignOut(uid)` / `clearExpectedSignOut(uid)`· callbacks `onSessionExpired`/`onAccountSwitched` (composition root).
- `signedIn`: μόνο ενημέρωση `_trackedUid` — καμία πλοήγηση (την κάνει η σελίδα σύνδεσης).
- `expectedSignOut`: κανένα teardown/πλοήγηση.
- `sessionExpired` / `accountSwitched`: teardown του A πάντα ολοκληρώνεται (μόνο `stop()` το ακυρώνει)· `finishLogout(A)` → post-frame πλοήγηση (`LoginRegisterPage(initialMessage: …)` με zero transition / `AppStart`) → `detachLock` μετά την πλοήγηση· `accountSwitched` υπερισχύει εκκρεμούς πλοήγησης στο login· post-frame retry μέχρι `true`.
- `LoginRegisterPage(initialMessage)` δείχνει `takeMessage() ?? initialMessage` και καλεί `announceError(initialMessage)`.
- `AuthService`: expected sign-out hooks σε `signOut`/`deleteCurrentUser` (mark πριν, clear σε αποτυχία) και `signIn`/`register` (Web/άλλη καρτέλα: mark προηγούμενου uid, clear σε ίδιο χρήστη/σφάλμα).
- Wiring `main.dart`: `onSessionExpired`/`onAccountSwitched` πριν το `runApp`, `AuthSessionWatcher.instance.start()` μετά, `resetStartupForTest` → `stop()`.

### Διορθώσεις ελέγχου κώδικα (μετά την έγκριση υπό όρους)

1. **`detachGuard` πριν το cleanup:** ο watcher κάνει `detachGuard()` (default `DeletionGuardService.instance.detach()`) πριν το `finishLogout`, με try/catch + log — ο guard δεν ακούει πια τον παλιό χρήστη.
2. **Web/άλλη καρτέλα:** `signIn`/`register` σημειώνουν `markExpectedSignOut(previousUid)` πριν το auth call και καθαρίζουν (ίδιος χρήστης / `FirebaseAuthException`), ώστε η τοπική σύνδεση πάνω από κοινή συνεδρία να μη θεωρηθεί λήξη/αλλαγή από τον watcher.

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/auth_session_policy.dart` | Νέο: `AuthSessionAction` + `AuthSessionPolicy.decide` |
| `lib/core/services/auth_session_watcher.dart` | Νέο: watcher, retry πλοήγησης, generation guard, `detachGuard` |
| `lib/core/services/session_cleanup_service.dart` | `finishLogout`/`finishDeletion` (Φάση 1) |
| `lib/core/services/auth_service.dart` | Expected sign-out hooks σε signOut/deleteCurrentUser/signIn/register |
| `lib/core/utils/message_policy.dart` | `sessionExpired` (Φάση 1) |
| `lib/presentation/auth/login_page.dart` | `initialMessage`, `takeMessage() ?? initialMessage`, `announceError` |
| `lib/main.dart` | Wiring callbacks, zero transition, `start()`/`stop()` |
| `test/unit/core/utils/auth_session_policy_test.dart` | Νέο: 9 tests |
| `test/unit/core/services/auth_session_watcher_test.dart` | Νέο: 15 tests (11 Φάσης 2 + 4 `detachGuard`) |
| `test/unit/presentation/auth/login_page_test.dart` | Νέο: 2 tests |

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test` → **1350/1350** (`auth_session_watcher_test.dart` 15/15).
- `flutter build apk --debug` → ✅ `app-debug.apk` (2.4.28+68).
- Device test: POCO X3 ✅ (build 67, Φάση 1).
- Device test: POCO X3 + Chrome ✅ (build 68, Φάση 2).

## Backups

- `backups/2026-12-22-aud013-phase1/`, `backups/2026-12-22-aud013-phase2/` — πριν τις φάσεις.
- `backups/2026-12-22-aud013-phase2-fixes/` — `auth_service.dart`, `auth_session_watcher.dart`, `auth_session_watcher_test.dart` πριν τις διορθώσεις/tests.
- `backups/2026-12-22-aud013-docs/` — `DESIGN.md`, `error_list.md`, `oldsessions.md` πριν την τεκμηρίωση.
- `backups/2026-12-22-aud013-docs-fix/` — πριν τις διορθώσεις των docs (όριο DeletionGuard, Φάση 3, apk debug).

## Εκκρεμότητες

- TalkBack διπλής ανάγνωσης (`announceError` + liveRegion): εκκρεμεί έλεγχος στη συσκευή.
- Φάση 3 (deferred — βλ. `DESIGN.md` L57 / `error_list.md` AUD-013).
- Ξεχωριστό βήμα: μετακίνηση `_setupOfflineReconciler` (εκτός AUD-013).
