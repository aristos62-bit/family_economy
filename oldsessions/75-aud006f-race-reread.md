# Session 65 (2026-12-02) — AUD-006-R1/006f: επανάγνωση server στο race πρώτης σύνδεσης

> **Κεφάλαιο 75/75** · **Ημερομηνία:** 2026-12-02 · **Σχετικά:** AUD-006-R1, 006f

### Πλαίσιο

Το `ensureUserDocument` διαβάζει cache → server → create. Σε δύο ταυτόχρονες
πρώτες συνδέσεις, η 1η συσκευή δημιουργεί το root doc· η 2η κάνει
`set(merge:true)` που είναι **update**, το `created_at: serverTimestamp()`
αλλάζει και οι κανόνες το απορρίπτουν (`rootUpdateOk`). Το `permission-denied`
γινόταν αμέσως `createDenied` → `signOut` + «Η δημιουργία λογαριασμού δεν
επιτρέπεται» (`login_page.dart`, `app_start.dart`).

### Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/data/user_doc_policy.dart` | Νέο `CreateDeniedKind { race, denied, unverified }` + `classifyCreateDenied({bool? rereadExists})`. Καμία αλλαγή σε `UserDocOutcome`/σταθερές. |
| `lib/core/services/auth_service.dart` | Σε `permission-denied` κατά το create: επανάγνωση `Source.server` με timeout 8s. `race` → `exists`/`deletionPending` με τα data της επανάγνωσης· `denied`/`unverified` → `createDenied` (fail closed). Νέοι private helpers `_resultFromExistingData` (κοινό mapping, αντικατέστησε τα 2 διπλά blocks) και `_rereadAfterCreateDenied`. |
| `test/unit/core/data/user_doc_policy_test.dart` | Νέο group `CreateDeniedKind — AUD-006-R1` με 4 tests (null→unverified, true→race, false→denied, 3 τιμές). |

**Αναλλοίωτα:** `firestore.rules`, `UserDocOutcome`, `createDeniedMessage`,
`login_page.dart`, `app_start.dart`, payload, cache-first, timeout 8s, offline
gate, onboarding/providers/scheduled/notifications.

### Quality gates

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze` | ✅ No issues found (12,9s) |
| `flutter test` | ✅ **468/468** (464 + 4 νέα) |
| Unit αρχείο policy | ✅ 28/28 |
| Rules emulator | Δεν εκτελέστηκε· καμία αλλαγή σε `firestore.rules` |
| Version | Χωρίς bump — **2.3.22+29** |

### Device tests (POCO X3 + Pixel 9 emulator)

| # | Σενάριο | Αποτέλεσμα |
|---|---|---|
| D1 | POCO: εγκατάσταση πάνω από υπάρχουσα συνεδρία → Home | ✅ |
| D2 | POCO: logout → login νέου χρήστη Α (server missing → create) → onboarding → Home | ✅ |
| D3 | Emulator (καθαρή εγκατάσταση): login χρήστη Α (server hit, χωρίς onboarding) | ✅ |
| D4 | POCO: airplane mode + force-stop + relaunch → Home από cache με `OFFLINE` badge | ✅ |
| D5 | POCO + Emulator: ταυτόχρονη **πρώτη** σύνδεση χρήστη Β (Auth user χωρίς doc) | ✅ και οι 2 Home· 14 κατηγορίες / 95 υποκατηγορίες, χωρίς διπλά |
| D6 | Επανάληψη race με χρήστη C (emulator πρώτος, POCO +400ms) | ✅ και οι 2 Home· 14/95, χωρίς διπλά |

- Το root doc κάθε χρήστη απέκτησε **ένα** `created_at`· κανένα `Write failed
  at users/<uid>` (root) στο logcat.
- Το ακριβές root race δεν καταγράφηκε στο logcat (χρονισμός· η μία συσκευή
  πρόλαβε να διαβάσει το doc μετά το create της άλλης). Ο νέος κλάδος
  καλύπτεται από τα unit tests και η ταυτόχρονη πρώτη σύνδεση ολοκληρώθηκε
  και στις δύο συσκευές χωρίς `createDenied`/αποσύνδεση.
- **Νέο εύρημα AUD-006-R4:** στο ταυτόχρονο onboarding το 2ο `set()` σε ήδη
  δημιουργημένο deterministic category/subcategory γίνεται update με
  `created_at` → `PERMISSION_DENIED` στο logcat. Δεν μπλοκάρει την είσοδο και
  τα τελικά δεδομένα είναι πλήρη (14/95)· καταγράφηκε ως Low, εκτός scope 006f.

### Καθαρισμός

- Test users A/B/C: recursive Firestore delete + Auth delete → root 404,
  `accounts:lookup` κενό.
- POCO: `pm clear com.example.family_economy` (η εφαρμογή παραμένει
  εγκατεστημένη, χωρίς δεδομένα)· airplane mode off.
- Emulator: `pm clear` + `emu kill`· το AVD παραμένει.
- Screenshots/evidence: `device test/aud006f/` (gitignored)· τα προσωρινά
  `state-*.json` με tokens/passwords διαγράφηκαν.

### Backups

`backups/2026-12-02-aud006f/`: `user_doc_policy.dart.bak`,
`auth_service.dart.bak`, `user_doc_policy_test.dart.bak`.

### Εκκρεμότητες

- **AUD-006-R4** (νέο, Low): ταυτόχρονο onboarding → permission-denied σε
  deterministic category/subcategory· χωρίς απώλεια δεδομένων.
- **AUD-006-R3** (Low): `listCollectionIds` 403 σε user token.
- Επόμενο στη σειρά audit: **AUD-014** (SEC-014).
- Καμία αλλαγή αρχιτεκτονικής → `DESIGN.md` αναλλοίωτο.
