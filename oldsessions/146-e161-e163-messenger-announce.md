# 146 - E161/E163: μία πηγή ανακοίνωσης & state-scoped messenger key

**Ημερομηνία:** 2026-12-26 · **Έκδοση:** 2.4.36+76 (bump) · **Ευρήματα:** E161, E163 → FIXED

## Πρόβλημα

- **E161:** στο `accounts_page.dart` μετά από κάθε `_showSuccessSnack`/`_showErrorSnack` (που καλεί `AppMessenger`) ακολουθούσαν 12 επιπλέον `AccessibilityService.announceSuccess/announceError`. Το `AppMessenger.show` (E111) κάνει ήδη `announceLiveRegion` → δεύτερη πηγή ανακοίνωσης/ασυνέπεια (στα 3 σφάλματα το TalkBack έλεγε «Σφάλμα: Σφάλμα …» με διαφορετικό κείμενο από το SnackBar).
- **E163:** το `GlobalKey<ScaffoldMessengerState>` του `transactions_show_page.dart` ήταν top-level — δύο ταυτόχρονα mounted instances θα συγκρούονταν και μοιράζονταν ουρά SnackBar.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/presentation/screens/accounts/accounts_page.dart` | Αφαίρεση των 12 επιπλέον `announceSuccess`/`announceError` (το `AppMessenger` ανακοινώνει ήδη)· 3 μηνύματα σφάλματος ενοποιήθηκαν σε «Σφάλμα διαγραφής/αρχειοθέτησης/επαναφοράς λογαριασμού» (ίδιο ορατό & TalkBack). Μένουν 6 `announcePolite` χωρίς SnackBar. |
| `lib/presentation/screens/transactions/transactions_show_page.dart` | Μετακίνηση `_scaffoldMessengerKey` μέσα στο `_TransactionsShowPageState` (state-scoped)· ίδιες κλήσεις, ίδιο τοπικό `ScaffoldMessenger`. |
| `test/unit/core/messaging/l11_guard_test.dart` | Νέοι guards: E161 (μηδέν `announceError(`/`announceSuccess(` στο `accounts_page.dart` + 3 ενιαία κείμενα)· E163 (όχι top-level `GlobalKey<ScaffoldMessengerState>`, δήλωση μέσα στο State). |
| `DESIGN.md`, `error_list.md`, `oldsessions.md` | §1/§5.5, E161/E163 → FIXED, κατάσταση/ευρετήριο. |

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test --timeout 60s` → **1441/1441** (+2 guards).
- `flutter build apk --debug` → ✅ `2.4.36+76`.
- Device test: POCO X3 ✅ (build 76).

## Backups

- `backups/2026-12-26-e161-e163/` — pre-fix αντίγραφα κώδικα/tests/docs/`pubspec.yaml`.
