# 142 — E172: παράλειψη τοπικών ειδοποιήσεων σε Windows & μόνιμη ενημέρωση

**Ημερομηνία:** 2026-12-24 · **Έκδοση:** 2.4.32+72 (χωρίς bump) · **Ευρήματα:** E172 ✅ FIXED

## Πλαίσιο

- **Windows desktop:** Μελλοντική υπενθύμιση εμφάνιζε «Η υπενθύμιση αποθηκεύτηκε, αλλά δεν προγραμματίστηκε ειδοποίηση. Ελέγξτε τις άδειες ειδοποιήσεων.»· το `flutter_local_notifications` δεν υποστηρίζει Windows και το `hasPermissions()` επιστρέφει `true` → ψευδές `localScheduleFailed` (E172).
- Στο Web ίσχυε ήδη `if (kIsWeb) return false;` (κεφ. 141). Απόφαση χρήστη: ίδιο guard και στα Windows + σαφές μόνιμο μήνυμα στον διάλογο ημέρας (Web/Windows), σε δύο βήματα.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/providers/notifications_provider.dart` | `_scheduleLocalBestEffort`: `if (kIsWeb \|\| defaultTargetPlatform == TargetPlatform.windows) return false;` με ενημερωμένο σχόλιο (E171 follow-up / E172) — καμία κλήση service, `localScheduleFailed: false`· `_cancelLocalBestEffort`/startup reschedule αμετάβλητα. |
| `lib/presentation/screens/calendar/calendar_page.dart` | Import `defaultTargetPlatform, kIsWeb, TargetPlatform`· στον `_DayDetailsDialog`, μετά το κουμπί «Υπενθυμίσεις», μόνιμη διακριτική γραμμή σε Web/Windows (εκτός `_notice`, δεν σβήνει): `Icons.notifications_off_outlined` (`ExcludeSemantics`), κείμενο «Σε αυτή τη συσκευή δεν εμφανίζονται ειδοποιήσεις.», `ColorsUI.getTextSecondary`/`TypographyUI.bodySmall`. |
| `test/unit/providers/notifications_provider_test.dart` | Fake `hasPermissionsCalls` + `debugDefaultTargetPlatformOverride = TargetPlatform.windows` (reset σε `tearDown`)· 2 νέα tests: confirmed create → `localScheduleFailed: false`/0 κλήσεις service/αποθήκευση doc· offline timeout → `WriteOutcome.queued`/`localScheduleFailed: false`/0 κλήσεις service. |
| `DESIGN.md` | §5.2 `NotificationsProvider` + §5.10 πίνακας: guard Web/Windows, μόνιμη γραμμή διαλόγου ημέρας, ροή E171. |
| `README.md` | Ειδοποιήσεις: τοπικές ειδοποιήσεις σε Android· σε Windows/Web υπενθυμίσεις μέσα στην εφαρμογή χωρίς ειδοποιήσεις. |
| `error_list.md` | E172 → ✅ FIXED· ανοιχτά 10 → 9. |
| `oldsessions.md` | Κεφάλαιο 142 + «Τρέχουσα κατάσταση» / σύνολα. |

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test` → **1375/1375** (+2 tests).
- Windows desktop (`flutter run -d windows`, debug): ο διάλογος ημέρας εμφανίζει τη μόνιμη γραμμή «Σε αυτή τη συσκευή δεν εμφανίζονται ειδοποιήσεις.» (dark mode, υπενθυμίσεις μόνο προβολής) ✅.
- Web (Chrome) / Android: καμία αλλαγή σε ροή/δεδομένα πέραν του guard (Web ήδη χωρίς τοπικό προγραμματισμό· Android αμετάβλητο).
- Καμία αλλαγή σε schema/rules/πακέτα/αρχιτεκτονική.

## Backups

- `backups/2026-12-24-e172-windows-notifications/` — `notifications_provider.dart`, `notifications_provider_test.dart`, `calendar_page.dart`, `error_list.md`, `oldsessions.md`, `DESIGN.md`, `README.md` (πριν τα edits).
