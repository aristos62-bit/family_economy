# Session 59b (2026-12-01) — Βιομετρικά: επιβεβαίωση στην απενεργοποίηση & overflow dialog

> **Κεφάλαιο 69/69** · **Ημερομηνία:** 2026-12-01 · **Σχετικά:** — (χωρίς ID, όπως ζητήθηκε)

### Πλαίσιο

Κατά το device test E110 (POCO X3, landscape) εμφανίστηκε `BOTTOM OVERFLOWED BY 30 PIXELS`
στο dialog «Βιομετρική Ταυτοποίηση». Από έλεγχο του κώδικα προέκυψε και κενό ασφαλείας:
η απενεργοποίηση των βιομετρικών δεν ζητούσε ταυτοποίηση, άρα όποιος έπιανε τη συσκευή
με την εφαρμογή ανοιχτή μπορούσε να αφαιρέσει την προστασία.

### Αιτία

- Το `authenticate` καλούνταν μόνο στο `if (value)` της `_toggleEnabled` (ενεργοποίηση).
- Η `_save` έγραφε απευθείας `fingerprint_enabled=false` χωρίς έλεγχο.
- Το dialog ήταν σταθερό `Column`· σε χαμηλό landscape παράθυρο το περιεχόμενο υπερχείλιζε.

### Κανόνας

Το Save απαιτεί ταυτοποίηση όταν η αλλαγή **αδυνατίζει** την προστασία:

| Από | Προς | Ταυτοποίηση |
|---|---|---|
| ανενεργά | οτιδήποτε | ❌ (δεν υπάρχει προστασία) |
| ενεργά | ανενεργά | ✅ |
| ενεργά `always` | `on_demand` | ✅ |
| ενεργά `on_demand` | `always` | ❌ (ενίσχυση) |
| ανενεργά | ενεργά | ❌ στο Save (το switch ζητά ήδη) |

- Αν η συσκευή δεν έχει διαθέσιμο βιομετρικό, η αλλαγή επιτρέπεται: το app lock δεν
  ενεργοποιείται ούτως ή άλλως (E109).
- Σε ακύρωση/αποτυχία: καμία εγγραφή, επαναφορά switch/mode στις αρχικές τιμές, inline μήνυμα.
- Σε επιτυχία: `SessionLockService.markAuthenticated()` πριν την αποθήκευση (να μη μετρηθεί
  το system prompt ως απουσία).

### Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/biometric_settings_policy.dart` | Νέο: `requiresAuthentication(fromEnabled, fromMode, toEnabled, toMode)` + σταθερές `modeAlways`/`modeOnDemand`, `confirmReason`, `cancelledMessage` |
| `lib/presentation/screens/options/options_page.dart` | Αρχικές τιμές `_initialEnabled`/`_initialMode`· νέα ροή `_save`· revert σε αποτυχία· `_inlineError` + scroll στο μήνυμα· νέο layout `Flexible` + `SingleChildScrollView` (σταθερός τίτλος/κουμπιά) |
| `test/unit/core/utils/biometric_settings_policy_test.dart` | 8 tests |

Χωρίς version bump. Χωρίς καθολικό `dart format` στο `options_page.dart` (θόρυβος σε
προϋπάρχον formatting)· μορφοποιήθηκαν μόνο τα νέα αρχεία.

### Quality gates

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze` | ✅ 0 errors / 0 warnings / 0 info |
| `flutter test` | ✅ **461/461** (453 + 8 νέα) |
| `flutter build apk --debug` + install | ✅ `2.3.22` |

### Device test (POCO X3 `9593c01e`, `2.3.22+29`)

| # | Έλεγχος | Αποτέλεσμα |
|---|---|---|
| 1 | Dialog σε landscape | ✅ χωρίς `BOTTOM OVERFLOWED`· το μεσαίο τμήμα σκρολάρει (`bio_05`, `bio_07`, `bio_19`) |
| 2 | Απενεργοποίηση → Αποθήκευση | ✅ ζητήθηκε ταυτοποίηση (`bio_15`: `Authentication required`) |
| 3 | Ακύρωση | ✅ switch πίσω στο «Ενεργό» + inline μήνυμα (`bio_16`, `bio_20`) |
| 4 | `always` → `on_demand` → Αποθήκευση | ✅ ζητήθηκε ταυτοποίηση (`bio_24`) |
| 5 | Ακύρωση | ✅ mode πίσω σε «Κάθε φορά» + μήνυμα (`bio_25`) |
| 6 | Επιτυχής ταυτοποίηση | ⏳ δεν εκτελέστηκε — απαιτεί φυσικό δακτυλικό· καλύπτεται από unit tests |

Οι ρυθμίσεις του demo λογαριασμού επανήλθαν (`fingerprint_enabled=false`,
`biometric_mode=always`). Η προσωρινή αλλαγή σε `true` έγινε μόνο για το device test.
Καθαρίστηκαν `/sdcard/bio*`, επανήλθε η περιστροφή και το app έκλεισε.

> **Σημείωση (01/12/2026):** Ο έλεγχος #6 εκτελέστηκε χειροκίνητα από τον χρήστη στη
> συσκευή: το prompt εμφανίστηκε, η ταυτοποίηση με δακτυλικό ολοκληρώθηκε και η
> αποθήκευση έγινε κανονικά, χωρίς διπλο-κλείδωμα. Το ⏳ της γραμμής #6 και η σχετική
> εκκρεμότητα παρακάτω **καλύπτονται πλέον**.

### Εκκρεμότητες

- **Καμία ενεργή** στο `error_list.md` — το overflow και το κενό διορθώθηκαν εδώ χωρίς ID,
  όπως ζητήθηκε.
- Το prompt της απενεργοποίησης εμφανίζεται· η πλήρης επιτυχής διαδρομή (αποθήκευση μετά
  από δακτυλικό) δεν δοκιμάστηκε σε device.

### Backups

`backups/options_page_biometric_20261201_151324.bak` · `backups/oldsessions_20261201_165811.bak`

### Αρχεία

- Νέα: `lib/core/utils/biometric_settings_policy.dart`, `test/unit/core/utils/biometric_settings_policy_test.dart`
- Επεξεργασία: `lib/presentation/screens/options/options_page.dart`
- Docs: `oldsessions.md`, το παρόν κεφάλαιο
- Device test: screenshots/logs `bio_*` στο `device test/` (untracked, όπως τα προηγούμενα)

**Commit:** `f25fa49` (κώδικας) · `d3c250a` (docs κεφάλαιο 69)
