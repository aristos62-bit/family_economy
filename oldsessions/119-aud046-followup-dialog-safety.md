# 119 — AUD-046 follow-up: ασφαλής ροή διαλόγων & throttle στο resume

**Ημερομηνία:** 2026-12-17 · **Έκδοση:** 2.4.16+56 (χωρίς bump) · **Ευρήματα:** AUD-046-R1–R4 ✅ FIXED

## Πλαίσιο

Το code review του AUD-046 (`oldsessions/118-aud046-scheduled-resume-online.md`) εντόπισε 4 θέματα στη ροή διαλόγων αποτυχημένων:

- **R1:** νέο request όσο τρέχει η ροή χανόταν, γιατί το `_pendingFailedDialogs = false` γραφόταν μόνο στο τέλος.
- **R2:** πριν το πρώτο `showDialog` (μετά από query + `getAccountName`) οι έλεγχοι χρησιμοποιούσαν `_canContinueDialogs()` χωρίς `routeIsCurrent`.
- **R3:** οι listeners `locked`/`obscured` ζητούσαν ροή ακόμη και χωρίς εκκρεμότητα (περιττά Firestore queries).
- **R4:** κάθε `resumed` (βιομετρικό, system dialogs, focus Windows) ξεκινούσε νέο `_checkScheduledTransactions()` χωρίς throttle.

Τα σημεία 5 του review (debug logs trigger reason/deferral/uuid, έμμεση εξάρτηση `route` στο rebuild, pending μετά από exception) δεν άλλαξαν.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/scheduled_check_policy.dart` | Νέο `resumeCheckMinInterval = 30″` + `shouldRunResumeCheck(lastCheckAt, now)`. |
| `lib/presentation/screens/home/home_page.dart` | R1: `_runFailedScheduledDialogs`: `_pendingFailedDialogs = false` αμέσως μετά το `_failedDialogRunning = true`· flag `completedFlow`· `!completed`/exception → `true`· μετά το `finally`, αν `completedFlow && _pendingFailedDialogs && mounted` → απευθείας `unawaited(_runFailedScheduledDialogs())` (είμαστε εκτός build, χωρίς post-frame). |
| `lib/presentation/screens/home/home_page.dart` | R2: `_showFailedScheduledDialog`: πριν και μετά το `getAccountName` → `_isSafeDialogMoment()` (πλήρες, με `routeIsCurrent`)· `_canContinueDialogs()` μένει στο `while` και πριν το `showDatePicker` (μετά από δικό μας διάλογο). |
| `lib/presentation/screens/home/home_page.dart` | R3: `_onLockStateChanged`/`_onObscuredChanged` καλούν `_requestFailedDialogs()` μόνο όταν `_pendingFailedDialogs == true`· `resumed` και τέλη online ελέγχων ως έχουν. |
| `lib/presentation/screens/home/home_page.dart` | R4: `_lastResumeCheckAt` + `ScheduledCheckPolicy.shouldRunResumeCheck` στο `resumed` (30″)· το `_requestFailedDialogs()` στο resume μένει πάντα. |
| `test/unit/core/utils/scheduled_check_policy_test.dart` | +4 tests `shouldRunResumeCheck` (χωρίς προηγούμενο, <30″, =30″, >30″). |

Δεν άλλαξαν `firestore.rules`, schema, indexes, providers, `ScheduledTransactionsService`, `ConnectivityService` ή η έκδοση.

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1057/1057** (+4 νέα).
- `git diff --check` ✅ καθαρό.
- Καμία αλλαγή έκδοσης (`2.4.16+56`).

## Backups

`backups/home_page_20261217_aud046_followup.bak`, `backups/scheduled_check_policy_20261217_aud046_followup.bak`, `backups/scheduled_check_policy_test_20261217_aud046_followup.bak`, `backups/DESIGN.md_20261217_aud046_followup.bak`, `backups/error_list.md_20261217_aud046_followup.bak`, `backups/oldsessions.md_20261217_aud046_followup.bak`, `backups/119-aud046-followup-dialog-safety_20261217_device.bak`, `backups/oldsessions.md_20261217_device.bak`.

## Εκκρεμότητες

- Κανένα ανοιχτό σημείο από το follow-up.
- Ανεξάρτητα ανοιχτά: AUD-045 (P3), AUD-048 (P4) και τα υπόλοιπα του `error_list.md`.

## Device test

Device test: POCO X3 ✅ (build 2.4.16+56)
