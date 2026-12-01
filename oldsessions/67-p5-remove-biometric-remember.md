# Session 58 (2026-12-01) — P5: αφαίρεση «Να το θυμάται» (biometric_remember)

> **Κεφάλαιο 67/67** · **Ημερομηνία:** 2026-12-01 · **Σχετικά:** P5, `2.3.22+29`

### Πλαίσιο

Το P5 ήταν ανοιχτό από 30/11/2026: το checkbox «Να το θυμάται» στις Ρυθμίσεις
→ βιομετρικά αποθήκευε `biometric_remember` στο user doc, αλλά **κανένα σημείο
του κώδικα δεν το χρησιμοποιούσε** για απόφαση. Το κείμενό του υποσχόταν «θα
προτιμάται βιομετρικό αντί για κωδικό όπου γίνεται» — κάτι που δεν ίσχυε.

Στο ίδιο session αποσύρθηκε το SEC-008 από την ουρά και το SEC-010
χαρακτηρίστηκε μελλοντική αναβάθμιση· ενεργή εκκρεμότητα έμεινε μόνο το **P4**.

### Απόφαση

**Επιλογή Β — αφαίρεση.** Το βιομετρικό δεν μπορεί να αντικαταστήσει τον
κωδικό στις ενέργειες που απαιτούν Firebase re-authentication (π.χ. διαγραφή
λογαριασμού), άρα η υπόσχεση της ρύθμισης δεν ήταν υλοποιήσιμη ως είχε.
Παράλληλα, η διατήρηση ενός ανενεργού πεδίου αντέβαινε στην πολιτική
«no dead code» των E15/E104/P3.

### Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/services/biometric_settings_service.dart` | Αφαίρεση πεδίου `remember` από `BiometricSettings` (constructor, `defaults`, `copyWith`), γραμμής στο `load`, μεθόδου `setRemember` (0 κλήσεις) και κλειδιού `biometric_remember` από το `saveAll` |
| `lib/presentation/screens/options/options_page.dart` | Αφαίρεση του `CheckboxListTile` «Να το θυμάται» + `_remember` (state, load, κατασκευή `BiometricSettings`) |
| `lib/presentation/auth/app_start.dart` | Αφαίρεση ανάγνωσης `biometric_remember` κατά το βιομετρικό gate |
| `lib/presentation/auth/login_page.dart` | Ίδιο — attach του `SessionLockService` με 2 πεδία |
| `lib/core/services/auth_service.dart` | Αφαίρεση `biometric_remember` από το default payload νέου χρήστη |
| `DESIGN.md` | Αφαίρεση πεδίου από §6 schema, §8.3 (E65) και §8.7· έκδοση → `2.3.22+29` |
| `pubspec.yaml` | `2.3.22+29` |

### Τι **δεν** άλλαξε

- **Firestore:** το πεδίο `biometric_remember` μένει στα παλιά docs (το `set(merge:true)`
  δεν σβήνει πεδία). **Καμία μετανάστευση, καμία εγγραφή.**
- **Κανόνες ασφαλείας:** `biometric_remember` δεν αναφέρεται σε `firestore.rules`·
  κανένα deploy.
- **E109 / `SessionLockService`:** χρησιμοποιούσε μόνο `enabled` + `mode` — η
  συμπεριφορά κλειδώματος είναι ακριβώς ίδια.
- **Tests:** κανένα test δεν ανέφερε `remember`/`BiometricSettings` — καμία αλλαγή
  σε test αρχεία.

### Quality gates

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze` | ✅ 0 errors / 0 warnings / 0 info |
| `flutter test` | ✅ **446/446** |
| `flutter build apk --debug` | ✅ `build\app\outputs\flutter-apk\app-debug.apk` |
| Device test POCO X3 (build `2.3.22+29`) | ✅ 3/3 |

### Device test (POCO X3, build `2.3.22+29`)

| # | Έλεγχος | Αποτέλεσμα |
|---|---|---|
| 1 | Ρυθμίσεις → βιομετρικά: δεν εμφανίζεται πλέον το «Να το θυμάται» | ✅ |
| 2 | Ενεργοποίηση βιομετρικού + αποθήκευση → επανείσοδος, οι υπόλοιπες ρυθμίσεις (ενεργό, mode) διατηρούνται | ✅ |
| 3 | Κλείδωμα E109 με απουσία ≥ 5″ όπως πριν | ✅ |

### Εκκρεμότητες

- **Καμία ενεργή.** P4 & SEC-010 μεταφέρθηκαν στην ενότητα **«Μελλοντικά Features»**
  του `error_list.md` (01/12/2026)· SEC-008 🚫 withdrawn.

### Αλλαγή πολιτικής docs (01/12/2026)

Νέα ενότητα **«Μελλοντικά Features»** στο `error_list.md`: εκεί καταγράφονται όλα
τα μελλοντικά features/ιδέες που δεν είναι ενεργή εκκρεμότητα. Η «Σειρά
εκκρεμοτήτων» μένει κενή μέχρι να αποφασιστεί υλοποίηση κάποιου feature.

### Backups

`backups/2026-12-01-p5-remove-biometric-remember/` — 9 αρχεία `.bak`
(κώδικας, `pubspec.yaml`, `DESIGN.md`, `error_list.md`, `oldsessions.md`).

`backups/2026-12-01-features-section/` — 3 αρχεία `.bak` (`error_list.md`,
`oldsessions.md`, το παρόν κεφάλαιο) για τη νέα ενότητα «Μελλοντικά Features».

### Αρχεία

- Επεξεργασίες: τα 5 dart αρχεία του πίνακα, `pubspec.yaml`, `DESIGN.md`
- Docs: `error_list.md`, `oldsessions.md`, το παρόν κεφάλαιο
- Νέα: —

**Commit:** `3074a0a`
