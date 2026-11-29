# 58 — E101: τα «Spent» ακολουθούν τις κινήσεις σε πραγματικό χρόνο (v5)

> **Ημερομηνία:** 29/11/2026 · **Session:** 51 · **Έκδοση:** `2.3.19+26` (χωρίς version bump)
> **Σχετικά:** E101 · απόπειρα 28/11/2026 (reverted) · P3 (νέο εύρημα)

## Πλαίσιο

Στη σελίδα Προϋπολογισμών τα «Spent» έμεναν παλιά όταν σε μια κίνηση άλλαζε **μόνο** η κατηγορία/υποκατηγορία ή ο λογαριασμός (ίδιο ποσό). Χρειαζόταν cold start.

| # | Αιτία | Τι συνέβαινε |
|---|---|---|
| 1 | `if (_lastTxHash.isEmpty && budgetsP.isSpentCachePopulated) return;` | Το `BudgetPage` καταστρέφεται στο άλλαγμα καρτέλας (`PageView` χωρίς keep-alive) → `_lastTxHash` πάντα κενό· το `_spentAmountCache` επιβιώνει στον root provider → skip recalc |
| 2 | `_buildTxHash` = `id:amount` | Αλλαγή κατηγορίας/account/ημερομηνίας δεν άλλαζε το hash → skip |

Η απόπειρα της 28/11 (hash με περισσότερα πεδία + αφαίρεση του early-return) **απέτυχε**: ο recalc έτρεχε πριν γεμίσει το cache και μηδένιζε όλα τα spent. Επαναφορά από `backups/2026-11-28-e101-budget-spent-realtime/`.

## Σχεδιασμός v5

Τρεις αρχές:

1. **Ένα σημείο αλήθειας** για το «άλλαξαν τα δεδομένα;» → καθαρή πολιτική, εκτός UI.
2. **Ποτέ υπολογισμός πάνω σε άγνωστο dataset** → `isPeriodReady` (listener + cache + ακριβές εύρος).
3. **Μία διαδρομή υπολογισμού** → `BudgetsProvider.syncSpentFromCache`, καμία άλλη.

| Στοιχείο | Ρόλος |
|---|---|
| `core/utils/budget_spent_sync_policy.dart` (νέο) | `buildSpentFingerprint` (ταξινομημένο: `id/ποσό/account/category/subcategory/transferGroup/date/transaction_type` + πεδία budgets + `rangeKey`) · `shouldSyncSpent` (false όταν `datasetReady == false`) |
| `TransactionsProvider.isPeriodReady` | Ενεργός listener **και** cache **και** ίδιο εύρος· αποφασίζει μόνο τον υπολογισμό, ποτέ τη φόρτωση (όχι βρόχος σε permission-denied) |
| `BudgetsProvider.syncSpentFromCache` | Συγκρίνει fingerprint/range· αν άλλαξαν → `calculateSpentAmountsFromCache` + `notifyListeners()` |
| `BudgetsProvider.invalidateSpentFingerprint` | Στο app resume — μηδενίζει το αποτύπωμα, όχι το cache |
| `budget_page.dart` | Ένα debounce 250 ms (δεν ακυρώνεται σε κάθε build)· μέσα του φρέσκα txs + `isPeriodReady` + sync· `_listeningStart/_listeningEnd` γράφονται στο post-frame callback πριν το `loadPeriod` |

### Τι αφαιρέθηκε

`calculateSpentAmount`, `recalculateAllSpentAmounts`, `_calculateSpentAmountsAsync`, `saveBudget` (0 call sites), `isSpentCachePopulated`, ο μηδενισμός cache στο `saveBudgetBatch`, ο επανυπολογισμός στο `updateBudgetDates`, `_lastTxHash`/`_buildTxHash`.

### Όριο ημερομηνίας

`BudgetModel.matchesTransaction`: `date >= startDate && date < endDate + 1 ημέρα` — ίδιο με το Firestore query, άρα μετράει **όλη** η `endDate` (π.χ. 23:59).

## Αρχεία

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/budget_spent_sync_policy.dart` | νέο — fingerprint + `shouldSyncSpent` |
| `lib/providers/budgets_provider.dart` | `syncSpentFromCache`, `invalidateSpentFingerprint`, αφαιρέσεις |
| `lib/providers/transactions_provider.dart` | `transactionType` στο μοντέλο, `isPeriodReady` |
| `lib/models/budget_model.dart` | άνω όριο `matchesTransaction` |
| `lib/presentation/screens/budget/budget_page.dart` | νέο debounce/ready/sync, resume invalidation |
| `test/unit/core/utils/budget_spent_sync_policy_test.dart` | νέο — 8 tests |
| `test/unit/models/budget_model_test.dart` | +1 test (23:59 της `endDate`) |
| `DESIGN.md` | §5.2, §5.6 |

## Quality gates

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze` | ✅ No issues found (0/0/0) |
| `flutter test` (πλήρες) | ✅ **409/409** |
| `flutter build apk --debug` | ✅ `app-debug.apk` |

## Device test (POCO X3 NFC, Android 12)

9 σενάρια ✅ — αλλαγή μόνο κατηγορίας (150→180 / 50→20), επαναφορά, αλλαγή μόνο λογαριασμού (150→50 σε budget με φίλτρο), κίνηση 23:59 `endDate` (μετράει) και 00:01 (δεν μετράει), δημιουργία budget από φόρμα (spent 500 αμέσως, όχι 0), επεξεργασία από φόρμα (700 € και στα δύο saves), offline (τελευταίες τιμές, κανένα loop), επανασύνδεση.

Στοιχεία: `device test/E101_device_tests.md` · screenshots `e101_01…e101_21`.

## Backups

- `backups/2026-11-29-e101-v5/` — `budgets_provider.dart`, `transactions_provider.dart`, `budget_model.dart`, `budget_page.dart`, `DESIGN.md`, `error_list.md`, `oldsessions.md`.

## Σημειώσεις

- Νέα εύρημα **P3** (ℹ️ INFO): `getBudgetsByPeriodAndAccount` με 0 call sites — δεν αφαιρέθηκε (εκτός scope).
- Καμία αλλαγή σε Firestore schema/rules/queries, κανένα νέο package.
- Το νέο budget Νοεμβρίου από το device test διατηρήθηκε (ζητήθηκε να μη διαγραφεί)· όλες οι κινήσεις επαναφέρθηκαν στις αρχικές τιμές.
