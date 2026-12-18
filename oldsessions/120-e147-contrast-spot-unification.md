# 120 — E147: ενοποίηση contrast/χρωμάτων εκτός `presentation`

**Ημερομηνία:** 2026-12-18 · **Έκδοση:** 2.4.16+56 (χωρίς bump) · **Ευρήματα:** E147 ✅ FIXED

## Πλαίσιο

Το SPoT χρωμάτων/contrast του E144 κάλυψε μόνο το `lib/presentation`. Εκτός έμειναν hardcoded χρώματα και τοπικοί υπολογισμοί αντίθεσης: `OfflineAppBarChip`, `TagSelectorWidget` (`_contrastColor`), `MessagePolicy.foregroundFor`, και το startup fallback (`ErrorApp`/`StartupErrorView`). Ενιαία χρήση `ColorsUI` tokens/helpers, χωρίς αλλαγή `ui_tokens.dart`, δημόσιων APIs, κειμένων, διάταξης ή ροής.

## Αποφάσεις

- **D1=A:** `MessagePolicy.foregroundFor` κρατά σύμβαση pure black/white αλλά υπολογίζει με `ColorsUI.contrastRatio`· ισοπαλία (`>=`) → λευκό· tests μηνυμάτων αμετάβλητα.
- **D2=A:** `StartupErrorView`/`ErrorApp` με υπάρχοντα tokens/themes: `AppTheme.lightTheme`/`darkTheme` + `ThemeMode.system`, `Builder` μέσα στο `MaterialApp` για `Brightness`, αδιαφανές error-tinted φόντο (`Color.alphaBlend(getError(0.15), getBackground)`), τίτλος/μήνυμα `getTextPrimary`, χωρίς Provider/SharedPreferences.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/widgets/offline_appbar_chip.dart` | Φόντο `getOnPrimary`, border `getPrimary`, εικονίδιο `getWarning(brightness)` (≥3:1), κείμενο `getPrimary` (≥4.5:1). |
| `lib/core/widgets/tag_selector_widget.dart` | Αφαίρεση `_contrastColor`. Chips: αδιαφανές `Color.alphaBlend(tagColor @ 0.85/0.12, getSurface(brightness))` ως φόντο + `getAccessibleTextColor(blended)` για κείμενο/check. Palette: check `getAccessibleTextColor(color)`, δακτύλιος `getAccessibleTextColor(getSurface(brightness))` (≥3:1 έναντι surface). Preview: αδιαφανές blend @0.15 + `getAccessibleTextColor(blended)`. `Colors.transparent` και δυναμικά tag borders/shadows μένουν. |
| `lib/core/utils/message_policy.dart` | `foregroundFor` με `ColorsUI.contrastRatio` (pure black/white, tie → white). |
| `lib/core/widgets/startup_error_view.dart` | Icon/border/κουμπί `getError`/`getOnError`, τίτλος/μήνυμα/details `getTextPrimary`, κάρτα details `getSurface`· helper `_primaryButton(brightness)`. |
| `lib/main.dart` | `ErrorApp`: `theme`/`darkTheme`/`themeMode`, `Builder` + token-based `Scaffold` background. |

Καμία αλλαγή σε `ui_tokens.dart`, providers, Firestore, rules, schema ή έκδοση.

## Tests

- `test/unit/core/theme/ui_tokens_test.dart`: blended tag χρώματα σε light/dark ≥4.5:1.
- `test/unit/core/widgets/offline_appbar_chip_test.dart` (νέο): tokens/contrast light/dark + απόκρυψη online/uninitialized.
- `test/unit/core/widgets/tag_selector_widget_test.dart` (νέο): selected/unselected chips, palette check/ring, preview light/dark.
- `test/unit/core/widgets/startup_error_view_test.dart`: tokens light/dark.
- `test/widget_test.dart`: `ErrorApp` themes + light/dark background/foreground.

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1057/1057 → 1065/1065** (+8 νέα).
- `flutter build apk --debug` ✅ (και release build για εγκατάσταση στη συσκευή).
- Καμία αλλαγή έκδοσης (`2.4.16+56`).

## Backups

`backups/offline_appbar_chip.dart_20261218_e147.bak`, `backups/tag_selector_widget.dart_20261218_e147.bak`, `backups/message_policy.dart_20261218_e147.bak`, `backups/startup_error_view.dart_20261218_e147.bak`, `backups/main.dart_20261218_e147.bak`, `backups/ui_tokens_test.dart_20261218_e147.bak`, `backups/startup_error_view_test.dart_20261218_e147.bak`, `backups/widget_test.dart_20261218_e147.bak`, `backups/DESIGN.md_20261218_e147.bak`, `backups/error_list.md_20261218_e147.bak`, `backups/oldsessions.md_20261218_e147.bak`, `backups/120-e147-contrast-spot-unification.md_20261218_counts.bak`, `backups/oldsessions.md_20261218_counts.bak`.

## Εκκρεμότητες

- Κανένα ανοιχτό σημείο από το E147.
- Ανεξάρτητα ανοιχτά: AUD-045 (P3), AUD-048 (P4) και τα υπόλοιπα του `error_list.md`.

## Device test

Device test: POCO X3 ✅ (build 2.4.16+56)
