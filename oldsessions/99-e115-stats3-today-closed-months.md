# 99 — E115: stats3 — σημερινές κινήσεις & σύνολα κλεισμένων μηνών

**Ημερομηνία:** 08/12/2026
**Έκδοση:** 2.4.5+45
**Εύρημα:** E115 — ✅ FIXED

## Πρόβλημα

Στην «Σύνολα ανά Μήνα» (stats3):

1. Η σύγκριση γινόταν με τα μεσάνυχτα της σημερινής ημέρας
   (`DateTime(now.year, now.month, now.day)`), άρα μια σημερινή κίνηση με
   ώρα > 00:00 την έκοβε το `isAfter` και εμφανιζόταν μόνο την επόμενη μέρα.
2. Το ΣΥΝΟΛΟ αθροίζε και τους 12 μήνες, άρα και τον τρέχοντα, μερικό μήνα.

## Απόφαση

- Η σύγκριση γίνεται πλέον **ημερολογιακά** (έτος/μήνας/ημέρα), χωρίς ώρα:
  η σημερινή ημέρα περιλαμβάνεται ολόκληρη, η επόμενη εξαιρείται.
- Το ΣΥΝΟΛΟ περιλαμβάνει **μόνο κλεισμένους μήνες** (πριν από τον τρέχοντα):
  - τρέχον έτος → Ιανουάριος έως προηγούμενος μήνας,
  - παλιότερο έτος → και οι 12 μήνες,
  - ο τρέχων μήνας μένει ορατός στη γραμμή του, αλλά δεν προστίθεται.
- Ίδια σύνολα σε οθόνη, Excel και PDF· προστέθηκε σχετική σημείωση.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/stats3_policy.dart` (νέο) | `isOnOrBeforeToday` (ημερολογιακή σύγκριση) και `isClosedMonth` (μήνας πριν τον τρέχοντα) |
| `lib/presentation/screens/stats/stats3_page.dart` | Χρήση `Stats3Policy` για το φίλτρο ημερομηνίας· `_closedTotals`/`_exportTotals` για σύνολα μόνο κλεισμένων μηνών· ίδια σύνολα σε Excel/PDF· σημείωση κάτω από τον πίνακα |
| `test/unit/core/utils/stats3_policy_test.dart` (νέο) | 15 tests: σήμερα με ώρα, τέλος ημέρας, αύριο, μελλοντικός μήνας, τρέχων/προηγούμενος μήνας, Ιανουάριος, παλιό/μελλοντικό έτος |
| `pubspec.yaml` | `2.4.4+44` → `2.4.5+45` |
| `DESIGN.md` | Έκδοση |
| `error_list.md` | E115 → ✅ FIXED |
| `oldsessions.md` | Νέο κεφάλαιο 99 |

Δεν άλλαξαν providers, `firestore.rules`, schema ή άλλα αρχεία.

## Έλεγχοι

- `flutter analyze` → **No issues found**
- `flutter test` → **755/755 passed**
- `flutter build apk --debug` → ✅ (2.4.5+45)
- Device test: Pixel 9 emulator ✅ (build 2.4.5+45)

## Αρχεία

- `lib/core/utils/stats3_policy.dart`
- `lib/presentation/screens/stats/stats3_page.dart`
- `test/unit/core/utils/stats3_policy_test.dart`
- `pubspec.yaml` (2.4.5+45)
- `DESIGN.md` (version)
- `error_list.md` (E115)
- `oldsessions.md` (νέο κεφάλαιο)
- Backups: `backups/2026-12-08-e115/`
