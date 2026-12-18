# 122 — AUD-045: Online-only επαναπρογραμματισμός αποτυχημένης προγραμματισμένης κίνησης

**Ημερομηνία:** 2026-12-18 · **Έκδοση:** 2.4.18+58 · **Εύρημα:** AUD-045 ✅ FIXED

## Πλαίσιο

Η `rescheduleFailedTransaction` (`scheduled_transactions_service.dart`) έκανε `get`
και `batch.commit()` χωρίς timeout/μήνυμα· offline το Future περίμενε τον server και ο
διάλογος αποτυχημένων του `home_page` έμενε ανοιχτός χωρίς επόμενο βήμα. Η ενέργεια
γινόταν χωρίς server truth για την κατάσταση της κίνησης/ζεύγους. Το μήνυμα offline
πρότεινε «Επαναπρογραμματισμός».

## Αποφάσεις

- **Επιλογή Β:** online-only `runTransaction` στο `rescheduleFailedTransaction`, στο
  ίδιο πρότυπο με το `cancelScheduledTransaction` (AUD-022), αντί batch +
  `awaitWriteOutcome`. Pre-read μόνο για hint legacy ζεύγους χωρίς peer pointers.
- **Policy:** νέο `ScheduledRescheduleDecision` + `ScheduledExecutionPolicy.rescheduleDecision`
  με σειρά `notFound → referenceFailure → alreadyExecuted → alreadyCancelled → notFailed
  → inconsistentPair → notFuture → rescheduled`· το `ScheduledTransferLeg` αποκτά
  `executionFailed` (default `false`). Αποτυχία αναφοράς (E120) παραμένει
  `ScheduledReferenceFailureException`· τα υπόλοιπα επιστρέφουν typed
  `ScheduledRescheduleOutcome` (καμία μερική εγγραφή).
- **Ροή UI:** offline guard πριν το `showDatePicker` με
  `ConnectivityService.isConfirmedOffline` + `MessagePolicy.scheduledRescheduleNeedsConnection`·
  η κλήση περνά από `awaitOnlineOutcome(... timeout: TransactionWritePolicy.onlineTimeout)`·
  timeout/αμφίσημη αποτυχία → `MessagePolicy.writeUnconfirmed` χωρίς ψευδή επιτυχία.
- **Rules hardening:** `execution_failed` true→false μόνο μέσω `isRescheduleFailureClear()`
  (όχι executed/deleted, `is_scheduled: true`, `scheduled_for_date` αυξημένη και
  μελλοντική, `execution_failed_reason`/`execution_failed_at` null)· επικύρωση τύπων/ορίων
  reason/at όταν αγγίζονται.
- **Έκδοση:** MINOR + BUILD (`2.4.18+58`).

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/scheduled_execution_policy.dart` | `executionFailed` στο `ScheduledTransferLeg`· νέο enum `ScheduledRescheduleDecision` + `rescheduleDecision`. |
| `lib/services/scheduled_transactions_service.dart` | Injectable `FirebaseFirestore?` constructor· `ScheduledRescheduleOutcome`· `rescheduleFailedTransaction` σε `runTransaction` με απόφαση policy, έλεγχο ζεύγους, καθαρισμό `execution_failed`/`execution_failed_reason`/`execution_failed_at` και ενημέρωση και των 2 legs μόνο για ακέραιο/ομοιόμορφα αποτυχημένο ζεύγος· legacy peer hint. |
| `lib/core/utils/message_policy.dart` | Νέες σταθερές reschedule (σύνδεση, επιτυχία με ημερομηνία, already executed/cancelled, notFailed, notFuture, inconsistentPair). |
| `lib/presentation/screens/home/home_page.dart` | Offline guard πριν το date picker· `awaitOnlineOutcome` με timeout· typed switch σε μηνύματα `MessagePolicy`· `FirebaseException` χαρτογράφηση (`offline`/`denied`/`other`). |
| `lib/presentation/screens/scheduled/scheduled_transactions_page.dart` | Αντικατάσταση hardcoded offline μηνύματος ακύρωσης με `MessagePolicy.scheduledCancelNeedsConnection`. |
| `firestore.rules` | `isRescheduleFailureClear()` + έλεγχοι `execution_failed` true→false, reason/at στο update των `transactions`. |
| `test/unit/core/services/scheduled_transactions_service_reschedule_test.dart` (νέο) | Service tests με `FakeFirebaseFirestore`: απλή κίνηση (επιτυχία, notFound, reference failure, alreadyExecuted/Cancelled, notFailed, notFuture) και μεταφορές (pointers, legacy query, missing peer, executed peer, peer χωρίς failure). |
| `test/unit/core/utils/scheduled_execution_policy_test.dart` | Tests `rescheduleDecision` (όλα τα outcomes + ζεύγη). |
| `test/unit/core/utils/message_policy_test.dart` | Tests νέων μηνυμάτων AUD-045. |
| `tools/rules_test/firestore.rules.test.js` | +6 emulator cases AUD-045 (allow reschedule, deny χωρίς αλλαγή/παρελθόν/χωρίς καθαρισμό reason/at/executed, allow failure update). |

## Tests

- `flutter analyze` ✅ **No issues found** (0 errors / 0 warnings / 0 info).
- `flutter test` ✅ **1115/1115** (από **1091/1091**, +24 tests).
- `npm run test:rules` ✅ **147 checks passed** (από 141, +6 AUD-045 cases).
- Ενημερώθηκαν docs: `DESIGN.md` (§1/§3.2/§5.11/§7.1/§11), `error_list.md`,
  `oldsessions.md`.
- Device test: POCO X3 ✅ (build 2.4.18+58).

## Backups

- `backups/2026-12-18-aud045-device-docs/` — πριν την προσθήκη device test/docs
  (`oldsessions/122-aud045-reschedule-online.md`, `oldsessions.md`).
- `backups/2026-12-18-aud045/` — πριν τις αλλαγές κώδικα/tests/rules/docs/pubspec
  (`firestore.rules`, `scheduled_execution_policy.dart`, `message_policy.dart`,
  `home_page.dart`, `scheduled_transactions_page.dart`,
  `scheduled_transactions_service.dart`, `scheduled_execution_policy_test.dart`,
  `message_policy_test.dart`, `firestore.rules.test.js`, `DESIGN.md`, `error_list.md`,
  `oldsessions.md`, `pubspec.yaml`, `README.md`).

## Εκκρεμότητες

- Κανένα ανοιχτό σημείο από το AUD-045.
- Ανεξάρτητα ανοιχτά: AUD-048 (P4) και τα υπόλοιπα του `error_list.md`.
