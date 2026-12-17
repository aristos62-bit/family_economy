# 114 — E135/E139/E140 follow-up: ενιαίο batch, preserved total & ημερομηνίες stats4

**Ημερομηνία:** 2026-12-17 · **Έκδοση:** 2.4.16+56 · **Ευρήματα:** follow-up E135/E139/E140 ✅ FIXED

## Πλαίσιο

Follow-up ελέγχου πάνω στα E135–E143 (`oldsessions/113`): ενοποίηση καταγραφής saves+deletes, ημερολογιακή ασφαλής περίοδος stats4 και εξαίρεση legacy `total` από preserved/carry. Χωρίς αλλαγή schema, `firestore.rules`, ονομάτων πεδίων ή `_applyOutcome`.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `budgets_provider.dart` | Ενιαία σειρά ops (`saves` πρώτα, `deletes` μετά) χωρισμένη από `BudgetBatchPolicy.chunks` (≤499), ένα `WriteBatch` ανά chunk μέσω `_newBudgetBatch`: όταν το σύνολο ops ≤499, όλα γράφονται σε ένα atomic batch· αλλιώς ordered chunks με partial `WriteOutcomeResult`. Τα σχόλια «all-or-nothing» ενημερώθηκαν σε ενιαίο atomic batch ≤499 / chunks. |
| `calendar_date_policy.dart` | Νέο `CalendarDatePolicy.addDays(d, days)` — ημερολογιακή αριθμητική τοπικής ημέρας (`DateTime(d.year, d.month, d.day + days)`), ασφαλές σε DST. |
| `stats4_budget_page.dart` | `_getBudgetDateRange` χρησιμοποιεί `CalendarDatePolicy.addDays` (6/29/364 ημέρες) και `CalendarDatePolicy.dateOnly` για custom εύρος· ενημερώθηκε σχόλιο batch. |
| `input_budget_page.dart` | Ενημερώθηκε σχόλιο edit-mode batch σε ενιαίο atomic batch ≤499 / chunks. |
| `budget_edit_policy.dart` | `buildPlan` εξαιρεί legacy `isTotalBudget` από preserved/carry (δεν μπαίνει σε preserved/carried/deletes — μένει άθικτο μέχρι ρητό καθαρμό)· ενημερώθηκαν σχόλια. |
| `budgets_provider_test.dart` | Νέο mixed save+delete test ≤499: 1 commit, `totalChunks == 1`, σωστά saved + soft-deleted docs. |
| `calendar_date_policy_test.dart` | 5 tests `addDays` (ημερολογιακά πεδία, DST φθινοπώρου/άνοιξης, αλλαγή μήνα/έτους, immutability). |
| `budget_edit_policy_test.dart` | Ενημερώσεις expectations χωρίς `b-total` + νέο test «legacy total: όχι στα preserved, όχι στα carried, όχι στα deletes». |
| `pubspec.yaml` | Έκδοση `2.4.15+55` → `2.4.16+56` (PATCH + BUILD). |

## Quality gates

`flutter analyze` ✅ No issues found (0/0/0) · `flutter test` ✅ **1030/1030** (από 1023 + 7 νέα tests).

## Backups

`backups/` — αντίγραφα πριν από τις αλλαγές (`*_20261217_followup.bak`: `budgets_provider`, `input_budget_page`, `stats4_budget_page`, `calendar_date_policy`, `budget_edit_policy`, `budgets_provider_test`, `calendar_date_policy_test`, `budget_edit_policy_test`, `pubspec`, `DESIGN`, `error_list`, `oldsessions`). Κανένα credentials/secret σε backups ή repo.

## Device test

Device test: POCO X3 ✅ (build 2.4.16+56)
