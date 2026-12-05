# 87 — AUD-023: φρέσκος έλεγχος υπολοίπου πριν από create/edit

**Ημερομηνία:** 2026-12-05 · **Έκδοση:** `2.3.27+34` · **Εύρημα:** AUD-023 (SEC-023, Low) → ✅ FIXED

## Απόφαση

Ο έλεγχος «επαρκεί το υπόλοιπο;» δεν διαβάζει πλέον το `AccountsProvider`
(stream/cache), αλλά κάνει **φρέσκια ανάγνωση του λογαριασμού** λίγο πριν το
batch. Ισχύουν οι αποφάσεις του χρήστη:

| # | Απόφαση |
|---|---|
| 1Α | Offline/cache/timeout → η κίνηση **επιτρέπεται** και το κενό τεκμηριώνεται |
| 2Α | Ξεχωριστή μέθοδος στο service· καμία αλλαγή στο `WriteOutcome` |
| 3Α | Έλεγχος και στην επεξεργασία, με κανόνα «νέο υπόλοιπο ≥ 0» |
| 4Α | Κανένας κανόνας `current_balance >= 0` στη Firestore τώρα· residual L41 |

## Αλλαγές

| Αρχείο | Τι άλλαξε |
|---|---|
| `core/utils/account_balance.dart` | Νέοι καθαροί κανόνες `blocksNewDebit` (κάλυψη νέας χρέωσης) και `blocksEdit` (νέο υπόλοιπο ≥ 0 σε cents) |
| `core/services/transactions_actions_service.dart` | Νέο `BalanceCheckResult` (`ok`/`insufficient`/`unavailable`) + `checkBalanceBeforeWrite`: serverAndCache ανάγνωση, όριο 5″, κανένα exception προς την οθόνη· income → ok χωρίς ανάγνωση· expense/transfer → source· edit → κάθε λογαριασμός που χρεώνεται (ίδιος, νέος, peer μεταφοράς) |
| `transaction_entry_details_step.dart` | Αφαιρέθηκαν οι δύο έλεγχοι από το cache· μία κλήση πριν το `create` (καλύπτει και το «Άμεση» σε μελλοντική ημερομηνία) |
| `transactions_show_page.dart` | Έλεγχος πριν το `edit`· σε `insufficient` σταματά πριν το optimistic update |
| `test/unit/core/utils/account_balance_test.dart` | 13 νέα cases: ακριβές/ένα cent, float dust, αύξηση/μείωση εξόδου, έσοδο, μετακίνηση εσόδου, peer μεταφοράς, μηδέν |

**Τι δεν άλλαξε:** `WriteOutcome`/`awaitWriteOutcome`, `AccountsProvider`,
`ScheduledTransactionsService`, E20, επαναφορά/αρχειοθέτηση/διαγραφή
λογαριασμού, διαγραφή κίνησης, Firestore rules/schema, prefs, routes, κείμενα.

## Συμπεριφορά

- Νέα έξοδος/μεταφορά: ελέγχεται ο λογαριασμός προέλευσης· ο target μιας
  μεταφοράς πιστώνεται, άρα δεν ελέγχεται.
- Επεξεργασία ίδιου λογαριασμού: ελέγχεται το τελικό υπόλοιπο μετά το delta.
- Μετακίνηση σε άλλο λογαριασμό: ελέγχεται ο **νέος** λογαριασμός με το πλήρες
  νέο ποσό· για μετακίνηση **εσόδου** ελέγχεται και ο παλιός, γιατί αφαιρείται
  το έσοδο από αυτόν.
- Μεταφορά: ελέγχεται το σκέλος που χρεώνεται — το επεξεργαζόμενο ή, όταν αυτό
  πιστώνεται, το peer (μέσω `transfer_peer_uuid` ή query στο `transfer_group_id`).
- Μείωση χρέωσης/αύξηση πίστωσης: δεν ρίχνει το υπόλοιπο → `ok` χωρίς ανάγνωση.
- Έσοδο: `ok` χωρίς ανάγνωση.
- Cache/timeout/σφάλμα/διαγραμμένος λογαριασμός: `unavailable` → η ροή
  συνεχίζει (απόφαση 1Α)· μία γραμμή `DebugConfig.print` χωρίς ποσά/IDs.

## Tests

- `flutter analyze` **0/0/0**.
- `flutter test` **608/608** (13 νέα).

## Ρίσκα / σημειώσεις

- Το παράθυρο read→write παραμένει: κίνηση άλλης συσκευής ανάμεσα στην
  ανάγνωση και το commit μπορεί να δώσει αρνητικό υπόλοιπο → **L41**.
- Offline/cache → `unavailable` → επιτρέπεται· Web memory-only cache.
- Στη μεταφορά το peer διαβάζεται με φρέσκια ανάγνωση· cache/timeout/ελλιπές
  `transfer_peer_uuid` → `unavailable` → επιτρέπεται.
- Η μετακίνηση εσόδου ελέγχει και τον παλιό λογαριασμό· η πίστωση εξόδου στον
  παλιό δεν χρειάζεται ανάγνωση.

## Τεκμηρίωση

`DESIGN.md` §5.3 (pre-check), §5.4 (read-only έλεγχος), §11 L41, version.
`error_list.md` AUD-023 → FIXED. `oldsessions.md` + κεφάλαιο 87.

## Device test

Device test: POCO X3 ✅ (build 2.3.27+34)
