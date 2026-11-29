# 59 — P3: αφαίρεση νεκρής `getBudgetsByPeriodAndAccount`

> **Ημερομηνία:** 29/11/2026 · **Session:** 52 · **Έκδοση:** `2.3.19+26` (χωρίς version bump)
> **Σχετικά:** P3 · E101 (προηγούμενο κεφάλαιο)

## Πλαίσιο

Το E101 άφησε ανοιχτό το **P3** (ℹ️ INFO): η `getBudgetsByPeriodAndAccount` στο `budgets_provider.dart` είχε **0 σημεία κλήσης** σε `lib/` και `test/`. Ήταν απλό in-memory φίλτρο πάνω στο `budgets` (περίοδος + λογαριασμός), χωρίς Firestore.

Ο χρήστης ζήτησε να κλείσει το εύρημα. Επιλέχθηκε η **αφαίρεση** αντί για «WON'T FIX» — δεν υπάρχει σχέδιο χρήσης και το dead code μπερδεύει το API του provider.

## Έλεγχος πριν την αφαίρεση

| Έλεγχος | Αποτέλεσμα |
|---|---|
| Κλήσεις σε `lib/` | 0 (μόνο η δήλωση) |
| Κλήσεις σε `test/` | 0 |
| Αναφορές σε `DESIGN.md` | 0 |
| Εξαρτήσεις (imports/τύποι) | Καμία — χρησιμοποιεί μόνο `budgets`/`BudgetModel`, που χρησιμοποιούνται αλλού |
| Επίπτωση σε runtime | Καμία (μέθοδος χωρίς κλήση) |

## Αλλαγή

Αφαιρέθηκαν οι γραμμές 504–520 του `lib/providers/budgets_provider.dart`:

- το doc comment `/// Get budgets for specific period and account`
- ολόκληρο το σώμα της `getBudgetsByPeriodAndAccount` (φίλτρο `startDate`/`endDate`/`accountId`)

Καμία άλλη αλλαγή σε κώδικα, Firestore, rules ή queries.

## Quality gates

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze` | ✅ No issues found (0/0/0) |
| `flutter test` (πλήρες) | ✅ **409/409** |

Δεν χρειάστηκε build ή device test — μηδενική αλλαγή συμπεριφοράς.

## Τεκμηρίωση

| Αρχείο | Αλλαγή |
|---|---|
| `error_list.md` | P3 → ✅ FIXED 29/11/2026 (πίνακας + λεπτομέρειες) |
| `oldsessions.md` | νέα γραμμή κεφαλαίου 59 + ενημέρωση κατάστασης/μετρητών |
| `oldsessions/59-p3-dead-method.md` | αυτό το αρχείο |

## Backups

- `backups/2026-11-29-p3-dead-method/lib/providers/budgets_provider.dart`
- `backups/2026-11-29-p3-dead-method/error_list.md`
- `backups/2026-11-29-p3-dead-method/oldsessions.md`

## Σημειώσεις

- Καμία αλλαγή έκδοσης (`2.3.19+26` παραμένει).
- Με το P3 κλειστό, η λίστα εκκρεμοτήτων παραμένει **χωρίς ανοιχτό εύρημα**.
