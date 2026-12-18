# 121 — E148: Εξαιρέσεις στον «Στόχο Εξοικονόμησης» (stats4) & κοινό `ReportSelection`

**Ημερομηνία:** 2026-12-18 · **Έκδοση:** 2.4.17+57 · **Εύρημα:** E148 ✅ FIXED

## Πλαίσιο

Στον «Στόχο Εξοικονόμησης» (stats4) ο χρήστης ζήτησε να μπορεί να επιλέγει λογαριασμούς,
κατηγορίες και υποκατηγορίες που **εξαιρούνται** τόσο από τον μέσο όρο όσο και από την
πρόταση εξοικονόμησης (π.χ. μη ελαστικά κόστη όπως ενοίκιο), με checkboxes σαν αυτά της
`stats_page` πριν από τους υπολογισμούς. Η επιλογή έγινε με ενιαίο καθαρό μοντέλο, ώστε οι
δύο σελίδες να μοιράζονται τους ίδιους κανόνες συγχρονισμού, φίλτρων και validation.

## Αποφάσεις

- **Επιλογή:** τσεκαρισμένο = συμμετέχει στον υπολογισμό· αρχικά όλα επιλεγμένα (stats4)·
  λογαριασμοί = ενεργοί + αρχειοθετημένοι· κατηγορίες = μόνο εξόδων· υποχρεωτικά ≥1
  λογαριασμός και ≥1 κατηγορία/υποκατηγορία· νέος λογαριασμός/κατηγορία επιλεγμένος,
  νέα υποκατηγορία `followCategory` (stats4) / `wasFullySelected` (stats_page, AUD-060).
- **Φιλτράρισμα:** πριν από `firstExpense`/`resolveWindow` με
  `MovementSumPolicy.optionsFor(MovementSurface.stats4, ...)` (eligible + windowOptions),
  ώστε να επηρεάζονται Μ.Ο., πρόταση, εμφάνιση, αποθήκευση και εξαγωγές.
- **Συνέπεια/ασφάλεια:** snapshot επιλογής + σημειώσεων εξαιρέσεων στο `_CalcInput` και
  signature στο `_inputSignature()`· ακύρωση ορατών/εκκρεμών αποτελεσμάτων σε αλλαγή
  επιλογής· loading guard πριν το validation όσο φορτώνουν οι κατάλογοι.
- **Σημειώσεις:** `Εξαιρούνται: …` (`Stats4Policy.exclusionsLabel`, max 3 με `+N ακόμη`) σε
  αποτελέσματα και διάλογο αποθήκευσης· max 10 σε Excel/PDF· ρητή προειδοποίηση στον
  διάλογο ότι παλιοί προϋπολογισμοί εξαιρούμενων κατηγοριών διαγράφονται και δεν
  επανέρχονται.
- **Έκδοση:** MINOR + BUILD (`2.4.17+57`) επειδή πρόκειται για νέα λειτουργία (DESIGN §1.5.3).

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/report_selection.dart` (νέο) | Καθαρό Dart: `ReportSelection` (accounts/categories/subcategories maps, `syncAccounts`/`syncCategories`/`syncSubcategories`, cascade/selection setters, `hasAny*Selection`, `filterSets` με collapse πλήρους επιλογής + E114/AUD-060 χωρίς υποκατηγορία/ορφανά, deterministic `signature()`/`copy()`, `exclusionLabels()` με πρόθεμα `Λογαριασμός:`, `Κατηγορία:`, `Κατηγορία › Υποκατηγορία`) και `ReportFilterSets`/`NewSubcategoryDefault`. |
| `lib/core/utils/stats4_policy.dart` | Νέο `Stats4Policy.exclusionsLabel(labels, max: 3)` με `+N ακόμη`. |
| `lib/presentation/screens/stats/stats4_budget_page.dart` | Checkboxes λογαριασμών/κατηγοριών/υποκατηγοριών, `_syncSelection`, validation/loading guard, snapshot `ReportSelection` + σημειώσεων στο `_CalcInput`, signature/ακύρωση/live recompute, φίλτρα SPoT σε eligible + windowOptions, σημειώσεις σε αποτελέσματα/διάλογο/Excel/PDF, προειδοποίηση αντικατάστασης για εξαιρούμενες κατηγορίες, `Material(transparency)` γύρω από τα `CheckboxListTile`. |
| `lib/presentation/screens/stats/stats_page.dart` | Refactor στα ίδια `ReportSelection`/`filterSets`· διατήρηση `defaultSelected: false` και AUD-060 `wasFullySelected` για νέες υποκατηγορίες. |
| `lib/presentation/screens/options/options_page.dart` | Η διαδρομή stats4 παρέχει το υπάρχον `AccountsProvider` μέσω `.value(context.read<AccountsProvider>())`. |
| `test/unit/core/utils/report_selection_test.dart` (νέο) | Tests sync/defaults/followCategory/wasFullySelected, toggles, validation, filterSets/collapse, signature+snapshot, exclusion labels. |
| `test/unit/core/utils/stats4_policy_test.dart` | Tests `exclusionsLabel` (κενό, όριο, `+N ακόμη`, καθαρισμός κενών). |
| `test/unit/presentation/screens/stats/stats4_budget_page_test.dart` | Fake `AccountsProvider`, E148 widget tests: επιλογές/εξαιρέσεις, σημειώσεις, όχι budgets εξαιρεθέντων, loading guard, validation. |

## Tests

- `flutter analyze` ✅ **No issues found** (0 errors / 0 warnings / 0 info).
- `flutter test` ✅ **1091/1091** (από **1065/1065**, +26 νέα tests).
- Ενημερώθηκαν docs: `DESIGN.md` (§1.1/§1.5.2/§3.2/§5.19/§8.9), `error_list.md`,
  `oldsessions.md`, `README.md`.
- Device test: POCO X3 ✅ (build 2.4.17+57).

## Backups

- `backups/2026-12-18-e148-report-selection/` — πριν τις αλλαγές κώδικα/tests/docs
  (`DESIGN.md`, `error_list.md`, `oldsessions.md`, `options_page.dart`, `pubspec.yaml`,
  `stats4_budget_page.dart`, `stats4_budget_page_test.dart`, `stats4_policy.dart`,
  `stats4_policy_test.dart`, `stats_page.dart`).
- `backups/2026-12-18-e148-docs/` — πριν τις ενημερώσεις docs/έκδοσης (`DESIGN.md`,
  `error_list.md`, `oldsessions.md`, `README.md`, `pubspec.yaml`).

## Εκκρεμότητες

- Κανένα ανοιχτό σημείο από το E148.
- Ανεξάρτητα ανοιχτά: AUD-045 (P3), AUD-048 (P4) και τα υπόλοιπα του `error_list.md`.
