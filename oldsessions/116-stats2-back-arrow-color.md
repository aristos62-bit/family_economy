# 116 — E145: back arrow «Μέσοι Όροι Κατανάλωσης» → onPrimary

**Ημερομηνία:** 2026-12-17 · **Έκδοση:** 2.4.16+56 (χωρίς bump) · **Εύρημα:** E145 ✅ FIXED

## Πλαίσιο

Στη σελίδα «Μέσοι Όροι Κατανάλωσης» (`stats2_averages_page.dart`) το `AppBar` του `_buildAppBar` είχε `backgroundColor: ColorsUI.getPrimary(brightness)` και τίτλο/actions σε `getOnPrimary`, αλλά το `leading` back arrow δεν είχε χρώμα και το `AppBar` δεν όριζε `foregroundColor`/`iconTheme`. Έτσι το `IconButton` κληρονομούσε το `appBarTheme` (`foregroundColor`/`iconTheme`: `textPrimary`), με αποτέλεσμα λάθος contrast πάνω στο primary background:

- Light: `#1C1B1F` πάνω σε `#6750A4` αντί λευκού (`onPrimary`).
- Dark: `#E6E1E5` πάνω σε `#D0BCFF` αντί μαύρου (`onPrimary`).

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/presentation/screens/stats/stats2_averages_page.dart` | Στο `AppBar` του `_buildAppBar`: προσθήκη `foregroundColor: ColorsUI.getOnPrimary(brightness)` και `iconTheme: IconThemeData(color: ColorsUI.getOnPrimary(brightness))` (ίδιο pattern με το `stats4_budget_page.dart`). |

Καμία αλλαγή σε schema, `firestore.rules`, providers ή λογική δεδομένων. Η διόρθωση καλύπτει όλες τις καταστάσεις της σελίδας, καθώς χρησιμοποιούν την ίδια `_buildAppBar`.

## Quality gates

- `flutter analyze` ✅ **No issues found** (0 errors / 0 warnings / 0 info).
- `flutter test` ✅ **1030/1030**.
- `git diff --check` ✅ καθαρό.
- Καμία αλλαγή έκδοσης (`2.4.16+56`).

## Backups

`backups/stats2_averages_page_20261217_backarrow.bak`, `backups/error_list.md_20261217_backarrow.bak`, `backups/oldsessions.md_20261217_backarrow.bak`. Κανένα credentials/secret σε backups ή repo.

## Εκκρεμότητες

- Οπτικός έλεγχος από τον χρήστη (light/dark) στο back arrow της σελίδας «Μέσοι Όροι Κατανάλωσης».
- Δεν εκτελέστηκε device test ή build σε αυτό το session.
