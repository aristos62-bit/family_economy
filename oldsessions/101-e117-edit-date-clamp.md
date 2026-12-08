# 101 — E117: όριο σημερινής ημέρας στην επεξεργασία κίνησης

**Ημερομηνία:** 08/12/2026
**Έκδοση:** 2.4.7+47
**Εύρημα:** E117 — ✅ FIXED (Βήμα 2 του E116)

## Πρόβλημα

Στο `transaction_edit_sheet.dart` ο επιλογέας ημερομηνίας έφτανε έως το
2100. Μια εκτελεσμένη κίνηση μπορούσε να μεταφερθεί στο μέλλον, με
αποτέλεσμα το ίδιο είδος ασυμφωνίας με το E116: τα υπόλοιπα αλλάζουν
τώρα, ενώ η κίνηση εμφανίζεται σε μελλοντική ημερομηνία.

## Απόφαση

- `lastDate` = **σήμερα** (όχι 2100).
- Για παλιές κινήσεις που έχουν ήδη μελλοντική ημερομηνία, το
  `initialDate` περιορίζεται στο σήμερα **μόνο για τον επιλογέα**, ώστε
  να μην αποτύχει ο ισχυρισμός `initialDate <= lastDate`.
- Η κίνηση δεν αλλάζει αν ο χρήστης δεν ανοίξει/αλλάξει την ημερομηνία —
  οι υπάρχουσες μελλοντικές εγγραφές μένουν ως έχουν.
- Οι εκκρεμείς προγραμματισμένες κινήσεις δεν επεξεργάζονται από το
  sheet, άρα δεν επηρεάζονται.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/presentation/screens/transactions/widgets/transaction_edit_sheet.dart` | `lastDate: today`· `initialDate` με clamp στο σήμερα για μελλοντικές παλιές κινήσεις |
| `pubspec.yaml` | `2.4.6+46` → `2.4.7+47` |
| `DESIGN.md` | Έκδοση |
| `error_list.md` | E117 → ✅ FIXED |
| `oldsessions.md` | Νέο κεφάλαιο 101· ενημέρωση κεφαλαίου 100 |

Δεν άλλαξαν providers, `firestore.rules`, schema ή άλλες σελίδες.

## Έλεγχοι

- `flutter analyze` → **No issues found**
- `flutter test` → **755/755 passed**
- `flutter build apk --debug` → ✅ (2.4.7+47)

## Αρχεία

- `lib/presentation/screens/transactions/widgets/transaction_edit_sheet.dart`
- `pubspec.yaml` (2.4.7+47)
- `DESIGN.md` (version)
- `error_list.md` (E117)
- `oldsessions.md` (νέο κεφάλαιο)
- Backups: `backups/2026-12-08-e117/`

- Device test: POCO X3 ✅ (build 2.4.7+47)
