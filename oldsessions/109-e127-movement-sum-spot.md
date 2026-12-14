# 109 — E127: ένα σημείο αλήθειας για κάθε άθροισμα κίνησης

**Ημερομηνία:** 2026-12-14 · **Έκδοση:** 2.4.13+53 · **Εύρημα:** E127 (P2) → ✅ FIXED

## Στόχος

Ένα και μόνο σημείο αλήθειας (SPoT) για τους δύο ορισμούς που απέκλιναν: «τι είδους είναι η κίνηση» και «πόσο αθροίζει». Πριν, κάθε σελίδα είχε δικό της φίλτρο/άθροισμα (τύπος κατηγορίας, `transactionType`, πρόσημο, `abs()`, `net`) — έτσι τα σύνολα μπορούσαν να δείχνουν διαφορετικά νούμερα για τις ίδιες κινήσεις (βλ. E127: 80/100/120 €).

## Τι άλλαξε

| Στοιχείο | Αλλαγή |
|---|---|
| `core/utils/movement_sum_policy.dart` | **Νέο** (καθαρό Dart, 0 Firebase/I-O): `Movement` contract, `kindOf` (transfer → doc `transaction_type` → πρόσημο), `counts` (ένας κανόνας ένταξης), `filter`, `sum`, `byCategory`, `bySubcategory`, `byMonthOfYear`, `byDay`, `MovementTotal`· όλα τα ποσά σε **cents** με μία στρογγυλοποίηση |
| `MovementSurface` | Μητρώο **16** επιφανειών με σταθερές (`futureMode`, `kinds`, net/gross, `catalogRestricted`, `positiveOnly`) — τα call sites δεν αποφασίζουν |
| `TransactionModel` | `implements Movement`· νέο `rawType` (ακατέργαστο `transaction_type`, nullable) |
| 14 σημεία αθροίσματος | graf_1/2/3/5/6, stats report, tag stats, stats2/3/4, budgets, monthly trend, ημερολόγιο, input budget → `MovementSumPolicy`· αφαιρέθηκαν οι τοπικοί υπολογισμοί |
| `graf_6` | Καταργήθηκε το δικό του Firestore query + `StreamBuilder`: διαβάζει την ίδια περίοδο του `TransactionsProvider`, φιλτράρει **πριν** το όριο, εμφανίζει έως **100** γραμμές + «Εμφανίζονται 100 από N»· είδος/ετικέτες από το policy |
| `TransactionsProvider` | Αφαιρέθηκαν (με έγκριση χρήστη): `getFilteredTransactionsForPeriod`, `getIncomeTransactions`, `getExpenseTransactions`, `groupByCategory`, `groupBySubcategory` + τα `movementType`/`categoryTypeOf`. `getTotalIncome/getTotalExpense` μένουν ως wrapper του policy |
| `stats2` / reports | Τα ανά κατηγορία/υποκατηγορία σύνολα και τα σύνολα αναφοράς περνούν από `byCategory`/`bySubcategory`/`sumAmounts` |

## Συνέπειες που δηλώθηκαν

- Το είδος κρίνεται πλέον από το doc. Σε doc με ασυνεπή τύπο/πρόσημο/κατηγορία, τα σύνολα **συγκλίνουν** στο doc type (πριν απέκλιναν).
- Το `graf_1` (και όλες οι `catalogRestricted` επιφάνειες) μετρά μόνο κινήσεις με κατηγορία στον **ορατό** κατάλογο — ίδια συμπεριφορά με πριν, καταγράφηκε ως **E128** (P3, 2/77 ενεργές κινήσεις στο demo).
- `graf_6`: το φίλτρο chip εφαρμόζεται πριν το όριο και η λίστα/summary προέρχονται πλέον από την cache του provider (όχι από δικό του query)· σφάλμα listener δεν κρύβει δεδομένα που υπάρχουν ήδη.
- `rawType = null` (doc χωρίς πεδίο) → είδος από πρόσημο. Μέτρηση πριν την αλλαγή: **0** ενεργά docs χωρίς `transaction_type`.

## Tests

- `movement_sum_policy_test.dart` — κανόνας είδους/ένταξης + AUD-059 (μεταφέρθηκε από τον provider).
- `movement_sum_parity_test.dart` — παλιά vs νέα με **δηλωμένες** διαφορές (doc-type vs category, sign guard, όριο 99/100 κ.λπ.).
- `movement_sum_guard_test.dart` — κάθε επιφάνεια έχει spec & χρήση, καμία τοπική άθροιση `+= x.amount`, ο provider δεν ξαναπέκτησε διπλά φίλτρα.
- `graf_6_page_test.dart` — όριο 100 με ένδειξη, είδος από το doc, empty state.

`flutter analyze` ✅ No issues found · `flutter test` ✅ **929/929** · `flutter build apk --release` ✅ · Device test: POCO X3 ✅ (build 2.4.13+53).
