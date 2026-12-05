# 85 — AUD-009: βιομετρικό ενεργό, fallback κωδικού ανά συσκευή

**Ημερομηνία:** 2026-12-05 · **Έκδοση:** `2.3.25+32` · **Εύρημα:** AUD-009 (SEC-009, Low) → ✅ FIXED

## Απόφαση

Με ενεργό βιομετρικό η είσοδος γίνεται πάντα όπως σήμερα όπου η συσκευή **μπορεί
πραγματικά** να ρωτήσει βιομετρικό. Όπου δεν μπορεί (Web, Windows χωρίς Hello,
hardware χωρίς enrollment) ο χρήστης δίνει τον κωδικό **μία φορά ανά συσκευή**
και η συσκευή τον θυμάται. Η ρύθμιση `on_demand` αφαιρέθηκε — άρα το AUD-009
(«`on_demand` δεν κλειδώνει ποτέ») δεν υπάρχει πλέον ως κατάσταση.

| Απόφαση | Επιλογή |
|---|---|
| Μορφή «νέας σύνδεσης» χωρίς βιομετρικό | Μόνο κωδικός (reauth), μέσω γενικευμένου διαλόγου — χωρίς email |
| Διάρκεια μνήμης συσκευής | Χωρίς λήξη· επιβιώνει σε αποσύνδεση· σβήνεται σε αλλαγή κωδικού & διαγραφή |
| Offline + χωρίς σημάδι | Fail-closed με καθαρό μήνυμα, «Ξανά»/«Αποσύνδεση» |
| AUD-009 | Αφαίρεση `on_demand`· χωρίς χειροκίνητο κλείδωμα |

## Αλλαγές

| Αρχείο | Τι άλλαξε |
|---|---|
| `core/utils/app_lock_policy.dart` | Χωρίς `modeAlways`/`modeOnDemand`/`mode`· νέο `requiresPasswordFallback(enabled, available, trusted)` + κείμενα fallback |
| `core/utils/biometric_settings_policy.dart` | `requiresAuthentication(fromEnabled, toEnabled)` μόνο disable· κείμενα διαλόγου κωδικού |
| `core/services/biometric_settings_service.dart` | `BiometricSettings` χωρίς `mode`· `load` αγνοεί legacy `biometric_mode`· διαγραφή `setMode`· `saveAll` γράφει μόνο `fingerprint_enabled`+`updated_at` |
| `core/services/session_lock_service.dart` | Χωρίς mode σε `shouldLock`, `_baseConditionsMet`, logs |
| `core/services/biometric_auth_service.dart` | `isAvailable()` = `canCheckBiometrics` **και** enrolled (Windows: Hello)· try/catch → σημερινό αποτέλεσμα |
| `core/services/trusted_device_service.dart` (**νέο**) | Singleton, injectable prefs, timeout 2s, best-effort· `trusted_device_{uid}` ISO-8601 UTC· `isTrusted`/`markTrusted`/`clear` |
| `core/utils/session_cleanup_policy.dart` | `isUserScopedKey` αναγνωρίζει `trusted_device_{uid}` → διαγράφεται με τη διαγραφή λογαριασμού |
| `core/widgets/account_password_dialog.dart` | Προαιρετικός τίτλος/μήνυμα/label/κουμπιά + async validator με inline σφάλμα· η `show()` κρατά **ίδια** συμπεριφορά/επιστροφή |
| `presentation/auth/app_start.dart` | Gate: available → `clear` + βιομετρικό· αλλιώς `isTrusted` → κωδικός μία φορά + `markTrusted`· ακύρωση → fail-closed μήνυμα |
| `presentation/auth/login_page.dart` | Μετά το login: attach μόνο `enabled`· sync σημαδιού (available → `clear`, αλλιώς `markTrusted`) |
| `presentation/screens/options/options_page.dart` | Αφαίρεση «Πότε να ζητείται;»/`_mode`/`_initialMode`· απενεργοποίηση χωρίς βιομετρικό → επιβεβαίωση με κωδικό + revert/inline |
| `presentation/screens/options/change_password_page.dart` | Μετά την `updatePassword` → `TrustedDeviceService.clear(uid)` |
| `core/services/auth_service.dart` | Το create payload δεν γράφει πλέον `biometric_mode` |

`firestore.rules`: **καμία αλλαγή** — το legacy πεδίο επιτρέπεται μόνο με τιμή
και δεν ξαναγράφεται· δεν έγινε deploy.

## Tests

- Ενημέρωση `app_lock_policy_test` (χωρίς mode + 4 συνδυασμοί fallback),
  `biometric_settings_policy_test` (μόνο disable).
- Νέο `trusted_device_service_test` (isTrusted/mark/clear/ανά uid/κενό uid/
  σφάλμα/υπέρβαση 2s).
- `session_cleanup_policy_test`: `trusted_device_{uid}` per-uid, άλλου uid όχι.
- `account_password_dialog_test`: γενικευμένος διάλογος (λάθος κωδικός inline,
  επιτυχία, κενός χωρίς κλήση validator, άκυρο).
- `flutter analyze` 0/0/0 · `flutter test` **584/584**.

## Ρίσκα / σημειώσεις

- Χρήστες με `on_demand` στο Firestore θα βλέπουν πλέον βιομετρικό σε κάθε
  εκκίνηση/resume — είναι το ζητούμενο της αφαίρεσης.
- Windows: αν το `getAvailableBiometrics()` επιστρέφει κενό ενώ υπάρχει Hello,
  ο χρήστης πέφτει στο fallback κωδικού (ασφαλές, όχι ιδανικό)· κλείνει με
  device test. Το try/catch κρατά το σημερινό αποτέλεσμα σε σφάλμα.
- Πρώτη είσοδος offline σε συσκευή χωρίς σημάδι: μπλοκάρει fail-closed με
  καθαρό μήνυμα (απόφαση 3Α).
- Λογαριασμός χωρίς email: το reauth κωδικού δεν εφαρμόζεται (δεν υπάρχει
  τέτοια ροή σήμερα).
- Το POCO X3 έχει καταχωρημένο δακτυλικό, άρα στο device test εκτελέστηκε η
  βιομετρική διαδρομή· το fallback κωδικού (συσκευή χωρίς βιομετρικό) καλύπτεται
  από τα unit/widget tests, όχι από τη συσκευή.
- Δεν χρειάστηκε widget test του `AppStart` (απαιτεί ζωντανό Firebase Auth)·
  η λογική του gate καλύπτεται από τα policy/service tests και τον διάλογο.

## Τεκμηρίωση

`DESIGN.md` §1.1/§1.5.2/§1.5.3 (version), §3.2 (νέο service), §4.3 (βήματα 3–4),
§5.8 (`trusted_device_{uid}`), §6.2/§7.1 (legacy `biometric_mode`), §8.7
(βιομετρικά). `error_list.md` AUD-009 → FIXED. `oldsessions.md` + κεφάλαιο 85.

Device test: POCO X3 ✅ (build 2.3.25+32)
