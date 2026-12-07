# 93 — AUD-058: διπλή διαγραφή root στην ολοκλήρωση διαγραφής

**Ημερομηνία:** 2026-12-07 · **Έκδοση:** `2.3.32+39` · **Εύρημα:** AUD-058 (P3) → ✅ FIXED

## Σύμπτωμα

Σε δύο διαδοχικές διαγραφές disposable χρηστών (Pixel 9 emulator, `2.3.31+38`)
η πρώτη προσπάθεια ολοκλήρωσε τα Firestore δεδομένα αλλά όχι το Auth user:
εμφανίστηκε «Η διαγραφή δεν ολοκληρώθηκε» και χρειάστηκε «Συνέχισε τη
διαγραφή». Το retry πετύχαινε πάντα. Επιβεβαιώθηκε και από τον χρήστη.

## Αιτία

1. Η `deleteAccountData()` γράφει marker, κάνει cascade 12 συλλογών και στο
   τέλος **διαγράφει το root doc** `users/{uid}`.
2. Η `finalizeDeletion()` προσπαθούσε να διαγράψει το **ίδιο** root doc ξανά.
3. Οι κανόνες επιτρέπουν root delete μόνο με `deleted:true`
   (`isMarkedForDeletion()`). Τη δεύτερη φορά το doc δεν υπάρχει, το
   `resource` είναι null → `PERMISSION_DENIED`.
4. Το catch ξαναέγραφε τον marker (`_writeMarker()`) και επέστρεφε `false`
   → διάλογος «Η διαγραφή δεν ολοκληρώθηκε».
5. Στο retry ο marker υπήρχε ξανά → η διαγραφή περνούσε → `user.delete()`.

Άρα η αποτυχία ήταν **συστηματική**, όχι δικτυακή/transient.

## Αλλαγή

| Αρχείο | Τι άλλαξε |
|---|---|
| `core/services/account_deletion_service.dart` | Η `finalizeDeletion()` κάνει server read του root και το διαγράφει **μόνο αν υπάρχει**· μετά `user.delete()`. Στο πρώτο πέρασμα το root λείπει (το διέγραψε το cascade), στο retry υπάρχει ο marker. |
| `integration_test/aud058_delete_finalize_emulator_test.dart` *(νέο)* | Marker → root delete → `finalizeDeletion()` σε Firestore + Auth emulator με τα πραγματικά rules· περιμένει `true` και `currentUser == null`. |
| `firebase.aud058.json` *(νέο, root)* | Emulator config με `firestore.rules` + auth 9099. |
| `tools/emulator_test/run-aud058-delete.ps1` *(νέο)* | Runner του integration test (`--only firestore,auth`). |
| `tools/rules_test/firestore.rules.test.js` | Νέο case «root delete δεύτερη φορά → deny» (τεκμηριώνει την αιτία). |
| `DESIGN.md` | §5.15: η τελική διαγραφή root γίνεται μόνο αν το doc υπάρχει. |
| `error_list.md` | AUD-058 → FIXED, μετρητές πίσω στα 15 ανοιχτά. |

**Τι δεν άλλαξε:** `firestore.rules`, σειρά marker → cascade → root → Auth,
UI/μηνύματα, resume guard, `deleteAccountData()`.

## Tests

- `flutter analyze` **0/0/0**.
- `flutter test` **704/704**.
- Rules emulator **131/131**.
- AUD-058 emulator (Firestore + Auth, πραγματικά rules) ✅ — το test αποτυγχάνει
  πριν τη διόρθωση (η δεύτερη διαγραφή απορρίπτεται) και περνά μετά.
- Device test: Pixel 9 emulator ✅ (build 2.3.32+39)

## Ρίσκα / σημειώσεις

- Ένα επιπλέον server read ανά διαγραφή· η ροή είναι online-only, κόστος
  αμελητέο.
- Αν άλλη συσκευή διαγράψει το root ανάμεσα στο read και το delete, η
  διαγραφή απορρίπτεται ξανά → marker + retry· το `suspend()` του guard
  περιορίζει το παράθυρο.
- Πραγματική αποτυχία του `user.delete()` συνεχίζει να δείχνει τον διάλογο
  και να ξαναγράφει τον marker· το retry καθαρίζει πλέον ρητά τον marker.
- Το integration test χρειάζεται **και** Auth emulator· το port 8080 πρέπει να
  είναι ελεύθερο (ορφανό Java από προηγούμενο emulator το κρατά).

## Τεκμηρίωση

`DESIGN.md` §5.15. `error_list.md` AUD-058 → FIXED.
`oldsessions.md` + κεφάλαιο 93.
