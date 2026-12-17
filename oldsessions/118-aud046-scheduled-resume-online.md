# 118 — AUD-046: έλεγχος προγραμματισμένων σε resume/online & ασφαλείς διάλογοι αποτυχημένων

**Ημερομηνία:** 2026-12-17 · **Έκδοση:** 2.4.16+56 (χωρίς bump) · **Εύρημα:** AUD-046 ✅ FIXED

## Πλαίσιο

Ο έλεγχος προγραμματισμένων κινήσεων έτρεχε μόνο στην εκκίνηση (`AppStart`) και με timer 1 ώρας στο `HomePage` — όχι σε επιστροφή από background ή σε επανασύνδεση. Ο διάλογος αποτυχημένων εμφανιζόταν μόνο στην εκκίνηση. Στόχος: έλεγχος σε resume/online και ασφαλής ροή διαλόγων αποτυχημένων, με τις αποφάσεις 1Α/2Α/3Α.

## Αποφάσεις

- **1Α:** Η ροή διαλόγων ξεκινά μόνο σε ασφαλή στιγμή: `resumed`, ξεκλείδωτο (`SessionLockService.locked`), όχι obscured, η διαδρομή της Αρχικής current, tab «Αρχική», καμία ενεργή ροή.
- **2Α:** Διάλογος αποτυχίας μετά από **κάθε** online έλεγχο (timer / resume / online).
- **3Α:** «Κλείσιμο» αποτυχίας αναφοράς → όχι ξανά στο ίδιο session· μόνο νέα αποτυχία ή επόμενη εκκίνηση.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/scheduled_check_policy.dart` (νέο) | Καθαρή πολιτική: `canShowDialogs` (resumed/ξεκλείδωτο/όχι obscured/route current/tab «Αρχική»), `canContinueDialogs` (χωρίς `routeIsCurrent` — το `showDialog` Future ολοκληρώνεται στην αρχή του pop animation), `shouldStartFlow(pending, running, safe)`, `isOnlineRisingEdge(wasOnline, isOnline)`, `shouldShowFailure(uuid, isReferenceFailure, dismissed)`. Χωρίς Flutter binding/Firebase/I/O. |
| `lib/presentation/screens/home/home_page.dart` | `_HomePageState` με `WidgetsBindingObserver`: σε `resumed` → `_requestFailedDialogs()` + `_checkScheduledTransactions()`. Listener στο global `ConnectivityService` (`didChangeDependencies`): rising edge offline→online → έλεγχος (χωρίς αντικατάσταση του `onConfirmedOnline` που κρατά ο reconciler). Listeners σε `SessionLockService.locked`/`obscured` → `_requestFailedDialogs()` όταν απελευθερωθούν. Μετά από κάθε online έλεγχο → `_requestFailedDialogs()`. |
| `lib/presentation/screens/home/home_page.dart` | Ροή διαλόγων: `_pendingFailedDialogs` + `_failedDialogRunning` + `_failedDialogsReentryScheduled` (καμία διπλή είσοδος). `_requestFailedDialogs()` τρέχει αμέσως (εκτός build), `_deferFailedDialogs()` περιμένει post-frame (από `_onPageChanged`/`build` — ασφαλές από build/layout/scroll notifications). `_runFailedScheduledDialogs()` ελέγχει `shouldStartFlow(pending, running, safe)`· `_showFailedScheduledDialog` επιστρέφει `Future<bool>` (`true` = ολοκληρώθηκε/κλείστηκε, `false` = μη ασφαλής στιγμή → η εκκρεμότητα μένει). |
| `lib/presentation/screens/home/home_page.dart` | `_showFailedScheduledDialog`: αφαίρεση `uuid`/`reason`/`isReferenceFailure` στην αρχή· `shouldShowFailure` φιλτράρει κλεισμένες αποτυχίες αναφοράς· «Κλείσιμο» προσθέτει στο `_dismissedReferenceFailures` (ανά session). |
| `test/unit/core/utils/scheduled_check_policy_test.dart` (νέο) | 23 tests: `canShowDialogs` (όλοι οι όροι + κάθε όρος false), `canContinueDialogs`, `shouldStartFlow` (pending/running/safe), `isOnlineRisingEdge` (4 περιπτώσεις), `shouldShowFailure` (reference/non-reference/dismissed/άλλο uuid). |

Δεν άλλαξαν `firestore.rules`, schema, indexes, providers, `ScheduledTransactionsService` ή `ConnectivityService`.

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1053/1053** (+23 νέα).
- `git diff --check` ✅ καθαρό.
- Καμία αλλαγή έκδοσης (`2.4.16+56`).

## Backups

`backups/home_page_20261217_aud046.bak`, `backups/DESIGN.md_20261217_aud046.bak`, `backups/error_list.md_20261217_aud046.bak`, `backups/oldsessions.md_20261217_aud046.bak`.

## Εκκρεμότητες

- Residual: `DESIGN.md` §11 L50 (offline διάλογοι, mid-swipe tab, χωρίς widget tests HomePage).
- Ανεξάρτητα ανοιχτά: AUD-045 (reschedule offline), AUD-048 (startup ~2s offline).

## Device test

Device test: POCO X3 ✅ (build 2.4.16+56)
