# 86 — AUD-017: κάλυμμα ιδιωτικότητας (screenshots, recents, capture)

**Ημερομηνία:** 2026-12-05 · **Έκδοση:** `2.3.26+33` · **Εύρημα:** AUD-017 (SEC-017, Low) → ✅ FIXED

## Απόφαση

Η προστασία είναι **πάντα ενεργή**, χωρίς ρύθμιση και χωρίς διακόπτη, σε debug
και release. Στο Android μπλοκάρονται screenshots, screen recording και το
στιγμιότυπο «Πρόσφατων»· στα Windows το παράθυρο εξαιρείται από capture όπου
υποστηρίζεται· σε Android/Windows/Web ένα Dart κάλυμμα κρύβει το περιεχόμενο
όταν η εφαρμογή δεν είναι ορατή.

| Απόφαση | Επιλογή |
|---|---|
| Ρύθμιση χρήστη | Καμία — πάντα ενεργό |
| Windows affinity | `WDA_EXCLUDEFROMCAPTURE`, fallback `WDA_MONITOR`, αλλιώς μόνο debug log |
| Debug builds | Ίδια προστασία με release |
| Φωτογράφιση με 2η συσκευή | Δεν αποτρέπεται από καμία τεχνολογία — δηλώνεται ρητά |

## Αλλαγές

| Αρχείο | Τι άλλαξε |
|---|---|
| `android/.../MainActivity.kt` | `FLAG_SECURE` στο `onCreate` (με `Log.w` μόνο σε αποτυχία) |
| `windows/runner/main.cpp` | `SetWindowDisplayAffinity` μετά το `Create`: `WDA_EXCLUDEFROMCAPTURE` → `WDA_MONITOR` → `OutputDebugStringW`· fallback defines για παλιά SDK |
| `core/services/session_lock_service.dart` | Νέο `ValueNotifier<bool> obscured`· ενημέρωση στο `didChangeAppLifecycleState` μέσω policy· debug log μόνο στην αλλαγή |
| `core/utils/privacy_shield_policy.dart` (**νέο**) | `hidden`/`paused` → true· `resumed` → false· `inactive`/`detached` αμετάβλητο (καθαρό Dart) |
| `core/widgets/privacy_shield.dart` (**νέο**) | Αδιαφανές `Material` (`surface`) με κλειδαριά + «Κρυμμένο περιεχόμενο»· child σε `IgnorePointer` + `ExcludeSemantics`· κανένα κουμπί/focusable |
| `main.dart` | `PrivacyShield` ως εξωτερικό του `builder` (πάνω από `AnnouncementOverlay`/`LockGate`/Navigator) |

**Τι δεν άλλαξε:** manifest, CMake, pubspec πακέτα, `AppLockPolicy`/`LockGate`,
βιομετρικό/AUD-009, Firestore, prefs, routes, εξαγωγές, ειδοποιήσεις.
`ErrorApp` μένει εκτός `builder` (μόνο σταθερά μηνύματα).

## Τι καλύπτεται

- Android: screenshot, screen recording/`MediaProjection`, στιγμιότυπο Recents.
- Windows: Snipping Tool/OBS/ screen share (affinity), μικρογραφία taskbar.
- Web: κάλυμμα όταν η καρτέλα δεν είναι ορατή (OS screenshot δεν αποτρέπεται).

## Tests

- Νέο `privacy_shield_policy_test`: 8 cases (hidden/paused/resumed/inactive/detached).
- Νέο `privacy_shield_test`: ορατό child, κάλυμμα + μηδέν αλληλεπίδραση/semantics,
  αφαίρεση καλύμματος στην επιστροφή.
- `flutter analyze` 0/0/0 · `flutter test` **595/595**.
- Windows debug build: `GetWindowDisplayAffinity` επιστρέφει `0x00000011`
  (`WDA_EXCLUDEFROMCAPTURE`).

Device test: POCO X3 ✅ (build 2.3.26+33)

## Ρίσκα / σημειώσεις

- Το `inactive` (system dialogs, app switcher, αλλαγή παραθύρου) **δεν** καλύπτεται
  σκόπιμα — η εφαρμογή είναι ορατή· το `obscured` ακολουθεί το lifecycle, όχι το
  grace του `AppLockPolicy`.
- Στο Android σε `paused` ο engine δεν ζωγραφίζει frames· εκεί η εγγύηση είναι
  το `FLAG_SECURE`, όχι το Dart κάλυμμα.
- Το `WDA_MONITOR` (fallback) αφήνει μαύρο παράθυρο σε capture· σε Windows < 10
  2004 το `WDA_EXCLUDEFROMCAPTURE` συμπεριφέρεται επίσης ως monitor.
- Το `SetWindowDisplayAffinity` απαιτεί top-level hwnd της ίδιας διεργασίας — η
  κλήση γίνεται μετά το `window.Create` (όπου έχει οριστεί το handle).
- Ο χρήστης δεν μπορεί πλέον να τραβήξει screenshot/cast από την εφαρμογή —
  αποδεκτό (απόφαση 1Α).

## Τεκμηρίωση

`DESIGN.md` §1.1/§1.5 (version), §3.2 (νέα αρχεία), §8.7 (κάλυμμα ιδιωτικότητας),
§11 L37 (τι ισχύει πλέον). `error_list.md` AUD-017 → FIXED. `oldsessions.md` + κεφάλαιο 86.
