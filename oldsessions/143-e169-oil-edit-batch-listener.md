# 143 - E169/E177: atomic edit αγοράς πετρελαίου, listener υπολοίπου & timeout εγγραφής

**Ημερομηνία:** 2026-12-26 · **Έκδοση:** 2.4.33+73 (bump) · **Ευρήματα:** E169, E177 → FIXED

## Πρόβλημα

- **E169:** αν η σύνδεση κοπεί κατά τη διάρκεια edit αγοράς μετά τον offline guard, ο διάλογος έμενε με spinner χωρίς timeout και το «Άκυρο» παρέμενε ενεργό ενώ η εγγραφή ολοκληρωνόταν μετά την επανάσύνδεση.
- **E177:** `isLatest` freeze — αλλαγή ημερομηνίας ώστε η αγορά να γίνει νεότερη/παλαιότερη εφάρμοζε λάθος delta στα λίτρα.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/presentation/screens/options/oil/avg_cost_calculator.dart` | Νέο: `OilPurchase`, `OilTankFields`, καθαρές `computeTankFields` (κοινή edit/delete, κενή λίστα → 0/0/null, clamp λίτρων, μέσο κόστος, νεότερη ημερομηνία με tie-break `id` φθίνουσα) και `editLitersDelta` (E177: delta με βάση την αγορά πριν/μετά). |
| `lib/presentation/screens/options/oil/purchase_edit_dialog.dart` | Νέο: `PurchaseEditDialog` — validation, offline guard, disabled πεδία/ημερομηνία/κουμπιά όσο αποθηκεύει, `PopScope`, inline σφάλματα + `ensureVisible`/ανακοίνωση, `onSaveEdit` → `WriteOutcome?`· δεν δείχνει μηνύματα έκβασης (τα δείχνει το sheet). |
| `lib/presentation/screens/options/oil_page.dart` | Listener στο `settings/oil_tank` μετά την επιτυχή `_loadSettings` (ενημερώνει μόνο τα 3 recalc πεδία + `_hasOilTankDoc`, ακυρώνεται σε νέα συνδρομή/dispose)· `_savePurchaseEdit` (ανάγνωση `Source.cache`, atomic `WriteBatch` αγοράς + `oil_tank`, `awaitWriteOutcome` 3s, `onLateError`)· `_recalculateAvgCost` μέσω `computeTankFields`· `_saveSettings` εξαιρεί τα 3 recalc πεδία. |
| `lib/presentation/screens/options/oil/purchase_history.dart` | Το edit ανοίγει `PurchaseEditDialog` → `showWriteOutcome` + late error handler· η ροή διαγραφής μένει αμετάβλητη (E173). |
| `lib/presentation/screens/options/oil/tank_settings.dart` | `toMap`/`save(includeComputedFields:)` και `withComputedFields(...)`. |
| `lib/presentation/screens/options/oil/utils.dart` | `buildNumberField(enabled:)`. |
| `lib/presentation/screens/options/oil/oil.dart` | Νέα exports. |
| `test/unit/presentation/screens/options/oil/{avg_cost_calculator_test,purchase_edit_dialog_test,tank_settings_test}.dart` | Νέα tests (17 + 8 + 3 = 28). |
| `test/unit/core/messaging/l11_guard_test.dart` | Ενημερωμένα markers νέου διαλόγου/sheet. |
| `DESIGN.md`, `error_list.md`, `oldsessions.md` | §3/§5.12, καταστάσεις E169/E177, ευρετήριο. |

## Εκτός scope

- Delete αγοράς (E173), προσθήκη αγοράς (E174), Web επιβεβαίωση (E175), line-count `oil_page.dart` (E176) παραμένουν ανοιχτά.
- Ο υπολογισμός λίτρων παραμένει delta-based — δεν αποθηκεύεται απόλυτη στάθμη πριν την τελευταία αγορά.

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test` → **1403/1403** (+28).
- `npm run test:rules` → **151 checks passed**.
- `flutter build apk --debug` → ✅ `2.4.33+73`.
- Device test: POCO X3 ✅ (build 73)

## Backups

- `backups/2026-12-26-e169-oil-edit-fix/` — pre-session αντίγραφα όλων των αρχείων κώδικα/tests/docs/`pubspec.yaml`.
- `backups/2026-12-26-e169-docs-final/` — `error_list.md`, `DESIGN.md`, `oldsessions.md` πριν την τελική ενημέρωση.
