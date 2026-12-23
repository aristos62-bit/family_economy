# 138 — E162/E168: ορατά μηνύματα & offline guard στις αγορές καυσίμων

**Ημερομηνία:** 2026-12-23 · **Έκδοση:** 2.4.30+70 · **Ευρήματα:** E162 ✅ FIXED · E168 ✅ FIXED · E169 νέο candidate · E170 νέο OPEN

## Πλαίσιο

- **E162:** στο `purchase_history.dart` και στο `tags_management_page.dart` οι αποτυχίες εμφανίζονταν μόνο με `announceError` (χωρίς ορατό μήνυμα/SnackBar) → μόνο χρήστες screen reader έπαιρναν το σφάλμα.
- Επιπλέον, στο bottom sheet του ιστορικού αγορών τα SnackBars του ριζικού messenger ζωγραφίζονταν πίσω από το modal barrier/sheet και δεν φαίνονταν.
- Το edit dialog είχε μόνο ένα γενικό `AppMessenger.warning` για validation και δεν διατηρούσε inline σφάλματα ανά πεδίο/αποθήκευση.
- **E168:** offline αποθήκευση/διαγραφή αγοράς δεν είχε guard πριν την εγγραφή → η ροή προχωρούσε σε Firestore/spinner χωρίς άμεσο ορατό μήνυμα.
- **E169 (candidate, μη επιβεβαιωμένο):** αν η σύνδεση κοπεί κατά τη διάρκεια εγγραφής μετά τον offline guard, spinner/διάλογος μπορεί να μείνει μέχρι timeout/σφάλμα. Το «Άκυρο» μένει ενεργό όσο τρέχει η αποθήκευση· αν πατηθεί και η εγγραφή ολοκληρωθεί αργότερα, το `Navigator.pop(dialogCtx)` καλείται για διάλογο που έχει ήδη κλείσει (έλεγχος μαζί με E169). Καταγράφεται μόνο ως υποψήφιο· δεν έγινε fix.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/message_policy.dart` | Νέο `MessagePolicy.offlineBlocked(action)` → `'Εκτός σύνδεσης — δεν είναι δυνατή η $action.'` κάτω από `genericError`. |
| `lib/presentation/screens/options/oil_page.dart`, `lib/presentation/screens/options/oil/purchase_card.dart` | Τα hardcoded offline μηνύματα αποθήκευσης αντικαταστάθηκαν με `MessagePolicy.offlineBlocked('αποθήκευση')`. |
| `lib/presentation/screens/options/oil/purchase_history.dart` | Τοπικός `ScaffoldMessenger` + διαφανές `Scaffold` (`resizeToAvoidBottomInset: false`) + `Builder` ώστε τα callbacks να χρησιμοποιούν inner context και τα SnackBars να φαίνονται πάνω από το modal sheet. Edit dialog: inline `priceError`/`litersError`/`saveError` (μέσω `externalErrorText`/`onResult`), split `saved` μετά το `update()` για ειλικρινές μήνυμα αν αποτύχει το recalc, `MessagePolicy.fromError(e, action: 'αποθήκευσης αγοράς')`, μηδενισμός `saveError` στο επόμενο Save, ανακοίνωση και για τα δύο κενά πεδία, `ctx.mounted` guard. Offline guards: edit πριν το `isSaving=true` (`offlineBlocked('αποθήκευση')` + inline `saveError` + announce)· delete αμέσως μετά το `Navigator.pop(dialogCtx)` (`offlineBlocked('διαγραφή')` warning + `context.mounted` guard). Delete: split `deleted` μετά το `.delete()`, διακριτό μήνυμα αν απέτυχε μόνο το recalc, `MessagePolicy.fromError(e, action: 'διαγραφής αγοράς')`. Αφαίρεση μόνο-`announceError` μηνυμάτων. |
| `lib/presentation/screens/tags/tags_management_page.dart` | Το `else` της διαγραφής tag → `if (context.mounted) AppMessenger.error(context, MessagePolicy.actionError('διαγραφής tag'))`· αφαίρεση σκέτου `announceError('Σφάλμα διαγραφής tag')`. |
| `test/unit/core/messaging/l11_guard_test.dart` | Markers inline σφαλμάτων/τοπικού `ScaffoldMessenger`/offlineBlocked/actionError· νέο test `E162/E168: ορατά μηνύματα και offline έλεγχος`. |
| `pubspec.yaml` | `2.4.29+69` → `2.4.30+70`. |
| `error_list.md`, `DESIGN.md`, `oldsessions.md` | E162/E168 → FIXED, νέο E169 candidate, νέο E170 OPEN (calendar/tag selector μόνο ηχητικά μηνύματα), ενημέρωση μετρητών/έκδοσης. |

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test` → **1352/1352** (+1 test).
- `flutter build apk --debug` → ✅ `build\app\outputs\flutter-apk\app-debug.apk` (`2.4.30+70`).

## Device test

- Device test: POCO X3 ✅ (build 70)

## Εκκρεμότητες

- Ανοιχτά συνολικά **10**: 5 από τα 33 του audit + **AUD-006-R4** (Low) + **E161** + **E163** + **E169** (candidate) + **E170** (calendar/tag selector μόνο ηχητικά μηνύματα)· βλ. `error_list.md`.

## Backups

- `backups/2026-12-23-e162-e168-inline-feedback/` — `message_policy.dart`, `oil_page.dart`, `purchase_card.dart`, `purchase_history.dart`, `tags_management_page.dart`, `l11_guard_test.dart`, `pubspec.yaml`, `error_list.md`, `DESIGN.md`, `oldsessions.md` (πριν τα edits).
