# 128 — E151: ενιαίο κλειδί ομάδας προϋπολογισμών (IDs/ημερολογιακές ημέρες) & διαγραφή νεκρού `groupedBudgets`

**Ημερομηνία:** 2026-12-20 · **Έκδοση:** 2.4.24+64 · **Εύρημα:** E151 ✅ FIXED

## Πλαίσιο

Εξωτερικός έλεγχος P3: η λίστα Προϋπολογισμών ομαδοποιούσε με κλειδί εμφανιζόμενων ονομάτων (`budgetName|accountName|ISO start|ISO end` στο `budget_page._groupBudgets`), ενώ υπήρχε και νεκρός δεύτερος κανόνας (`BudgetsProvider.groupedBudgets`, χωρίς χρήση) και τρίτος στο `BudgetEditPolicy.groupActionMembers` (raw όνομα + `isAtSameMomentAs`). Συνέπειες: ορφανός λογαριασμός (accountId χωρίς εμφάνιση) ενωνόταν με «Όλοι» (accountId null), επώνυμο «Προϋπολογισμός» με ανώνυμο, και ίδια ημερολογιακή ημέρα με διαφορετική ώρα έσπαγε σε δύο ομάδες — με κίνδυνο οι ενέργειες ομάδας (επεξεργασία/διαγραφή/μετακίνηση) να μη συμφωνούν με την εμφανιζόμενη κάρτα.

## Αποφάσεις

- **Κλειδί:** `BudgetEditPolicy.groupKey(BudgetModel)` = όνομα (`name ?? ''`, null/κενό ίσο, χωρίς fallback «Προϋπολογισμός») + `accountId ?? ''` (`null` = όλοι, ξεχωριστό από ορφανό/άλλο ID) + `CalendarDatePolicy.dateOnly` ημερομηνίες έναρξης/λήξης (όχι ώρα ISO). Διαχωριστικό `\u0000` ώστε ονόματα με `|` να μη συγκρούονται.
- **Ένας κανόνας:** το ίδιο `groupKey` χρησιμοποιείται και στη λίστα (`budget_page._groupBudgets`) και στο `groupActionMembers`· έτσι οι ενέργειες ομάδας ταιριάζουν πάντα με την κάρτα.
- **Νεκρός getter:** διαγράφηκε το `BudgetsProvider.groupedBudgets` μετά από ρητή έγκριση του χρήστη.
- **Εμφάνιση ορφανού λογαριασμού:** δεν άλλαξε (μένει όπως πριν) — αλλάζει μόνο η ομαδοποίηση/διαχωρισμός του από «Όλοι».

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/budget_edit_policy.dart` | Νέο `BudgetEditPolicy.groupKey` (E151)· `groupActionMembers` συγκρίνει με `groupKey` αντί raw όνομα/`isAtSameMomentAs`. |
| `lib/presentation/screens/budget/budget_page.dart` | `_groupBudgets` κλειδώνει με `BudgetEditPolicy.groupKey(row.model)` αντί όνομα/όνομα λογαριασμού/ISO ώρα. |
| `lib/providers/budgets_provider.dart` | Διαγραφή νεκρού `groupedBudgets` getter (με ρητή έγκριση). |
| `test/unit/core/utils/budget_edit_policy_test.dart` | +3 tests (groupKey ημερολογιακές ημέρες/accountId/όνομα, null/κενό/επώνυμο «Προϋπολογισμός», `groupActionMembers` με κοινό κλειδί). |
| `test/unit/presentation/screens/budget/budget_page_test.dart` | +2 widget tests (ορφανός/«Όλοι»/ανώνυμο/επώνυμο σε ξεχωριστές κάρτες· ίδια ημερολογιακή ημέρα με διαφορετική ώρα → μία ομάδα) + επεκτάσεις helper `seedBudget`. |
| `DESIGN.md` | Έκδοση `2.4.24+64`, §3 ρόλος `budget_edit_policy.dart`, §8.9 E151. |
| `error_list.md` | E151 → ✅ FIXED (20/12/2026) + detail block + counts (`10 ανοιχτά` + E154). |
| `oldsessions.md` | Τρέχουσα κατάσταση, κεφ. 128, σύνοψη γραμμής. |
| `pubspec.yaml` | `2.4.23+63` → `2.4.24+64`. |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1261/1261** (από **1256/1256**, +5 tests).
- Χωρίς device test/build (καθαρή λογική ομαδοποίησης/UI grouping).

## Backups

- `backups/2026-12-20-e151-budget-grouping/` — 9 αρχεία πριν τις αλλαγές (κώδικας/tests/docs/pubspec).

## Εκκρεμότητες

- Ανοιχτά παραμένουν: **E154** (νέο εύρημα εκτός audit), **E128** (P3), **E111** (χωρίς προτεραιότητα), **AUD-006-R4** (Low) + τα λοιπά ανοιχτά audit — βλ. `error_list.md`.
