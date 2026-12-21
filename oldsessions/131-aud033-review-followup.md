# 131 — AUD-033 review follow-up: σειρά throttle & διόρθωση L56

**Ημερομηνία:** 2026-12-20 · **Έκδοση:** 2.4.26+66 (χωρίς bump) · **Εύρημα:** AUD-033 follow-up

## Πλαίσιο

Ο έλεγχος της υλοποίησης AUD-033 (`9ec7f33` + `01dd889`) δεν βρήκε blocker, αλλά εντόπισε: (α) μέτριο θέμα στη σειρά των guards του `runAutoPurgeIfDue` — το throttle 7 ημερών διαβαζόταν τελευταίο, οπότε το `onConfirmedOnline` έκανε lock + token clock + pending session cleanup + server read του root doc σε κάθε επιβεβαιωμένη επανασύνδεση ακόμη κι όταν δεν ήταν ώρα· (β) λάθος διατύπωση στο `DESIGN.md` L56 ότι το offline transfer edit fast-path `set(merge:true)` «μπορεί να επαναφέρει leg» αν λείπει purged doc.

## Αποφάσεις

- **Throttle πρώτα:** ανάγνωση SharedPreferences + `CleanupPolicy.isAutoPurgeDue` πριν από lock/δίκτυο (γρήγορη έξοδος). Το `setInt` παραμένει μετά τα guards, όπως πριν. Μετά το `await` των prefs γίνεται επανέλεγχος `_cleanupInProgress` πριν την ανάθεση (ατομικός έλεγχος+ανάθεση) ώστε δύο ταυτόχρονες κλήσεις να μη περάσουν μαζί το lock.
- **Απόδειξη L56 με rules emulator:** νέο test «transfer edit set(merge) partial payload σε missing doc -> deny» με `amount`/`date`/`updated_at`/`notes` χωρίς `deleted`/`transaction_type`/`account_id`: ως create δεν πληροί ούτε `isTombstoneCreate()` ούτε `isFullCreate() && categoryRefOk()` → deny. Επομένως το batch απορρίπτεται ολόκληρο (μαζί με τα increments υπολοίπων)· το offline non-transfer edit (`batch.update` σε λείπον doc) απορρίπτεται από reconciler, όπως ίσχυε.
- **Uid ανά chunk:** δεν άλλαξε — μόνο partial run σε logout/αλλαγή χρήστη, χωρίς κίνδυνο δεδομένων (τα rules απορρίπτουν).
- **Χωρίς αλλαγή `firestore.rules`** (μόνο test) και χωρίς version bump· η αλλαγή είναι σειρά guards/απόδοση, όχι νέα συμπεριφορά, αλλά τρέχει νέο device test στο τελικό commit (ενότητα «Device test»).

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/services/database_cleanup_service.dart` | Early throttle read (`prefsLoader` + `isAutoPurgeDue`) πριν από lock/δίκτυο· επανέλεγχος lock μετά το await· αφαίρεση διπλού prefs read· σχόλια βημάτων. |
| `test/unit/core/services/database_cleanup_service_aud033_test.dart` | +1 test: throttled → `null` χωρίς κλήση token clock/pending session (11 tests συνολικά). |
| `tools/rules_test/firestore.rules.test.js` | +1 check: partial `set(merge)` σε missing transaction → deny (151 checks). |
| `DESIGN.md` | §5.14 σειρά guards (throttle πρώτα + επανέλεγχος lock)· L56 διορθωμένη διατύπωση. |
| `error_list.md` | 2 νέες γραμμές review 20/12/2026 + follow-up σημείωση στο AUD-033 block. |
| `oldsessions.md` | Κεφ. 131, quality gates (1307/1307, 151/151), consistency. |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1307/1307** (από **1306/1306**, +1 test).
- `npm run test:rules` ✅ **151/151 checks** (από **150/150**, +1 check).
- Χωρίς νέο version bump· νέο device test στο τελικό commit (παρακάτω).

## Device test

Device test: POCO X3 ✅ (build 2.4.26+66)

## Backups

- `backups/2026-12-20-aud033-review-fixes/` — 6 αρχεία πριν τις αλλαγές (κώδικας/test/rules-test/docs).

## Εκκρεμότητες

- Καμία νέα· ισχύουν τα όρια/εκκρεμότητες του κεφ. 130 και το `error_list.md` (10 ανοιχτά).
