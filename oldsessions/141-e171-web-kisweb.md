# 141 — E171 follow-up: Web `kIsWeb` guard & Windows εύρημα (E172)

**Ημερομηνία:** 2026-12-24 · **Έκδοση:** 2.4.32+72 (χωρίς bump) · **Ευρήματα:** E171 follow-up ✅ · νέο E172 🔵 OPEN

## Πλαίσιο

- **Web:** Μελλοντική υπενθύμιση εμφάνιζε «Η υπενθύμιση αποθηκεύτηκε, αλλά δεν προγραμματίστηκε ειδοποίηση. Ελέγξτε τις άδειες ειδοποιήσεων.» παρότι στο Web δεν υπάρχουν τοπικές ειδοποιήσεις — ψευδές `localScheduleFailed`.
- **Windows desktop:** Επιβεβαιώθηκε σε `flutter run -d windows` η ίδια προειδοποίηση· το `flutter_local_notifications` δεν υποστηρίζει Windows, το `hasPermissions()` επιστρέφει `true` και ο προγραμματισμός αποτυγχάνει → νέο **E172** 🔵 OPEN (παραπλανητική διατύπωση περί αδειών).

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/providers/notifications_provider.dart` | `_scheduleLocalBestEffort`: `if (kIsWeb) return false;` με σχόλιο ότι στο Web δεν υπάρχουν τοπικές ειδοποιήσεις (δεν είναι αποτυχία). |
| `error_list.md` | Σημείωση E171 follow-up· νέο **E172** 🔵 OPEN (Windows: τοπικές ειδοποιήσεις)· ανοιχτά 9 → 10. |
| `oldsessions.md` | Κεφάλαιο 141 + ενημέρωση «Τρέχουσας κατάστασης». |

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test` → **1373/1373**.
- Web (Chrome): δημιουργία μελλοντικής υπενθύμισης χωρίς προειδοποίηση άδειας ✅.
- Windows desktop (`flutter run -d windows`): build/εκτέλεση OK· εμφανίζεται η προειδοποίηση → E172.
- Καμία αλλαγή σε schema/rules/πακέτα/αρχιτεκτονική· Android συμπεριφορά αμετάβλητη.

## Backups

- `backups/2026-12-24-e171-web-kisweb/` — `notifications_provider.dart`, `error_list.md`, `oldsessions.md` (πριν τα edits).
