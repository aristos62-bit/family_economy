# 106 — E120: offline journal, έλεγχος αναφορών & AUD-060

**Ημερομηνία:** 09/12/2026 · **Έκδοση:** `2.4.11+51` · **Τύπος:** διόρθωση σφάλματος (offline εγγραφές)

## Πλαίσιο

Μια offline κίνηση μπορούσε να γραφτεί με κατηγορία/υποκατηγορία που είχε διαγραφεί από άλλη συσκευή. Το Firestore την accept-άριζε ή την απέρριπτε σιωπηλά, χωρίς ενημέρωση. Το AUD-060 (κινήσεις με διαγραμμένη/κρυφή αναφορά να μη χάνονται από σύνολα/γραφήματα) ενσωματώθηκε στο ίδιο εύρημα.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `core/utils/transaction_reference_policy.dart` *(νέο)* | `ok` / `catalogNotLoaded` / missing|deleted|hidden κατηγορίας ή υποκατηγορίας· κοινά μηνύματα/λόγοι αποτυχίας· ετικέτες ορφανών |
| `core/utils/offline_transaction_journal.dart` *(νέο)* | Μοντέλο/encode/decode (`v=1`, kind create/edit/scheduledCreate, status pending/rejected)· μόνο IDs, όριο 50 |
| `core/services/offline_transaction_journal_service.dart` *(νέο)* | SharedPreferences ανά χρήστη, σειριακό read-modify-write, best-effort |
| `core/services/offline_transaction_reconciler.dart` *(νέο)* | `waitForPendingWrites` 10s → server read· εφαρμοσμένο → clear· χαμένη αναφορά → «δεν καταχωρήθηκε» + ειδοποίηση· timeout → postpone |
| `core/utils/session_cleanup_policy.dart` | Το `offline_tx_journal_{uid}` ως per-uid κλειδί |
| `providers/categories_provider.dart` | `hasCategoriesLoaded`, `findCategoryByUuid`, `findSubcategoryByUuid`, `hasLoadedCatalogFor`, `checkReferences` (catalog not loaded → allow + verify) |
| `core/services/transactions_actions_service.dart` | Προαιρετικό `transactionUuid` σε `create`/`_createIncomeExpense` |
| `services/scheduled_transactions_service.dart` | `referenceMissing` + `failureReason`, έλεγχος αναφορών πριν την εκτέλεση, reason-aware ειδοποίηση, φραγή reschedule, προαιρετικό `transactionUuid` |
| `presentation/screens/home/home_page.dart` | Διάλογος αποτυχημένης scheduled με λόγο· «Κλείσιμο» αντί «Επαναπρογραμματισμός» για αναφορές |
| `presentation/screens/transactions/transaction_entry_details_step.dart` | Έλεγχος πριν την εγγραφή· journal + uuid για create/scheduledCreate· μήνυμα επαλήθευσης |
| `presentation/screens/transactions/transactions_show_page.dart` | Έλεγχος πριν την επεξεργασία· journal `edit` στην offline διαδρομή |
| `core/services/connectivity_service.dart` / `main.dart` | `onConfirmedOnline`· `_setupOfflineReconciler` μετά το Firebase init (auth listener + connectivity) |
| `core/utils/subcategory_policy.dart`, `providers/transactions_provider.dart` | `orphanSubcategoryCategoryIds` (AUD-060) |
| `presentation/screens/stats/stats_page.dart`, `charts/graf_5_page.dart` | Ετικέτες ορφανών, orphan bucket, τύπος ορφανής κατηγορίας από το πρόσημο |
| `firestore.rules` | `categoryRefOk()` σε create/αλλαγή αναφοράς· `categoryReferenceChanged()`· μεταφορές exempt· `hidden` επιτρέπεται· legacy χωρίς `category_id` περνά |
| Τests | Reference policy, journal encode/decode/service, reconciler (FakeFirebaseFirestore), `transactionUuid` create, subcategory orphan policy, rules cases |

## Αποφάσεις

1. Κατάλογος που δεν έχει φορτώσει → επιτρέπεται, με μήνυμα «θα επαληθευτεί στον συγχρονισμό».
2. Stale επιλογή (missing/deleted/hidden) → μπλοκάρισμα πριν την εγγραφή.
3. Απόρριψη στον server → «δεν καταχωρήθηκε» + χειροκίνητη επανεγγραφή, χωρίς αυτόματη επανάγραφη.
4. Παλιά orphans → μόνο εμφάνιση/ετικέτα· καμία αλλαγή δεδομένων.
5. Rules: έλεγχος μόνο `deleted`, όχι `hidden`.
6. Scheduled με διαγραμμένη αναφορά → blocked, ζητείται διόρθωση· το reschedule δεν τη διορθώνει.
7. Journal scheduled create = `scheduledCreate`· προαιρετικό doc id για άμεσο/προγραμματισμένο create.
8. Οι μεταφορές εξαιρούνται από τον έλεγχο αναφορών.

## Έλεγχος

- `flutter analyze` → **No issues found** (0/0/0)
- `flutter test` → **837/837 passed** (+46)
- Rules emulator (`npm run test:rules`) → **141/141** (+10)
- Device test: POCO X3 ✅ (build 2.4.11+51)

## Περιορισμοί

- Για `edit` χωρίς αλλαγή αναφοράς, ο reconciler δεν διακρίνει αλλαγή μόνο ποσού — η επιβεβαίωση βασίζεται στις αναφορές (L43).
- Το `waitForPendingWrites` έχει όριο 10s· σε timeout/offline το journal μένει για επόμενη ευκαιρία.
- Δεν ακυρώνεται η εσωτερική ουρά του Firestore· ο έλεγχος γίνεται με rules + reconciliation.

## Αρχεία τεκμηρίωσης

- `DESIGN.md` §3.2, §4.1, §5.8, §5.9, §5.11, §5.17, §7.1, §7.2, §8.3, §11 (L43)
- `error_list.md`: E120/AUD-060/scheduled-create ✅ FIXED
- `oldsessions.md`, `oldsessions/106-e120-offline-reference-journal.md`

## Backups

`backups/2026-12-09-e120-v5/` — 17 αρχεία πριν τις αλλαγές.
