# 91 — AUD-039: ατομικές διαγραφές/επεξεργασίες κινήσεων

**Ημερομηνία:** 2026-12-06 · **Έκδοση:** `2.3.30+37` · **Εύρημα:** AUD-039 (P1) → ✅ FIXED

## Απόφαση

Η διαγραφή και η επεξεργασία κίνησης δεν χρησιμοποιούν πλέον το stale
`amount`/`account_id`/`is_executed` της λίστας. Η online διαδρομή αποφασίζει
**μέσα σε `runTransaction`** με φρέσκια ανάγνωση του ίδιου του doc και του
peer. Η offline διαδρομή επιλέγεται **πριν** την εκτέλεση· δεν υπάρχει
offline batch ως fallback μετά από αμφίσημη online αποτυχία.

| # | Απόφαση |
|---|---|
| 1 | Online delete/edit = `runTransaction` + φρέσκα reads self/peer + typed outcomes |
| 2 | Offline = ξεχωριστές μέθοδοι (`deleteTransactionOffline`/`saveTransactionEditOffline`) με το σημερινό batch |
| 3 | `permission-denied` → denied· timeout/δίκτυο/άλλο → «δεν επιβεβαιώθηκε» + reload, χωρίς offline fallback |
| 4 | Ο έλεγχος υπολοίπου (AUD-023) παραμένει εξωτερικό pre-check |
| 5 | Τα rules θωρακίζονται μετά την κυκλοφορία της νέας έκδοσης |

## Αλλαγές

| Αρχείο | Τι άλλαξε |
|---|---|
| `core/utils/transaction_write_policy.dart` *(νέο)* | Καθαρή πολιτική: `TransactionPeerState`, `TransactionDeleteDecision`, `TransactionEditDecision`, `isPendingScheduled`, `onlineTimeout` 12″ |
| `core/utils/write_outcome.dart` | Νέο `awaitOnlineOutcome<T>`: επιστρέφει το typed αποτέλεσμα ή `null` σε timeout· τα υπόλοιπα σφάλματα propagates |
| `core/services/transactions_actions_service.dart` | Online `deleteTransaction`/`saveTransactionEdit` σε `runTransaction`· read legacy peer hint πριν το transaction· `_resolvePeerState` (pointer ή group)· `_isConsistentTransferPair`· `_softDeleteFields`/`_applyBalanceDeltas`· αφαίρεση νεκρού `skipBalanceUpdate` |
| `core/utils/account_delete_guard.dart` | `buildPlan` δέχεται `peerLegsById`· `null` = missing, απόν id = unverified· καμία εγγραφή σε deleted peer· έλεγχος χρήσης peer μία φορά |
| `core/services/transactions_actions_service.dart` | `previewAccountDelete` διαβάζει φρέσκα κάθε `transfer_peer_uuid`· αποτυχία ανάγνωσης ματαιώνει το preview |
| `presentation/screens/transactions/transactions_show_page.dart` | `_isBusy` guard· offline/online επιλογή πριν τη γραφή· typed outcomes· επαναφορά backup + reload· μηνύματα `MessagePolicy` |
| `core/utils/message_policy.dart` | `writeUnconfirmed`, `transactionAlreadyDeleted`, `scheduledDeleteNotAllowed`, `transferInconsistentPair` |
| `firestore.rules` | `deletedUpdateOk()` στο `allow update` των `transactions`: un-delete ή marker cleanup μόνο |
| `tools/rules_test/firestore.rules.test.js` | 11 νέα cases για deleted docs |
| `test/unit/core/utils/transaction_write_policy_test.dart` *(νέο)* | 18 cases αποφάσεων |
| `test/unit/core/utils/write_outcome_test.dart` | 6 cases `awaitOnlineOutcome` |
| `test/unit/core/utils/account_delete_guard_test.dart` | Ενημέρωση για `peerLegsById` + 9 cases φρέσκου peer |
| `test/unit/core/services/transactions_actions_service_aud039_test.dart` *(νέο)* | 17 cases με `FakeFirebaseFirestore`: delete/edit μη μεταφοράς & μεταφοράς, φρέσκα self/peer reads, typed outcomes, deltas υπολοίπων |
| `integration_test/stale_delete_emulator_test.dart` *(νέο)* | End-to-end stale delete σε Firestore emulator: δύο legs, δύο «συσκευές», `alreadyDeleted` χωρίς διπλή αντιστροφή/αλλαγή `updated_at` |
| `tools/emulator_test/` *(νέο)* | Test-only `firebase.json` + open rules + `run-stale-delete.ps1`· demo project `demo-family-economy`, δεν αγγίζει production config |
| `pubspec.yaml` (dev) | `fake_cloud_firestore 4.4.0` + `integration_test` (dev-only, εκτός release build) |

**Τι δεν άλλαξε:** schema, indexes, providers, UI layout, μηνύματα εκτός
`MessagePolicy`, `checkBalanceBeforeWrite`, scheduled execution, account
restore/cleanup.

## Κανόνας `deletedUpdateOk()`

- Ενεργό doc (`resource.deleted != true`): οι υπάρχοντες έλεγχοι, καμία αλλαγή.
- Διαγραμμένο doc → επιτρέπεται **μόνο**:
  - un-delete: `deleted:false` + αφαίρεση marker, `affectedKeys` ⊆
    `deleted`/`annulled_by_account_deleted`/`updated_at`·
  - marker cleanup: το doc μένει `deleted:true` και αφαιρείται μόνο το marker,
    `affectedKeys` ⊆ `annulled_by_account_deleted`/`updated_at`.
- Δεύτερο soft delete, αλλαγή ποσού/ημερομηνίας/σημειώσεων, un-delete που
  αφήνει marker → `permission-denied`.
- Το `updated_at` **δεν** απαιτείται (το restore χωρίς υπόλοιπο γράφει μόνο
  marker removal).

## Συμπεριφορά

- Μη μεταφορά: soft delete/επεξεργασία μόνο του doc, deltas από τα φρέσκα
  ποσά· μετακίνηση λογαριασμού στην επεξεργασία.
- Μεταφορά με ενεργό peer: delete/edit και των δύο σκελών με deltas και στα
  δύο υπόλοιπα.
- Peer διαγραμμένο: διαγραφή μόνο του δικού μας σκέλους (χωρίς δεύτερη
  αντιστροφή)· επεξεργασία → `inconsistentPair`, καμία εγγραφή.
- Peer λείπει με pointer: διαγραφή με tombstone (`set(merge)`), καμία
  αντιστροφή peer.
- Legacy group χωρίς επαληθεύσιμο peer: `inconsistentPair`, καμία εγγραφή
  (συνειδητή αλλαγή συμπεριφοράς).
- Δεύτερη διαγραφή/επεξεργασία από άλλη συσκευή: `alreadyDeleted`/`notFound`,
  καμία εγγραφή· η λίστα επαναφορτώνεται.
- Εκκρεμής scheduled: καμία διαγραφή/επεξεργασία από τη λίστα· η ακύρωση
  περνά από `cancelScheduledTransaction`.
- Online timeout: «Η αλλαγή δεν επιβεβαιώθηκε» + reload· το underlying
  transaction μπορεί να ολοκληρωθεί αργότερα.

## Tests

- `flutter analyze` **0/0/0**.
- `flutter test` **701/701** (684 + 17 service tests AUD-039).
- `npm run test:rules` **130 checks passed** (11 νέα AUD-039).
- Integration test (Firestore emulator, stale delete) ✅ — `tools/emulator_test/run-stale-delete.ps1`.
- `flutter build apk --release` ✅ (85,5 MB).
- Device test: POCO X3 ✅ (build 2.3.30+37).
- Device test (two-device, expense+transfer): Pixel 9 + Pixel 10 Pro ✅ (build 2.3.30+37).
- Rules deploy: ✅ (μετά την εγκατάσταση της 2.3.30+37).

## Ρίσκα / σημειώσεις

- Το timeout δεν ακυρώνει το underlying transaction· η UI δηλώνει μόνο «δεν
  επιβεβαιώθηκε» και επαναφορτώνει.
- `applyAccountDeletePlan` κάνει `set(merge)` στα pairs· αν peer διαγραφεί
  ανάμεσα στο preview και στο batch, το batch απορρίπτεται με
  `permission-denied` (στενό TOCTOU, ασφαλές ως προς τα δεδομένα).
- Legacy transfer χωρίς επαληθεύσιμο ζεύγος δεν διαγράφεται πλέον από τη
  λίστα· απαιτείται έλεγχος/διόρθωση δεδομένων.
- Τα fake-based service tests δεν αναπαράγουν retry/rollback του πραγματικού
  transaction· το end-to-end stale-delete καλύπτεται από τον emulator.
- Εκτός εύρους: AUD-047 (queued denial χωρίς άμεση ειδοποίηση), offline edit
  με stale ποσό, απώλεια web queue σε reload.

## Τεκμηρίωση

`DESIGN.md` §5.3 (delete/edit) και §7.1 (`deletedUpdateOk`).
`error_list.md` AUD-039 → FIXED. `oldsessions.md` + κεφάλαιο 91.
