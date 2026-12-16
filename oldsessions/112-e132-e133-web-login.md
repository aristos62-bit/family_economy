# 112 — E132/E133: Web σύνδεση/AppStart — kIsWeb guard & Firestore init

**Ημερομηνία:** 2026-12-16 · **Έκδοση:** 2.4.14+54 · **Ευρήματα:** E132 (P1) ✅, E133 (P1) ✅

## Στόχος

Ολοκλήρωση του Chrome smoke του AUD-047: σύνδεση και φόρτωση της εφαρμογής στο Web χωρίς σφάλματα πλατφόρμας/Firestore.

## Αιτία

- **E132:** `AccessibilityService` (`accessibility_service.dart:35`) ελέγχει `Platform.isWindows` χωρίς guard `kIsWeb` → `UnsupportedError: Platform._operatingSystem` στο Web. Το `login_page._submit` καλεί `announceSuccess` μέσα στο try → «Αποτυχία σύνδεσης. Δοκιμάστε ξανά.» και ξανά unhandled από το `announceError`.
- **E133:** `FirebaseFirestore.setLoggingEnabled(DebugConfig.isDebug)` στο `main.dart` αγγίζει στο Web το singleton platform χωρίς settings → default `getFirestore()`. Μετά το πρώτο `collection()` του `ensureUserDocument` καλεί `initializeFirestore` με τα settings του AUD-014 → `FirebaseError: failed-precondition: initializeFirestore() has already been called with different options` → «Αποτυχία φόρτωσης στοιχείων» / «Αποτυχία σύνδεσης».

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `core/accessibility/accessibility_service.dart` | Import `kIsWeb`· `if (kIsWeb \|\| Platform.isWindows) return;` |
| `main.dart` | `if (!kIsWeb) FirebaseFirestore.setLoggingEnabled(DebugConfig.isDebug);` |

## Chrome smoke (AUD-047)

- Σύνδεση demo + φόρτωση Αρχικής χωρίς σφάλματα.
- Offline δημιουργία εξόδου 1,23 € (navigator offline + Firestore disableNetwork) → journal `pending` + ειλικρινές Web warning 8″ («...αν κλείσετε ή ανανεώσετε τη σελίδα πριν σταλεί, δεν θα καταχωρηθεί»).
- Reload → το memory-only queued write χάνεται· reconciler βρίσκει `pending` χωρίς doc → `rejected(unknown)` → banner «Μη ολοκληρωμένες κινήσεις» (μία κίνηση, «άγνωστη αιτία»).
- «Κατάλαβα» → journal `{"v":1,"items":[]}`, banner κρύβεται· δεδομένα διακομιστή καθαρά (Alfa 9.000,00 €, καμία νέα κίνηση).
- Banner και με 4 rejected εγγραφές (categoryMissing/subcategoryMissing/categoryDeleted/unknown): 3 γραμμές + «+1 ακόμη»· «Κατάλαβα» καθάρισε.

## Quality gates

`flutter analyze` ✅ No issues found · `flutter test` ✅ **953/953** · `flutter build apk --debug` ✅ · `flutter build web` ✅.

## Backups

`backups/accessibility_service.E132.bak`, `backups/main.E133.bak`, `backups/error_list.E133.bak`, `backups/debug_config.E132-diag.bak`, `backups/111-aud047-late-reject-web.E132-E133.bak`, `backups/oldsessions.E132-E133.bak`.
