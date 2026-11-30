# Session 57 (2026-11-30) — E109: βιομετρικό κλείδωμα στην επιστροφή από background

> **Κεφάλαιο 66/66** · **Ημερομηνία:** 2026-11-30 · **Σχετικά:** E109, P4, P5, `2.3.21+28`

### Πλαίσιο

Το βιομετρικό gate έτρεχε **μόνο στην εκκίνηση** (`app_start.dart`). Αν η
εφαρμογή έμενε ζωντανή στο background, η επιστροφή έδειχνε το περιεχόμενο
(ποσά/υπόλοιπα) χωρίς επαν-ταυτοποίηση. Απόφαση: κλείδωμα στην επιστροφή μετά
από **5″** απουσίας, μόνο με `mode == always` και **μόνο** όταν υπάρχει
διαθέσιμο βιομετρικό· το `on_demand` δεν κλειδώνει ποτέ.

### Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/app_lock_policy.dart` (νέο) | Καθαρή `shouldLock(...)` (enabled, mode, χρήστης, available, authenticating, alreadyLocked, away ≥ grace 5″) + σταθερά μηνύματα |
| `lib/core/services/session_lock_service.dart` (νέο) | Singleton με `locked`/`lastError` (ValueNotifier), observer `paused`/`hidden`/`resumed`, attach/updateSettings/detach, `unlock`, `requestSignOut`, `markAuthenticated`, injectable authenticator, `isAvailable()` πριν το lock |
| `lib/core/widgets/lock_gate.dart` (νέο) | Αδιαφανές overlay πάνω από τον Navigator· `Material` (είναι εκτός `MaterialApp`), `IgnorePointer` + `ExcludeSemantics` στο περιεχόμενο, scroll + text scale |
| `lib/main.dart` | `LockGate` στο `builder` + `onSignOutRequested` στο composition root (δίπλα στο `DeletionGuardService.onLocked`) |
| `lib/presentation/auth/app_start.dart` | `attach(uid, bio)` μετά το βιομετρικό gate, πριν το `pushReplacement` (**0 επιπλέον reads**) |
| `lib/presentation/auth/login_page.dart` | `attach` μετά το `ensureUserDocument` — μόνο όταν υπάρχει `data` (offline + κενό cache → χωρίς attach) |
| `lib/core/services/auth_service.dart` | `detach()` στο `signOut` |
| `lib/core/services/deletion_guard_service.dart` | `detach()` πριν το `FirebaseAuth.signOut` της διαγραφής (μοναδική διαδρομή εκτός `AuthService`) |
| `lib/presentation/screens/options/options_page.dart` | `updateSettings` μετά το `saveAll`· `markAuthenticated()` μετά επιτυχές prompt ενεργοποίησης |
| `pubspec.yaml` | `2.3.21+28` |

### Γιατί singleton

Το `SessionScope` υπάρχει **μόνο** μέσα στο `HomePage` tree, ενώ το `LockGate`
ζει πάνω από τον Navigator. Χρησιμοποιήθηκε το ίδιο pattern με το
`DeletionGuardService` (singleton + `ValueNotifier` + callback από το
composition root), ώστε το `core/` να μη γνωρίζει σελίδες.

### Συμπεριφορά

| Κατάσταση | Αποτέλεσμα |
|---|---|
| `enabled=false` ή `mode=on_demand` | Κανένα κλείδωμα |
| Απουσία < 5″ | Κανένα κλείδωμα (system dialogs, file picker, notification shade) |
| Απουσία ≥ 5″ + `always` + χρήστης + διαθέσιμο βιομετρικό | Κλείδωμα + αυτόματο prompt μετά το πρώτο frame |
| Ακύρωση/αποτυχία prompt | Παραμένει κλειδωμένο + μήνυμα + «Ξεκλείδωμα»/«Αποσύνδεση» |
| Web/Windows χωρίς βιομετρικό | **Fail-open** (δεν κλειδώνει ποτέ — αποφυγή μόνιμου lockout) |
| Επιτυχές prompt στις Ρυθμίσεις | `markAuthenticated()` — δεν μετριέται ως απουσία, κανένα ψευδές lock |

### Tests

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze` | ✅ 0 errors / 0 warnings / 0 info |
| `flutter test` | ✅ **446/446** (429 παλιά + 17 νέα: 10 policy + 7 widget) |
| `flutter build apk --debug` | ✅ `app-debug.apk` |
| Device tests POCO X3 (`9593c01e`, Android 12) | ✅ 14/14 — βλ. `device test/E109_device_tests.md` |

### Device tests (σύνοψη)

| # | Έλεγχος | Αποτέλεσμα |
|---|---|---|
| 1 | Ενεργοποίηση βιομετρικού (`always`) | ✅ `e109_02_biometric_enabled.png` |
| 2 | Απουσία ~2″ → επιστροφή | ✅ Κανένα lock |
| 3 | Απουσία 8″ → επιστροφή | ✅ Lock + αυτόματο prompt |
| 4 | Ακύρωση prompt | ✅ Παραμένει lock + μήνυμα |
| 5 | Ξεκλείδωμα με δακτυλικό | ✅ Επιστροφή στην ίδια οθόνη |
| 6 | `on_demand` + απουσία 8″ | ✅ Κανένα lock |
| 7 | Επαναφορά σε `always` | ✅ Lock ξανά |
| 8 | «Αποσύνδεση» από lock screen | ✅ Σελίδα σύνδεσης |
| 9 | Επανασύνδεση demo → απουσία 8″ | ✅ Lock ξανά (attach από `login_page`) |
| 10 | Ξεκλείδωμα → επαναφορά ρυθμίσεων | ✅ Βιομετρικό ξανά ανενεργό (αρχική κατάσταση) |

### Περιορισμοί / εκκρεμότητες

- **P4 🔵 OPEN:** recents snapshot — λείπει `FLAG_SECURE` (native, εκτός scope).
- **P5 🔵 OPEN:** `biometric_remember` παραμένει ανενεργό.
- **L37/L38** στο `DESIGN.md` §11: recents + offline/κενό cache.
- Web/Windows: fail-open χωρίς βιομετρικό (καταγεγραμμένο).

### Backups

`backups/2026-11-30-e109-biometric-lock/` — 11 αρχεία `.bak` (byte-exact copy).

### Αρχεία

- Νέα: `lib/core/utils/app_lock_policy.dart`, `lib/core/services/session_lock_service.dart`, `lib/core/widgets/lock_gate.dart`
- Νέα tests: `test/unit/core/utils/app_lock_policy_test.dart`, `test/unit/core/widgets/lock_gate_test.dart`
- Επεξεργασίες: `main.dart`, `app_start.dart`, `login_page.dart`, `auth_service.dart`, `deletion_guard_service.dart`, `options_page.dart`, `pubspec.yaml`
- Docs: `DESIGN.md` (§3.1, §4.3, §4.4, §8.7, §11 L37/L38), `README.md`, `error_list.md`, `oldsessions.md`
- Device tests: `device test/E109_device_tests.md` + `device test/screenshots/e109_*.png`

**Commit:** `65b6330`
