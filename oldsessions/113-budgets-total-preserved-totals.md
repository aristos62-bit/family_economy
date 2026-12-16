# 113 — E135–E143: Προϋπολογισμοί — total, preserved μέλη, αθροίσματα, ημερομηνίες & χρώματα

**Ημερομηνία:** 2026-12-16 · **Έκδοση:** 2.4.15+55 · **Ευρήματα:** E135–E143 (ομάδα «Προϋπολογισμοί») ✅ FIXED

## Πλαίσιο

Υλοποίηση της εγκεκριμένης τελικής οδηγίας v7 για την ομάδα E135–E143 με σειρά: E137 → E139 (provider + UI) → E135 → E140 → E136 → E138 → E141 → E142 → E143. Καμία αλλαγή σε `firestore.rules`, schema, indexes, ονόματα πεδίων ή μορφή `YYYY-MM-DD`· `BudgetModel.toMap(forCreate:)`/`createUuids` αμετάβλητα.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `budgets_provider.dart` | **E137:** αφαίρεση `_orphanCleanupDone`, `_cleanupOrphanedSubcategoryBudgets` και κλήσης από `_onBudgetsChanged` (κανένα αυτόματο soft delete ορφανών· διατήρηση `deleteBudgetBatch`). **E139:** `saveBudgetBatch`/`deleteBudgetBatch`/`updateBudgetDates` επιστρέφουν `Future<WriteOutcomeResult>`, commit seams/timeout, optimistic updates με guarded rollback, denied/partial banners, late-error handling, chunked ordered commits μέσω `budget_batch_policy.dart`. |
| `core/utils/budget_batch_policy.dart` (νέο) | `maxOpsPerBatch = 499`, `chunks<T>` για ασφαλή τμηματοποίηση batch. |
| `core/utils/write_outcome.dart` | Νέος `WriteOutcomeResult` (confirmed/queued/denied/partial/failed) χωρίς νέο journal. |
| `core/messaging/app_messenger.dart` | `showWriteOutcome` για ειλικρινή μηνύματα έκβασης σε όλες τις φόρμες. |
| `stats4_budget_page.dart` | **E135:** σταματά η δημιουργία `budgetType: 'total'` (`totalSuggested` αφαιρέθηκε). **E139:** ειλικρινή μηνύματα queued/failed από το πραγματικό `WriteOutcomeResult` (όχι από προ-αποθήκευσης `isConfirmedOffline`). |
| `input_budget_page.dart` | **E139:** typed αποτέλεσμα· σε denied/failed (μη partial) η φόρμα μένει ανοιχτή. **E136:** το `_saveBudget` υπολογίζει νέο `groupIdentity` και προσθέτει τα preserved μέλη στο `toSave` (ίδιο uuid/ποσό, χωρίς `createUuids`/delete). **E138:** `_checkTotalLimit` και pie χρησιμοποιούν `BudgetEditPolicy.totalUsed*`· αφαίρεση `_getTotalUsed`/παραμέτρου `CategoriesProvider`. **E141:** «Εβδομάδα» μέσω `CalendarDatePolicy.startOfWeek`/`endOfWeek`. **E142:** theme-aware χρώματα (chart colors/legend, dialogs, error banner, σύνολο υποκατηγοριών, info, save/cancel, progress, shadows, borders). |
| `core/utils/budget_edit_policy.dart` | **E135:** `groupActionMembers` (εξαιρεί `total`, ανενεργά, διαγραμμένα, μη ταιριαστά όνομα/λογαριασμό/ημερομηνίες). **E136:** `BudgetEditPlan.preserved`, `BudgetEditGroupIdentity`, `carryPreservedToGroup(...)` με ημερολογιακό ταίριασμα. **E138:** `totalUsedCents`/`totalUsed` — μόνο ποσά κατηγοριών (χωρίς διπλομέτρηση υποκατηγοριών). |
| `models/budget_model.dart` | **E140:** `dayAfter` αντί `add(Duration(days: 1))` στο `matchesTransaction`. **E136:** `withGroupIdentity(...)` (διατηρεί uuid/type/category/amount/flags/createdAt/device, κανονικοποιεί ημερομηνίες, επιτρέπει καθαρισμό nullable `name`/`accountId`). |
| `core/utils/calendar_date_policy.dart` (νέο) | `dateOnly`, `dayAfter`, `startOfWeek`, `endOfWeek` — ημερολογιακή αριθμητική τοπικής ημέρας (χωρίς ώρα/DST). |
| `transactions_provider.dart`, `transactions_show_page.dart` | **E140:** `CalendarDatePolicy.dayAfter`/`dateOnly` στα όρια ημερομηνιών query/εμφάνισης. |
| `budget_page.dart` | **E135:** απόκρυψη `isTotalBudget` από λίστα/ενέργειες, `groupActionMembers` για edit/delete/move, banner legacy total με πλήθος & ρητό καθαρισμό με επιβεβαίωση (`deleteBudgetBatch`). **E139:** typed αποτελέσματα edit/add/delete/move με μηνύματα επιτυχίας/αποτυχίας. **E142:** theme-aware μενού/διάλογοι/badges/progress/divider/Πορεία-Σύνολο/FAB. **E143:** αφαίρεση του block `// DEBUG - ΑΦΑΙΡΕΣΕ ΜΕΤΑ` στο `_moveGroupedBudget`. |

## Tests

- Νέα: `test/unit/providers/budgets_provider_test.dart`, `test/unit/core/utils/budget_batch_policy_test.dart`, `test/unit/core/utils/calendar_date_policy_test.dart`, `test/unit/presentation/screens/budget/budget_page_test.dart`, `test/unit/presentation/screens/stats/stats4_budget_page_test.dart`.
- Επεκτάσεις: `write_outcome_test.dart`, `budget_edit_policy_test.dart`, `stats4_policy_test.dart`, `budget_model_test.dart`, `app_messenger_test.dart`.

## Quality gates

`flutter analyze` ✅ No issues found (0/0/0) · `flutter test` ✅ **1023/1023**.

## Backups

`backups/` — αντίγραφα ανά βήμα (μεταξύ άλλων `budget_page_20261216_e142.bak`, `input_budget_page_20261216_e142.bak`, `budget_page_20261216_e143.bak`, `error_list_20261216_e135-e143_final.bak`, `oldsessions_20261216_e135-e143_final.bak`, `pubspec_20261216_2.4.15.bak`). Κανένα credentials/secret σε backups ή repo.

### Device test

Device test: POCO X3 ✅ (build 2.4.15+55)
