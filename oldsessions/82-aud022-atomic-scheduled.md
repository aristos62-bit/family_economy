# Session 82 (2026-12-04) — AUD-022: ατομική εκτέλεση προγραμματισμένων

> **Κεφάλαιο 82/82** · **Ημερομηνία:** 2026-12-04 · **Έκδοση:** `2.3.23+30` (χωρίς bump) · **Εύρημα:** AUD-022/SEC-022

## Στόχος

Μία προγραμματισμένη κίνηση (και το ζεύγος μεταφοράς της) να εκτελείται
**ατομικά**: δύο συσκευές ή δύο ταυτόχρονοι έλεγχοι δεν μπορούν να τη
χρεώσουν/πιστώσουν δύο φορές· μια ακύρωση δεν μπορεί να διαγράψει κίνηση
που μόλις εκτελέστηκε.

## Αποφάσεις

1. **1Α — Offline:** δεν εκτελείται καμία προγραμματισμένη κίνηση offline·
   η εκτέλεση αναβάλλεται στον επόμενο online έλεγχο — καμία offline ουρά.
2. **2Α — Cancel race:** η ακύρωση μπαίνει στο ίδιο fix· transaction με
   guard `is_executed` και typed αποτέλεσμα.
3. **3Α — Server time:** οι κανόνες επικυρώνουν την ημερομηνία εκτέλεσης με
   `request.time` (ώρα server), όχι με ρολόι συσκευής.

## Αλλαγές

- Νέο `lib/core/utils/scheduled_execution_policy.dart` (καθαρό Dart, 0 I/O):
  - `ScheduledSkipReason` (notScheduled, alreadyExecuted, deleted,
    executionFailed, notDue, missingData).
  - `ScheduledCancelDecision` (cancelled, alreadyExecuted, alreadyCancelled,
    notFound, inconsistentPair).
  - `ScheduledTransferLeg` + `isDue` (τοπική ημερομηνία, DST-safe),
    `executionBlockReason`, `isTransferPairIntact`, `cancelDecision`.
- `lib/services/scheduled_transactions_service.dart`:
  - `executeScheduledTransaction` → `Future<ScheduledExecutionResult>` με
    προαιρετικό `knownData`· typed status executed/skipped/insufficient/
    retryable/denied/missingData και ό,τι χρειάζεται το summary/notification.
  - Μία `runTransaction` ανά κίνηση: **όλα τα reads πριν από τα writes**
    (main, peer, λογαριασμοί, transfer category), guard `is_executed`/
    `deleted`/`execution_failed`/due μέσα στο transaction.
  - Μεταφορές: έλεγχος ακεραιότητας ζεύγους και ενημέρωση **και των δύο**
    σκελών στο ίδιο transaction· `transfer_peer_uuid` όπου υπάρχει, αλλιώς
    pre-query legacy group έξω από το transaction (το ζεύγος ελέγχεται ξανά
    μέσα σε αυτό).
  - `checkAndExecutePendingTransactions` → `Future<List<ScheduledExecutionResult>>`·
    ίδιο query/order/index (D6), per-item try/catch, ένα σφάλμα δεν σταματά
    τα επόμενα· ειδοποιήσεις μόνο μετά το commit.
  - `cancelScheduledTransaction` → `Future<ScheduledCancelOutcome>` σε
    transaction (main + peer), soft delete `deleted=true` + `updated_at`·
    δεν ακυρώνει εκτελεσμένη/ήδη ακυρωμένη κίνηση.
  - Αφαιρέθηκαν τα παλιά `_isTransferPairIntact`, `_findInsufficientDebit`,
    `_markExecutionFailed` (αντικαταστάθηκαν από policy/typed results).
- UI:
  - `app_start.dart`: offline early return στο `_checkScheduledTransactions`.
  - `home_page.dart`: offline gate + `_scheduledCheckRunning` guard (timer/
    startup δεν τρέχουν παράλληλα)· typed αποτελέσματα στην ακύρωση του
    failed dialog (offline → παραμένει στο dialog με ενημέρωση).
  - `scheduled_transactions_page.dart`: offline gate στην ακύρωση + ελληνικά
    μηνύματα ανά `ScheduledCancelOutcome`.
- `firestore.rules` (`transactions` update):
  - `isExecution()` = `is_executed` false→true.
  - `is_scheduled` μόνο true→false· `is_executed` μόνο false→true·
    `scheduled_for_date` χωρίς οπισθοχώρηση.
  - Εκτέλεση μόνο αν το doc δεν είναι `deleted`/`execution_failed`, έχει
    timestamp και `scheduled_for_date.toMillis() <= request.time.toMillis()`,
    χωρίς αλλαγή ημερομηνίας.
- Tests:
  - `test/unit/core/utils/scheduled_execution_policy_test.dart` — **36 νέα**
    (today/yesterday/tomorrow, DST/timezone, skip reasons, ζεύγη, cancel).
  - `tools/rules_test/firestore.rules.test.js` — **5 νέα checks**: future
    date deny, is_scheduled false→true deny, is_executed true→false deny,
    backdate deny, notes edit allow.
- Docs: `DESIGN.md` §3.1/§3.2 (129 αρχεία, νέο util), §5.11, §7.1, §11 L40·
  `error_list.md` AUD-022 ✅ FIXED· `oldsessions.md`.
- Deploy: `firestore.rules` → `family-economy-d1b4d` (compiled successfully).

## Τι δεν άλλαξε

- Firestore schema/collections/fields, D6 index, εξαρτήσεις.
- Καμία Cloud Function/Blaze· όλη η ατομικότητα είναι client transaction +
  server rules.
- Υπόλοιπα/`TransactionsActionsService`/providers εκτός των παραπάνω ροών.

## Edge cases

- **Δύο συσκευές:** η δεύτερη transaction βλέπει `is_executed: true` και
  επιστρέφει skipped — καμία δεύτερη εγγραφή υπολοίπου.
- **Cancel race:** αν η εκτέλεση commitάρει πρώτη, η ακύρωση επιστρέφει
  `alreadyExecuted`· αν η ακύρωση commitάρει πρώτη, η εκτέλεση βλέπει
  `deleted` και κάνει skip.
- **Μερική μεταφορά/ασυνεπές ζεύγος:** καμία εγγραφή· missingData ή
  inconsistentPair.
- **Ανεπαρκές υπόλοιπο:** `execution_failed` στο ίδιο transaction — δεν
  χρεώνεται το ένα σκέλος μόνο.
- **Transaction retries (SDK):** σε αποτυχία μετά τα retries → retryable·
  δεν μένει μερική εγγραφή.
- **Offline (L40):** αναβολή χωρίς ουρά· η ακύρωση ενημερώνει τον χρήστη ότι
  απαιτείται σύνδεση.

## Quality gates

- `flutter analyze`: **No issues found**.
- `flutter test`: **575/575** (539 + 36 νέα).
- `npm run test:rules`: **119/119** (114 + 5 νέα).

## Device test

Device test: POCO X3 ✅ (build 2.3.23+30).

## Backups

`backups/2026-12-04-aud022-v4/` — 9 αρχεία πριν από τα edits.
