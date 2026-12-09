# 105 — onboarding: «Χωρίς Υποκατηγορία» σε όλες τις κατηγορίες

**Ημερομηνία:** 09/12/2026 · **Έκδοση:** `2.4.10+50` (χωρίς version bump) · **Τύπος:** αλλαγή default δεδομένων

## Αλλαγή

Τα default δεδομένα του onboarding (`lib/core/data/onboarding_defaults.dart`) εναρμονίστηκαν ώστε **κάθε** προεπιλεγμένη κατηγορία — έσοδα και έξοδα — να έχει πραγματική πρώτη υποκατηγορία «Χωρίς Υποκατηγορία»:

- **Έσοδα (6/6):** προστέθηκε «Χωρίς Υποκατηγορία» σε Μισθούς, Συντάξεις, Επιχείρηση, Άλλα Έσοδα, Μετρητά και Επιδόματα.
- **Έξοδα (8/8):** η πρώτη υποκατηγορία μετονομάστηκε από «Χωρίς Κατηγορία» σε «Χωρίς Υποκατηγορία» σε Διατροφή, Στέγαση, Μεταφορές, Υγεία, Παιδιά, Διασκέδαση, Ένδυση και Οικιακά.
- Αφαιρέθηκαν οι υποκατηγορίες «Εργασία 2», «Έκτακτα», «Προκαταβολές» και «Crypto»· «Ενοίκια» → «Ενοίκιο».
- Τα πλήθη έμειναν ίδια: **6 + 8 κατηγορίες** και **24 + 71 = 95 υποκατηγορίες**.

### Ευθυγράμμιση policy

Το `SubcategoryPolicy.defaultNameForType(type)` αντικαταστάθηκε από τη σταθερά `defaultSubcategoryName = 'Χωρίς Υποκατηγορία'` (E122). Η ίδια ετικέτα χρησιμοποιείται πλέον παντού: νέα default υποκατηγορία custom κατηγορίας, κουμπί δημιουργίας στο edit sheet και default tile της εισαγωγής.

## Επίπτωση

- Αφορά νέους χρήστες (πρώτη εκτέλεση onboarding)· οι υπάρχουσες κατηγορίες και κινήσεις δεν αλλάζουν.
- Καμία migration: οι υπάρχουσες αποθηκευμένες «Χωρίς Κατηγορία» υποκατηγορίες μένουν ως έχουν· αλλάζει μόνο ό,τι δημιουργείται από εδώ και πέρα.
- Καμία αλλαγή σε `firestore.rules`, schema, indexes ή models.

## Έλεγχος

- `flutter analyze` → **No issues found** (0/0/0)
- `flutter test` → **791/791 passed**

## Αρχεία

- `lib/core/data/onboarding_defaults.dart`
- `lib/core/utils/subcategory_policy.dart`
- `lib/providers/categories_provider.dart`
- `lib/presentation/screens/transactions/widgets/transaction_edit_sheet.dart`
- `lib/presentation/screens/transactions/transaction_entry_details_step.dart`
- `test/unit/core/utils/subcategory_policy_test.dart`
- `oldsessions.md`, `error_list.md`
