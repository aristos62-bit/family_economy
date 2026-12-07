# 96 — E112: inline validation στο edit sheet

**Ημερομηνία:** 07/12/2026
**Έκδοση:** 2.4.2+42
**Εύρημα:** E112 — ✅ FIXED

## Πρόβλημα

Στο `transaction_edit_sheet` (full-height `showModalBottomSheet`) τα μηνύματα
ελέγχου εμφανίζονταν με `AppMessenger.error`, δηλαδή σε SnackBar του root
`ScaffoldMessenger`. Το SnackBar έμπαινε **πίσω** από το sheet, οπότε ο χρήστης
πατούσε «Αποθήκευση» και φαινόταν ότι δεν γινόταν τίποτα. Το ίδιο συνέβαινε και
με το σφάλμα ποσού και με την αποτυχία δημιουργίας default υποκατηγορίας.

## Λύση

Όλα τα μηνύματα του sheet έγιναν inline, μέσα στο ίδιο το sheet:

- `_amountError`, `_categoryError`, `_subcategoryError` + getter `_formError`.
- `CustomCurrencyField.externalErrorText: _amountError`.
- `DropdownButtonFormField` κατηγορίας/υποκατηγορίας με `errorText` στο
  `InputDecoration`.
- Ορατό banner ακριβώς πάνω από το «Αποθήκευση» με το πρώτο σφάλμα, ώστε το
  μήνυμα να φαίνεται ακόμη κι αν το πεδίο έχει βγει από το viewport λόγω scroll.
- `Semantics(liveRegion: true)` στο banner για screen readers.
- Καθαρισμός του σχετικού σφάλματος μόλις ο χρήστης αλλάξει ποσό/κατηγορία/
  υποκατηγορία.
- Η αποτυχία `ensureDefaultSubcategory` εμφανίζεται πλέον στο `_subcategoryError`
  αντί σε SnackBar.
- Αφαιρέθηκε το `AppMessenger` import από το sheet· καμία αλλαγή σε
  providers, μοντέλα, `firestore.rules` ή schema.

## Γιατί όχι άλλες λύσεις

- Τοπικό `ScaffoldMessenger` + `Scaffold` μέσα στο bottom sheet θα άλλαζε το
  layout/ύψος του sheet και θα έφερνε το SnackBar πάνω από πεδία.
- `AlertDialog` θα ήταν ορατό, αλλά θα πρόσθετε modal-on-modal και επιπλέον
  κλικ για κάθε validation error.

## Έλεγχοι

- `flutter analyze` → **No issues found**
- `flutter test` → **728/728 passed**
- `flutter build apk --debug` → ✅
- Device test: Pixel 9 emulator ✅ (build 2.4.2+42)

Στο device test ελέγχθηκαν:

1. Παλιά κίνηση 1.000,00 € με `subcategory_id = null`: «Αποθήκευση» χωρίς
   υποκατηγορία → inline «Παρακαλώ επιλέξτε υποκατηγορία» στο πεδίο **και** στο
   banner πάνω από το κουμπί· το sheet έμεινε ανοιχτό.
2. Επιλογή «Ενοίκια» → το σφάλμα καθάρισε και το κουμπί επανήλθε.
3. Κενό ποσό → inline «Συμπληρώστε ένα ποσό.» στο πεδίο και στο banner.
4. Κλείσιμο χωρίς αποθήκευση → η κίνηση έμεινε ανέπαφη («Άλλα Έσοδα» 1.000,00 €).

## Αρχεία

- `lib/presentation/screens/transactions/widgets/transaction_edit_sheet.dart`
- `pubspec.yaml` (2.4.2+42)
- `DESIGN.md` (version)
- `error_list.md` (E112 → FIXED)
- `oldsessions.md` (νέο κεφάλαιο)
