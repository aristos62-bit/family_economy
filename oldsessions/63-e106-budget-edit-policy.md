# Session 54 (2026-11-30) — E106: επεξεργασία budget χωρίς σιωπηλή διαγραφή

> **Κεφάλαιο 63/63** · **Ημερομηνία:** 2026-11-30 · **Σχετικά:** E106, `budget_edit_policy`, `_disposed`

### Πλαίσιο

Το E106 βρέθηκε στο device test 17 (κεφ. 62): edit budget → «Ποσό» κενό →
save → `0 budgets + N deletes` → soft-delete του προϋπολογισμού. Η αρχική
σημείωση του `error_list.md` απέδιδε το πρόβλημα μόνο στο init. Η πραγματική
αιτία ήταν διπλή:

- `input_budget_page.dart:709-716` μηδένιζε το ποσό **κατηγορίας** όταν η
  κατηγορία είχε υποκατηγορίες (ανεξάρτητα από το prefill).
- Το init έτρεχε μία φορά στο `_isLoading` post-frame, πριν φτάσουν οι
  κατηγορίες, και το `saveBudgetBatch` δεν είχε φραγή για batch με μόνο deletes.

### Λύση

**Νέο καθαρό `lib/core/utils/budget_edit_policy.dart`** (0 Firebase/Flutter):

| Τύπος | Ρόλος |
|---|---|
| `BudgetEditPrefill` | `categoryAmounts`, `subcategoryAmounts`, `manualCategories` |
| `BudgetEditCategoryInput` | `categoryId` + ορατές `subcategoryIds` |
| `BudgetEditRow` | γραμμή πλάνου + προαιρετικό `existing` (uuid/created_at) |
| `BudgetEditPlan` | `rows`, `deleteUuids`, `removedCount`, `isBlocked` |
| `buildPrefill` | κανόνες (α)-(δ): κατηγορία, υποκατηγορία, άθροισμα > ποσό κατηγορίας, μηδενικά δεν σβήνουν θετικά |
| `buildPlan` | γραμμές φόρμας, reuse uuid ανά `(categoryId, subcategoryId)`, soft-delete μόνο όσων η φόρμα αναπαριστά, `isBlocked` όταν δεν μένει ποσό |

**`input_budget_page.dart`**

- `_scheduleInitialization()` περιμένει `CategoriesProvider.firstLoad` και
  τρέχει **μία** φορά· edit mode ξεκινά με φίλτρο «Όλες οι Κατηγορίες» (`-1`).
- Lazy controllers ανά κατηγορία/υποκατηγορία + `_seedPrefillAmounts` για
  γραμμές που εμφανίζονται αργότερα (νέες υποκατηγορίες).
- `_saveBudget`: `buildPlan` → blocked → `budgetNothingToSave`· αλλιώς
  `AlertDialog` επιβεβαίωσης (`_confirmBudgetRemovals`) πριν από το batch.
- Διατήρηση `created_at` / `last_modified_device_id`, νέο id μόνο για νέες γραμμές.

**`budgets_provider.dart`** — `_disposed` guard: `_onBudgetsChanged`/`_onError`
επιστρέφουν, 9 `notifyListeners()` γίνονται `if (!_disposed)`, το `dispose()`
θέτει `_disposed = true` πρώτα.

**`message_policy.dart`** — νέα σταθερά `budgetNothingToSave`
(«Δεν υπάρχει ποσό για αποθήκευση. Συμπληρώστε τουλάχιστον ένα ποσό.»).

### Αποφάσεις

- **D1 → Β:** φραγή κενού πλάνου + διάλογος επιβεβαίωσης όταν αφαιρούνται ποσά.
- **D2 → Α:** διατήρηση ποσού κατηγορίας μέσω `manualCategories` (όταν δεν
  υπάρχουν ποσά υποκατηγοριών· αλλιώς υπερισχύει το άθροισμά τους).
- **D3 → Β:** επαναχρήση uuid για ίδιο `(categoryId, subcategoryId)`, νέο id
  μόνο για νέες γραμμές.
- **Preservation:** `total`, ανενεργά και κατηγορίες/υποκατηγορίες εκτός
  τρέχουσας λίστας δεν διαγράφονται ποτέ από το πλάνο.

### Tests

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze` | ✅ 0 errors / 0 warnings / 0 info |
| `flutter test` | ✅ **429/429** (416 + 13 νέα `budget_edit_policy_test.dart`) |
| `flutter build apk --debug` | ✅ `app-debug.apk` |

Τα 13 tests καλύπτουν: διατήρηση ποσού κατηγορίας, υπεροχή αθροίσματος
υποκατηγοριών, μηδενικό ποσό, διαγραμμένα/ανενεργά, reuse uuid, κενή φόρμα
με/χωρίς παλιά, delete set, στρογγυλοποίηση `0.1+0.2`, manual υπεροχή,
preservation `total` και υποκατηγορίας εκτός λίστας, πλήρες σενάριο ομάδας.

### Device tests (POCO X3 NFC, `9593c01e`, Android 12, debug 2.3.20+27)

Λογαριασμός `demo@yahoo.com`· δεδομένα δοκιμής `E106-TEST` (4 docs μέσω REST:
Διατροφή 300, Στέγαση 200 + Συντήρηση 100, total 1000).

| # | Έλεγχος | Αποτέλεσμα |
|---|---|---|
| 1 | Άνοιγμα edit ομάδας | ✅ φίλτρο «Όλες», Διατροφή 300,00, Στέγαση 100,00 (άθροισμα) |
| 2 | Υποκατηγορία | ✅ Συντήρηση 100,00 προ-συμπληρωμένο |
| 3 | Καθαρισμός Διατροφής → Αποθήκευση | ✅ διάλογος «Θα αφαιρεθεί 1 ποσό από τον προϋπολογισμό» |
| 4 | Άκυρο στον διάλογο | ✅ καμία αλλαγή (4 alive, ίδια ποσά) |
| 5 | Συνέχεια | ✅ μόνο `e106-cat-a` `deleted:true`· cat-b/sub-b1 ίδια ids· total ανέπαφο |
| 6 | Κενή φόρμα (clear Συντήρησης) → Αποθήκευση | ✅ «Δεν υπάρχει ποσό για αποθήκευση…», κανένας διάλογος, καμία εγγραφή |
| 7 | REST έλεγχος | ✅ 4 docs, 0 νέα ids, 0 διπλότυπα |
| 8 | Cleanup + επαναφορά | ✅ hard delete 4 docs → **17 alive**· logout → οθόνη σύνδεσης· `/sdcard` temp/ρυθμίσεις συσκευής επαναφέρθηκαν |

Στοιχεία: `device test/E106_device_tests.md`,
`device test/screenshots/e106_0*.png`, `device test/logs/e106_*.xml`,
`device test/tools/e106_setup.ps1`.

### Αρχεία

- `lib/core/utils/budget_edit_policy.dart` (νέο)
- `lib/presentation/screens/budget/input_budget_page.dart`
- `lib/providers/budgets_provider.dart`
- `lib/core/utils/message_policy.dart`
- `test/unit/core/utils/budget_edit_policy_test.dart` (νέο, 13 tests)
- `error_list.md` (E106 ✅ + διόρθωση αιτίας), `DESIGN.md` §3.2/§8.9
- Backups: `backups/2026-11-30-e106-budget-edit/`

**Commit:** `0688bf9`
