# 115 — E144: hardcoded χρώματα `lib/presentation` → `ColorsUI` tokens

**Ημερομηνία:** 2026-12-17 · **Έκδοση:** 2.4.16+56 (χωρίς bump) · **Εύρημα:** E144 ✅ FIXED

## Πλαίσιο

Καθαρισμός hardcoded χρωμάτων (`Colors.*` / `Color(0x…)`) στο `lib/presentation` με βάση την εγκεκριμένη τελική πρόταση (v4.1): ενιαία χρήση tokens/helpers του `lib/core/theme/ui_tokens.dart`, theme-aware contrast και διατήρηση στοχευμένων εξαιρέσεων. Καμία αλλαγή σε schema, `firestore.rules`, providers ή λογική δεδομένων.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `ui_tokens.dart` | Νέες named palettes `graf2ColorsLight/Dark`, `graf3ColorsLight/Dark`, `graf5ColorsLight/Dark` με ίδιες τιμές· υπάρχοντα tokens/getters αμετάβλητα, κανένας νέος getter. |
| `graf_2_page.dart`, `graf_3_page.dart`, `graf_5_page.dart` | Η `_pieColor` χρησιμοποιεί τα tokens· τα pie labels χρησιμοποιούν `ColorsUI.getAccessibleTextColor(color)`. |
| `view_option_page.dart` | Foreground → `getOnPrimary(brightness)`. |
| `category_type_selector_dialog.dart` | Λευκά icon/κείμενα → `context.cOnPrimary`. |
| `income_categories_page.dart`, `expense_categories_page.dart` | FAB icon → `getOnPrimary`· danger buttons → `getError`/`getOnError`. |
| `accounts_page.dart` | Danger foreground → `getOnError(brightness)`. |
| `calendar_page.dart` | Yellow → `getWarning`, blue → `getInfo`· badge foreground → `getOnSecondary`/`getOnPrimary`. |
| `options_page.dart` | Error icons/text/danger → `getError`· warning card → `getWarning`· avatar/header/spinner → `cOnPrimary`/`getOnPrimary`· dialog danger → `getError`/`getOnError`. |
| `database_cleanup_page.dart` | Warning card, danger rows/switches, dialogs/buttons, result partial/full → `getWarning`/`getError`/`getSuccess`/`getOnError`· disabled grey εξαίρεση διατηρήθηκε. |
| `stats3_page.dart` | Error banner → `getWarning`, green border → `getSuccess`, PDF button → `getError`· rows: `rowOverBudgetBg` (`getSuccess` @0.35 dark / @0.15 light), `rowNormalBg` (`cSurface`), `rowAltBg` (`cSurface` @0.7)· diff → `getIncomeColor`/`getExpenseColor`· shadows/Excel brand διατηρήθηκαν. |
| `stats4_budget_page.dart` | Spinner και selected text → `getOnPrimary`. |
| `change_password_page.dart`, `delete_account_page.dart` | Spinners/buttons → `getOnPrimary`/`getOnError`. |
| `oil_page.dart`, `purchase_card.dart`, `purchase_history.dart` | Error icon/spinners/buttons → semantic tokens. |
| `transaction_entry_page.dart`, `transactions_show_page.dart`, `scheduled_transactions_page.dart` | Type button icon → `getOnPrimary`· error buttons → `getError`/`getOnError`. |
| `transaction_edit_sheet.dart` | Foreground → `getOnPrimary(brightness)`. |
| `transaction_entry_details_step.dart` | Hex → semantic getters (`getIncomeColor`/`getExpenseColor`/`getTransferColor`/`getPrimary`/`getTextPrimary`/`getTextSecondary`)· schedule dialog foreground → `getOnPrimary(brightness)`. |
| `tags_management_page.dart` | Delete icon → `getOnError(brightness)`· αφαίρεση custom `_contrastColor`· check icon → `getAccessibleTextColor(color)`. |
| `tag_stats_page.dart` | Νέο enum `_SnackKind { error, warning, info }` και `_showSnack` με enum αντί `Color` (12 κλήσεις)· chip contrast: `chipBg = chipColor.withValues(alpha: 0.85)` και `onChip = ColorsUI.getAccessibleTextColor(Color.alphaBlend(chipBg, context.cSurface))`· disabled/shadow εξαιρέσεις διατηρήθηκαν. |

## Foreground & εξαιρέσεις

- **Foreground:** `getOnPrimary`/`getOnError`/`getOnSecondary` για σταθερές token surfaces· `getAccessibleTextColor` μόνο για δυναμικά χρώματα με τελικό αδιαφανές background (pie slices, tag/chip colors).
- **Εξαιρέσεις εκτός scope:** branding login/splash, `tank_visual`, grid/skeleton neutral greys (`graf_3/4/5/6`), shadows `black54`/`black45` (`stats_page`, `stats3`, `tag_stats`), disabled neutral greys/whites (`stats_page`, `tag_stats`, `database_cleanup`, `accounts`), PDF export/`PdfColors`, Excel brand `#217346` (`stats3`), tooltip λευκά (`graf_1`, `graf_4`, `graf_7`), `view_option` map/fallback, selected-tag border (`tags_management`), `Colors.transparent`.
- **Αποδεκτές ορατές αλλαγές:** semantic accents (`error`/`warning`/`info`/`success`) και contrast-corrected κείμενα/ετικέτες (pie labels, chip/tag contrast, calendar badge/tooltip) στο φωτεινό θέμα — οπτικός έλεγχος από τον χρήστη μετά το push.

## Quality gates

- `flutter analyze` ✅ **No issues found** (0 errors / 0 warnings / 0 info — διορθώθηκε unused `_SnackKind.info` branch).
- `flutter test` ✅ **1030/1030**.
- Τελικός έλεγχος: μόνο οι εγκεκριμένες εξαιρέσεις απομένουν σε `Colors.*`/`Color(0x…)` στο `lib/presentation`· `git diff --check` καθαρό.
- Καμία αλλαγή έκδοσης (`2.4.16+56`).

## Backups

`backups/*_20261217_colors.bak` για τα 26 τροποποιημένα αρχεία κώδικα + `error_list.md`, `oldsessions.md`, `DESIGN.md`. Κανένα credentials/secret σε backups ή repo.

## Εκκρεμότητες

- Οπτικός έλεγχος από τον χρήστη (light/dark) για τις ορατές αλλαγές — ειδικά stats3 rows, pie labels, chip/tag labels, calendar badge.
- Δεν εκτελέστηκε device test ή build σε αυτό το session.
