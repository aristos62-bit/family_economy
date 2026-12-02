# 74 — Έλεγχος συνέπειας τεκμηρίωσης

**Ημ/νία:** 2026-12-02 · **Session:** 64 · **Τύπος:** docs-only

## Σκοπός

Έλεγχος συνέπειας των `AGENTS.md`, `oldsessions.md`, `DESIGN.md`, `error_list.md` με τον πραγματικό κώδικα, τους κανόνες και τα tests. Καμία αλλαγή σε Dart, `firestore.rules` ή `pubspec.yaml`.

## Μετρήσεις

| Στοιχείο | Τιμή |
|---|---|
| Dart αρχεία `lib/` | 124 |
| Σελίδες (`*_page.dart`) | 32 |
| Oil module | 13 (`oil_page.dart` + 12) |
| Providers | 7 (6 με StreamSubscription) |
| Άμεσες κλήσεις Firestore | 69 σε 30 αρχεία (33 σε UI) |
| Αρχεία με `AppMessenger` | 25 που το καλούν (26 μαζί με τον presenter) |

## Διορθώσεις

- `oldsessions.md`: κεφάλαια 72→73, μεγαλύτερο κεφάλαιο 103→134 γρ., σύνολο γραμμών 3181→4401· «υπόλοιπα 26→25 audit findings».
- `error_list.md`: επόμενο στη σειρά AUD-006→AUD-014· κατάσταση 27 ανοιχτά (25 από τα 33 + R1/R3), 1 future, 6 διορθωμένα (+R2), 1 αποδεκτό· αφαίρεση «006e/006f» από το R1.
- `AGENTS.md`: αφαίρεση `error_list.md` από τη γραμμή «Tests, quality gates & device tests».
- `DESIGN.md`:
  - §3.1: 123→124 Dart αρχεία.
  - §3.2: προσθήκη 9 αρχείων — `deletion_guard_service`, `session_lock_service`, `deletion_guard_policy`, `app_lock_policy`, `biometric_settings_policy`, `budget_spent_sync_policy`, `chart_layout_prefs`, `account_password_dialog`, `lock_gate`.
  - §4.1/§4.3/§4.4/§5.9/§6.2: ευθυγράμμιση γραμμών `main.dart`/`app_start.dart` (π.χ. `prepareStartup` 62, `runApp` 196, `currentUser` 75, `SchemaService` 260, typed catch 230, `StartupErrorView` 360).
  - §5.6: `isPeriodReady` 136→161· §6.3: D4/D5/D6 γραμμές queries.
  - §7.1: explicit `categories/{categoryId}` + `subcategories/{subcategoryId}` αντί recursive wildcard.
  - §8.9: **μία** διαδρομή spent (E101).
  - §11: L4 μερική validation· αφαίρεση L12 (3 διαδρομές spent).
  - §5.12/§6.2: `dimensions_by_type` στο `settings/oil_tank`.

## Επιβεβαιώσεις χωρίς αλλαγή

- §5.5: 25 αρχεία **καλούν** `AppMessenger` (26 μαζί με τον presenter).
- §6.2: `oil_purchases` χωρίς `updated_at` — το edit γράφει μόνο `purchase_date`/`price_per_liter`/`liters`.
- §5.12: `oil/` = 12 αρχεία + `oil_page.dart` = 13.
- Υπόλοιπο `AGENTS.md`: κανένα stale finding.

## Εκκρεμότητα

- `docs/rules/firestore.rules.md:42` αναφέρει ακόμη `{allSubcollections=**}` — εκτός των τεσσάρων docs· χρειάζεται έγκριση για διόρθωση.

## Έλεγχοι

- Docs-only: δεν εκτελέστηκαν `flutter analyze`/`flutter test` (καμία αλλαγή κώδικα).
- Backups: `backups/2026-12-02-docs-audit/`.
