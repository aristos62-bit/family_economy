# 123 — E149: Scope επιλογών στα αποθηκευμένα budgets stats4 & Spent

**Ημερομηνία:** 2026-12-19 · **Έκδοση:** 2.4.19+59 · **Εύρημα:** E149 ✅ FIXED

## Πλαίσιο

Μετά το E148 (εξαιρέσεις στον «Στόχο Εξοικονόμησης») τα budgets από το stats4
αποθηκεύονταν με `accountId: null` και χωρίς scope, ενώ ο υπολογισμός είχε φιλτραριστεί
με την επιλογή (`_calcInput.selection`). Category budget μετρούσε εξαιρούμενη υποκατηγορία
και εξαιρούμενο λογαριασμό· subcategory budget μετρούσε εξαιρούμενο λογαριασμό. Το
«Spent» αμέσως μετά την αποθήκευση δεν συμφωνούσε με τον υπολογισμό.

## Αποφάσεις

- **Scope στα budgets:** προαιρετικά `included_account_ids` (`string[] | null`) και
  `included_subcategory_ids` (`string[] | null`, μόνο για `category` budgets)· `null` =
  χωρίς περιορισμό (σημερινή συμπεριφορά/legacy docs).
- **Normalization:** `BudgetModel.normalizeIdList` καθαρίζει/ταξινομεί, κενή → `null`,
  αφαιρεί `__none__`. Αν υπάρχουν και `accountId` και `includedAccountIds`, ισχύει η τομή.
  Category budget με `includedSubcategoryIds != null` απαιτεί πραγματικό `subcategoryId`
  στη λίστα· νέα υποκατηγορία μετά την αποθήκευση δεν μετρά σε scoped category budget.
- **Scope από snapshot:** το scope υπολογίζεται στο `_computeOutcome` από το snapshot
  επιλογής και τους ίδιους καταλόγους, φυλάσσεται στο `_CalcOutcome.scope`/`_lastScope`
  και περνά στον `_saveBudgets` (όχι στο `_saveBudgets`). Πλήρης επιλογή → `null`, μερική →
  ταξινομημένη λίστα, ανά κατηγορία subcategory scopes. Ο διάλογος εξηγεί ότι θα μετρά
  μόνο τις επιλεγμένες κινήσεις.
- **Επεξεργασία:** στην επεξεργασία διατηρείται το scope του `existing`: account scope
  μόνο όταν `_selectedAccountId == existing.accountId` (στο `carryPreservedToGroup` όταν
  `budget.accountId == identity.accountId`), αλλιώς καθαρίζεται· subcategory scope
  διατηρείται. Λόγω omit-null + `merge: true` + `copyWith ??`, υπάρχον doc δεν σβήνει
  απλώς επειδή λείπει το πεδίο.
- **Spent:** το scope μπαίνει στο `_budgetKey` του `budget_spent_sync_policy`, ώστε αλλαγή
  scope να αλλάζει fingerprint και να επανυπολογίζεται το Spent (σειρά λίστας αδιάφορη
  λόγω normalization).
- **Rules:** `optionalIdListOk(value)` = `null` ή λίστα ≤ 100 στοιχεία· έλεγχος σε
  create/update των budgets όταν τα πεδία υπάρχουν/αγγίζονται.
- **Έκδοση:** MINOR + BUILD (`2.4.19+59`).

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/models/budget_model.dart` | `includedAccountIds`/`includedSubcategoryIds`, `normalizeIdList`/`parseIdList`, `fromFirestore`, conditional `toMap`, `copyWith`, `withGroupIdentity` (`clearAccountScope`), φιλτράρισμα `matchesTransaction` (account τομή + category subcategory scope). |
| `lib/core/utils/stats4_policy.dart` | Νέο `Stats4BudgetScope` + `Stats4Policy.budgetScope(...)` από `ReportSelection`/καταλόγους. |
| `lib/presentation/screens/stats/stats4_budget_page.dart` | `_CalcOutcome.scope`, `_lastScope`, υπολογισμός scope στο `_computeOutcome`, snapshot scope στον διάλογο αποθήκευσης + ενημερωμένο κείμενο, scope στα `BudgetModel` του `_saveBudgets`. |
| `lib/core/utils/budget_edit_policy.dart` | `carryPreservedToGroup`: `clearAccountScope` όταν αλλάζει ο λογαριασμός ομάδας. |
| `lib/presentation/screens/budget/input_budget_page.dart` | Διατήρηση scope από `row.existing` στο `_saveBudget` (account μόνο αν μένει ίδιος, subcategory για category rows). |
| `lib/core/utils/budget_spent_sync_policy.dart` | Scope στο `_budgetKey` fingerprint. |
| `firestore.rules` | `optionalIdListOk` + validation create/update budgets. |
| `test/unit/models/budget_model_test.dart` | Group E149: normalization, constructor, toMap/fromFirestore, copyWith/withGroupIdentity/clearAccountScope, `matchesTransaction` scope. |
| `test/unit/core/utils/stats4_policy_test.dart` | Tests `budgetScope` από επιλογή stats4. |
| `test/unit/core/utils/budget_edit_policy_test.dart` | Tests preservation/clear scope στο `carryPreservedToGroup`. |
| `test/unit/core/utils/budget_spent_sync_policy_test.dart` | Tests fingerprint με scope. |
| `test/unit/presentation/screens/stats/stats4_budget_page_test.dart` | Scope assertions στον E148 ροή αποθήκευσης. |
| `tools/rules_test/firestore.rules.test.js` | +3 emulator cases E149 (allow scoped, deny >100, deny non-list). |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0 errors / 0 warnings / 0 info).
- `flutter test` ✅ **1134/1134** (από **1115/1115**, +19 tests).
- `npm run test:rules` ✅ **150 checks passed** (από 147, +3 E149 cases).
- Ενημερώθηκαν docs: `DESIGN.md` (§1.1/§1.5.2/§6.2/§8.9), `error_list.md`, `oldsessions.md`.
- Device test: POCO X3 ✅ (build 2.4.19+59).

## Backups

- `backups/E149_20261219/` — πριν τις αλλαγές κώδικα/tests/rules/docs/pubspec (17 αρχεία).
- `backups/2026-12-19-e149-device-docs/` — πριν την προσθήκη device test/docs.

## Εκκρεμότητες

- Κανένα ανοιχτό σημείο από το E149.
- Κοσμητική εκκρεμότητα: η `budget_page.dart` εμφανίζει «Λογαριασμός: Όλοι» και για scoped budgets.
- Ανεξάρτητα ανοιχτά: AUD-048 (P4) και τα υπόλοιπα του `error_list.md`.
