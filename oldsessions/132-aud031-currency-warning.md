# 132 — AUD-031: επιβεβαίωση αλλαγής νομίσματος

**Ημερομηνία:** 2026-12-21 · **Έκδοση:** 2.4.27+67 · **Εύρημα:** AUD-031 / SEC-031 (Low)

## Πλαίσιο

Το εύρημα «Αλλαγή νομίσματος χωρίς μετατροπή/προειδοποίηση» επιβεβαιώθηκε: στο «Στοιχεία Χρήστη» (`options_page.dart`) το dropdown νομίσματος (EUR/USD/GBP) έκανε απευθείας `update` του `default_currency` στο root user doc χωρίς κανένα μήνυμα. Τα ποσά αποθηκεύονται ως αριθμοί με δικό τους πεδίο `currency` και `exchange_rate` πάντα `1.0` (`DESIGN.md` §8.1) — καμία μετατροπή δεν γίνεται. Το `default_currency` επηρεάζει προεπιλογές (νέος λογαριασμός) και λίγες εμφανίσεις, και φορτώνεται στο `Session` μόνο στο login/startup.

## Αποφάσεις

- **Μόνο προειδοποίηση/επιβεβαίωση, χωρίς μετατροπή ποσών:** καμία αλλαγή σε `exchange_rate`, providers ή δεδομένα· το εύρημα είναι Low και η μετατροπή με ισοτιμίες θα ήταν ξεχωριστό feature.
- **Καθαρός κανόνας:** νέο `CurrencyChangePolicy` (`core/utils/currency_change_policy.dart`) με `requiresWarning(current, selected)` (κανονικοποίηση trim/uppercase· ίδιο ή κενό/λείπον → `false`) και `warningMessage` (σαφές κείμενο ότι δεν γίνεται μετατροπή και ότι ισχύει μετά την επόμενη σύνδεση).
- **Ροή:** στο `_saveChanges()` του `_UserDetailsDialogState`, πριν το `setState`/Firestore write, αν `requiresWarning` → διάλογος επιβεβαίωσης «Αλλαγή νομίσματος» με «Άκυρο» / «Αλλαγή νομίσματος»· ακύρωση/κλείσιμο → επιστροφή χωρίς write.
- **Χωρίς νέα αποθήκευση/refresh του Session:** η αλλαγή εφαρμόζεται στην επόμενη σύνδεση, όπως δηλώνει και το μήνυμα.
- **Version bump:** `2.4.27+67` (νέα συμπεριφορά UI) + νέο device test.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/currency_change_policy.dart` | Νέο — `requiresWarning`, `warningMessage`. |
| `lib/presentation/screens/options/options_page.dart` | Import policy· `_confirmCurrencyChange`· έλεγχος πριν το `_saveChanges` με early return σε ακύρωση. |
| `test/unit/core/utils/currency_change_policy_test.dart` | Νέο — 4 tests (ίδιο, διαφορετικό, λείπον/κενό, μήνυμα). |
| `pubspec.yaml` | `version: 2.4.27+67`. |
| `DESIGN.md` | §1.1/§1.5.2 έκδοση· §8.1 σημείωση νομίσματος/`CurrencyChangePolicy`. |
| `error_list.md` | AUD-031 → ✅ FIXED, σύνολα 9 ανοιχτά / 22 διορθωμένα, σημείωση διόρθωσης. |
| `oldsessions.md` | Κεφ. 132, gates, consistency. |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1311/1311** (από **1307/1307**, +4 tests).
- Χωρίς αλλαγή Firestore/rules — δεν χρειάστηκε νέο rules emulator.

## Device test

Device test: POCO X3 ✅ (build 2.4.27+67)

## Backups

- `backups/2026-12-21-aud031-currency-warning/` — 5 αρχεία πριν τις αλλαγές (`pubspec.yaml`, `options_page.dart`, `DESIGN.md`, `error_list.md`, `oldsessions.md`).

## Εκκρεμότητες

- Καμία νέα· απομένουν **9 ανοιχτά** στο `error_list.md` (6 από τα 33 του audit + AUD-006-R4 + E111 + E128).
- Η **πραγματική υποστήριξη νομισμάτων** (μετατροπή ποσών με ισοτιμίες, ενημέρωση/λήψη ισοτιμιών, συνεπής εμφάνιση `currency`) καταγράφηκε στα «Μελλοντικά Features» του `error_list.md` ως **F1** (21/12/2026).
