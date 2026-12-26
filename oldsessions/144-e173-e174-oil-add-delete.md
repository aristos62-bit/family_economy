# 144 - E173/E174: προσθήκη & διαγραφή αγοράς πετρελαίου (atomic, timeout, παλαιότερη αγορά)

**Ημερομηνία:** 2026-12-26 · **Έκδοση:** 2.4.34+74 (bump) · **Ευρήματα:** E173, E174, E178, E179, E180 → FIXED

## Πρόβλημα

- **E174:** η προσθήκη αγοράς έκανε δύο ανεξάρτητα writes (`oil_purchases` + `oil_tank`) χωρίς timeout/queued handling → κίνδυνος μισής κατάστασης και μπλοκάρισμα offline.
- **E178:** άκυρη «Τιμή υπάρχοντος αποθέματος» άφηνε το `_isSaving = true` πριν την validation → μόνιμα disabled «Αποθήκευση...».
- **E179:** αγορά με παλαιότερη ημερομηνία από την τελευταία έγραφε λάθος `last_purchase_date`/`liters_at_last_purchase`.
- **E180:** κενή «Τιμή υπάρχοντος αποθέματος» με μέσο κόστος 0 υπολόγιζε το παλιό απόθεμα με τιμή 0.
- **E173:** η διαγραφή αγοράς έκανε `delete()` + `_recalculateAvgCost` (server get/set) χωρίς timeout/queued handling και χωρίς atomic batch.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/presentation/screens/options/oil/avg_cost_calculator.dart` | Νέα `isOlderPurchaseDay`, `PurchaseAddResult`, `computePurchaseAdd` (νέα/ίδια ημέρα → στάθμη/λίτρα/μέσο κόστος· παλαιότερη → μόνο ιστορικό + μέσο κόστος) και `deleteLitersDelta` (delete νεότερης → `-liters`, αλλιώς 0, tie-break `id` φθίνουσα). |
| `lib/presentation/screens/options/oil/purchase_writes.dart` | Νέο: `PurchaseSaveResult`, `SavePurchaseCallback`, `purchaseFromDoc`, `savePurchaseAdd` — atomic `WriteBatch` αγοράς + `oil_tank`, `awaitWriteOutcome` 3s, `onLateError`· παλαιότερη αγορά με online `get` 3s (`awaitOnlineOutcome`) + Web `isFromCache` guard. |
| `lib/presentation/screens/options/oil/purchase_card.dart` | Inject `onSavePurchase`/`onPurchaseSaved`/`onPurchaseReverted`· διπλός guard `_isSaving`· validation πριν το saving (E178)· E180 υποχρεωτική τιμή υπάρχοντος αποθέματος· κλείδωμα πεδίων/ημερομηνίας· σημείωση παλαιότερης αγοράς· rollback στάθμης σε late error· αφαίρεση `recalculateAvgCost`. |
| `lib/presentation/screens/options/oil/purchase_delete_dialog.dart` | Νέο: `PurchaseDeleteDialog` — offline guard inline, spinner/disabled, `PopScope`, inline σφάλμα + `ensureVisible`/ανακοίνωση, pop `WriteOutcome` (μηδέν μηνύματα μέσα στον διάλογο). |
| `lib/presentation/screens/options/oil/utils.dart` | Κοινός `showLateWriteError(action:, local/root messenger)` για add/edit/delete. |
| `lib/presentation/screens/options/oil/purchase_history.dart` | Η διαγραφή ανοίγει `PurchaseDeleteDialog` → `showWriteOutcome` + late error· το edit χρησιμοποιεί τον κοινό helper. |
| `lib/presentation/screens/options/oil_page.dart` | `_onPurchaseSaved(double)`/`_onPurchaseReverted`, `_savePurchaseAdd`, `_readPurchasesCache`, `_setTankFieldsInBatch`, `_savePurchaseDelete` (atomic batch delete + `oil_tank`)· αφαίρεση `_recalculateAvgCost`/`_purchaseFromDoc`. |
| `lib/presentation/screens/options/oil/oil.dart` | Νέα exports. |
| `test/unit/presentation/screens/options/oil/avg_cost_calculator_test.dart` | Tests `isOlderPurchaseDay`, `computePurchaseAdd`, `deleteLitersDelta`. |
| `test/unit/presentation/screens/options/oil/purchase_card_test.dart` | Νέο: widget tests προσθήκης (validation/E180/offline/confirmed/denied/null/κλείδωμα/διπλό tap/queued+late rollback/παλαιότερη αγορά). |
| `test/unit/presentation/screens/options/oil/purchase_delete_dialog_test.dart` | Νέο: widget tests διαγραφής (confirmed/offline/spinner+PopScope/διπλό tap/εκβάσεις/null/εξαίρεση). |
| `test/unit/core/messaging/l11_guard_test.dart` | Markers νέου διαλόγου διαγραφής. |
| `DESIGN.md`, `error_list.md`, `oldsessions.md` | §1/§3/§5.12, καταστάσεις E173/E174/E178–E180, ευρετήριο. |

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test` → **1435/1435**.
- `flutter build apk --debug` → ✅ `2.4.34+74`.
- Device test: POCO X3 ✅ (build 74)

## Backups

- `backups/2026-12-26-e174-oil-add/` — pre-E174 αντίγραφα.
- `backups/2026-12-26-e173-e174-final/` — pre-E173/τελικής ενημέρωσης αντίγραφα.
