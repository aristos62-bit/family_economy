# 104 — stats4: περίοδος Μ.Ο., live υπολογισμός & αντικατάσταση budget

**Ημερομηνία:** 09/12/2026 · **Έκδοση:** `2.4.10+50` · **Τύπος:** PATCH (διόρθωση συμπεριφοράς + νέα ρύθμιση)

## Πρόβλημα

Η σελίδα «Στόχος Εξοικονόμησης» διάβαζε σε κάθε υπολογισμό **όλες** τις κινήσεις απευθείας
από το Firestore (`Source.serverAndCache`) και τις φιλτράριζε με δικό της αντίγραφο κανόνων.
Αποτέλεσμα:

- τα αποτελέσματα ήταν «παγωμένα» — δεν ακολουθούσαν αλλαγές κινήσεων/κατηγοριών όσο η
  σελίδα έμενε ανοιχτή·
- το φίλτρο εξόδων μπορούσε να διαφέρει από το Spent των Προϋπολογισμών (π.χ. έξοδο με
  κατηγορία εσόδου ή κίνηση χωρίς `transaction_type`)·
- ο μέσος όρος χρησιμοποιούσε πάντα όλο το ιστορικό, χωρίς επιλογή περιόδου·
- οι ημέρες υπολογίζονταν με `difference().inDays` (χωρίς +1 και ευαίσθητα στο DST) →
  μικρότερος παρονομαστής και υπερεκτίμηση ημερήσιου Μ.Ο.·
- κάθε «Αποθήκευση» δημιουργούσε **νέα** budgets με merge, χωρίς αντικατάσταση της ίδιας
  ομάδας → διπλότυπα μετά από επανάληψη·
- το «αποθηκεύτηκαν τοπικά» βασιζόταν σε timeout, όχι σε πραγματική offline κατάσταση.

## Διόρθωση

- Νέο καθαρό `core/utils/stats4_policy.dart`: `Stats4AverageWindowType`
  (allHistory/currentYear/custom), `loadRange`/`resolveWindow`, `inclusiveDays` σε UTC,
  `suggested` με στρογγυλοποίηση λεπτών, `replaceableUuids` (ίδιο όνομα/εύρος/όλοι οι
  λογαριασμοί), `historyFloor`, `shortWindowDays = 7`.
- Το «Τρέχον Έτος» ξεκινά από το πρώτο έξοδο του έτους (όχι 1/1) ώστε οι ημέρες χωρίς
  δεδομένα να μη ρίχνουν τον Μ.Ο.· η «Προσαρμογή» δέχεται έγκυρο εύρος έως σήμερα.
- `TransactionModel.isExpenseMovement` (`!isTransfer && type != 'transfer' && type != 'income'`)
  — ένας κανόνας για stats4 και `BudgetsProvider.calculateSpentAmountsFromCache`.
- Η σελίδα χρησιμοποιεί πλέον `TransactionsProvider` (lease `STATS4_PAGE` από E118) +
  `CategoriesProvider`, χωρίς δικό της Firestore query. `_CalcInput`/`_CalcOutcome` +
  listeners: επανυπολογισμός όσο τα αποτελέσματα είναι ορατά, ακύρωση αν αλλάξουν οι
  παράμετροι στη φόρτωση, αναμονή `isPeriodReady`.
- Νέα ενότητα UI «Περίοδος Υπολογισμού Μέσων Όρων»: «Όλο το Ιστορικό» (προεπιλογή),
  «Τρέχον Έτος», «Προσαρμογή» με date pickers έως σήμερα· η σύνοψη δείχνει
  «Περίοδος Μ.Ο.: … (N ημέρες)» και σημείωση όταν N < 7.
- Αποθήκευση: snapshot αποτελεσμάτων, έλεγχος `budgetsP.isLoading`, προειδοποίηση όταν
  υπάρχει ήδη η ίδια ομάδα (πόσες εγγραφές θα αντικατασταθούν), μία κλήση
  `saveBudgetBatch` με `createUuids` + `deleteUuids` (αντικατάσταση στο ίδιο batch,
  SEC-007), offline μήνυμα μόνο με `ConnectivityService.isConfirmedOffline`.
- `options_page.dart`: το stats4 scope χρησιμοποιεί το **ίδιο** `BudgetsProvider` instance
  με τη σελίδα Προϋπολογισμών (`.value`) → οι νέοι budgets εμφανίζονται αμέσως.

Καμία αλλαγή σε `firestore.rules`, indexes, schema ή μοντέλα (μόνο νέος getter).

## Tests

- `test/unit/core/utils/stats4_policy_test.dart`: 23 νέα tests (ημέρες/DST, windows,
  custom validation, στρογγυλοποίηση, replaceable UUIDs).
- Σύνολο: **791/791**.

## Quality gates

- `flutter analyze` → **No issues found** (0/0/0)
- `flutter test` → **791/791 passed**
- `flutter build apk --debug` → ✅ (`2.4.10+50`)
- Device test: POCO X3 ✅ (build 2.4.10+50)

## Αρχεία

- `lib/core/utils/stats4_policy.dart` (νέο)
- `test/unit/core/utils/stats4_policy_test.dart` (νέο)
- `lib/presentation/screens/stats/stats4_budget_page.dart`
- `lib/presentation/screens/options/options_page.dart`
- `lib/providers/transactions_provider.dart`
- `lib/providers/budgets_provider.dart`
- `pubspec.yaml` (2.4.10+50)
- `error_list.md`, `oldsessions.md`

Backups: `backups/2026-12-09-stats4/`
