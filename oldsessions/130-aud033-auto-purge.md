# 130 — AUD-033: αυτόματη εκκαθάριση tombstones soft-deleted δεδομένων

**Ημερομηνία:** 2026-12-20 · **Έκδοση:** 2.4.26+66 · **Εύρημα:** AUD-033 ✅ FIXED

## Πλαίσιο

Τα soft-deleted δεδομένα (`deleted:true`) παρέμεναν στο Firestore για πάντα εκτός αν ο χρήστης έτρεχε χειροκίνητα τον «Καθαρισμό βάσης» (E34). Το AUD-033 ζητούσε αυτόματη εκκαθάριση tombstones. Η υλοποίηση έγινε σε Φάση 1 με συντηρητικούς κανόνες: μόνο `deleted == true` tombstones, ελάχιστη ηλικία, guards κατά λάθος εκτέλεσης και throttle.

## Αποφάσεις

- **Πολιτική (`CleanupPolicy`):** `autoRetentionDays = 180`, `autoAnnulledRetentionDays = 365` (restore window `annulled_by_account_deleted`), `autoIntervalDays = 7`, `operationTimeout = 20s`, `tokenClockTolerance = 10min`, per-uid κλειδί `auto_cleanup_last_run_{uid}`. Tombstone χωρίς `updated_at` **παραμένει**· cut-off αυστηρά παλαιότερο από τις ημέρες retention. `isAutoPurgeDue` (null/μελλοντική τιμή → due), `isTokenClockPlausible` (έλεγχος ρολογιού από `issuedAtTime`/`expirationTime` ID token), `isAccountAnnulled`, `shouldAutoPurgeTombstone`, `busyMessage`.
- **Συλλογές Φάσης 1:** `transactions`, `notifications`, `budgets`, `tags` (server-side selector `deleted == true`, client-side φίλτρο ηλικίας). Εκτός: `categories`/`subcategories` (χειροκίνητα) και `accounts` (κανένα cleanup — L55).
- **Guards `runAutoPurgeIfDue`:** online + μη κενό uid + plausible token clock + όχι εκκρεμής session cleanup (`SessionCleanupService.hasPendingCleanup`, συντηρητικό σε σφάλμα) + υπάρχον root doc χωρίς `AccountDeletionPolicy.isDeletionPending` + throttle 7 ημ. μέσω SharedPreferences. Κοινό static lock `_cleanupInProgress` με χειροκίνητο καθαρισμό· `performCleanup` επιστρέφει `cancelled` με `busyMessage` αν υπάρχει ήδη εκτέλεση.
- **Ασφάλεια:** timeout 20s σε reads/commits, uid-prefix guard (`users/$userId/`) σε κάθε ref πριν τη διαγραφή, logs μόνο πλήθη. Το throttle γράφεται πριν την εκτέλεση· μερική αποτυχία → `CleanupOutcome.partial` και επανάληψη στο επόμενο 7ήμερο.
- **Wiring:** `main.dart` `_runPostAuthMaintenance(uid, connectivity)` → `reconcile` journal και μετά `runAutoPurgeIfDue(isOnline: ...)`, χωρίς να πετά· καλείται από `onConfirmedOnline` και auth listener όταν είναι online.
- **Manual cleanup UI:** πληροφοριακή κάρτα 180/365 ημ., γραμμή `Tags` στα αποτελέσματα, καθαρότερος διάλογος `cancelled` με `busyMessage` και accessibility announce. Στο `CleanupReport` προστέθηκε `tagsDeleted` (στο `totalDeleted`).
- **Χωρίς αλλαγή `firestore.rules`/indexes** (0 νέα indexes).

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/database_cleanup_policy.dart` | `TokenClockTimes`, σταθερές/κανόνες auto purge, `busyMessage`. |
| `lib/core/services/database_cleanup_service.dart` | `runAutoPurgeIfDue`, `_autoTombstoneRefs`, guards, static lock, timeout/uid guard, `tagsDeleted`, injectable `prefsLoader`/`pendingSessionCleanup`/`tokenClockReader`. |
| `lib/core/utils/session_cleanup_policy.dart` | `auto_cleanup_last_run_{uid}` στο `isUserScopedKey`. |
| `lib/core/services/session_cleanup_service.dart` | `hasPendingCleanup()`. |
| `lib/main.dart` | `_runPostAuthMaintenance` μετά το `reconcile` (onConfirmedOnline + auth listener). |
| `lib/presentation/screens/options/database_cleanup_page.dart` | Info κάρτα, γραμμή Tags, διάλογος `cancelled`. |
| `test/unit/core/utils/database_cleanup_policy_test.dart` | +18 tests (group AUD-033). |
| `test/unit/core/utils/session_cleanup_policy_test.dart` | Έλεγχος νέου per-uid κλειδιού. |
| `test/unit/core/services/session_cleanup_service_test.dart` | +4 tests `hasPendingCleanup`. |
| `test/unit/core/services/database_cleanup_service_aud033_test.dart` | Νέο (10 tests): tombstones 180/365, guards, throttle, manual regression. |
| `DESIGN.md` | Έκδοση `2.4.26+66`, §3 ρόλοι, §5.8/§5.9/§5.14, §6, §8.2, L55/L56. |
| `error_list.md` | AUD-033 → ✅ FIXED + block + counts (`10 ανοιχτά`). |
| `oldsessions.md` | Τρέχουσα κατάσταση, κεφ. 130, consistency. |
| `pubspec.yaml` | `2.4.25+65` → `2.4.26+66`. |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1306/1306** (από **1274/1274**, +32 tests).

## Device test

Device test: Pixel 9 emulator ✅ (build 2.4.26+66)

## Backups

- `backups/2026-12-20-aud033-auto-purge/` — 13 αρχεία πριν τις αλλαγές (κώδικας/tests/docs/pubspec).

## Εκκρεμότητες

- Ανοιχτά παραμένουν: **E128** (P3), **E111** (χωρίς προτεραιότητα), **AUD-006-R4** (Low) + τα λοιπά ανοιχτά audit — σύνολο 10, βλ. `error_list.md`.
- Όρια Φάσης 1 (L55/L56): `accounts` χωρίς auto cleanup· `categories`/`subcategories` μόνο χειροκίνητα· μετά το restore window 365 ημ. τα annulled legs δεν επιστρέφονται· offline transfer edit fast-path `set(merge:true)` χωρίς `deleted` μπορεί να επαναφέρει leg αν λείπει purged doc, offline non-transfer edit σε purged doc απορρίπτεται από τον reconciler.
