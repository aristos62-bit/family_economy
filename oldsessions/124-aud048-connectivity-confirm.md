# 124 — AUD-048: Online επιβεβαίωση & ψευδές confirmed offline στην εκκίνηση

**Ημερομηνία:** 2026-12-19 · **Έκδοση:** 2.4.20+60 · **Εύρημα:** AUD-048 ✅ FIXED

## Πλαίσιο

Το `ConnectivityService` ξεκινούσε με `_isOnline = false` και στο πρώτο online αποτέλεσμα
περίμενε 2s debounce πριν θέσει `_isOnline = true`. Όμως το `_initConnectivity` έθετε
αμέσως `_isInitialized = true`, άρα το `isConfirmedOffline` (`_isInitialized && !_isOnline`)
ήταν `true` για ~2″ ακόμη και με δίκτυο. Αν ο startup έλεγχος προγραμματισμένων έπεφτε σε
αυτό το παράθυρο, παραλειπόταν. Επιπλέον, σε race αλλαγών δικτύου ένα παλιό async confirm
μπορούσε να υπερισχύσει νεότερης κατάστασης, και async callbacks μετά το `dispose` μπορούσαν
να καλέσουν `notifyListeners`.

## Αποφάσεις

- **Λύση A — νέα κατάσταση `_isConfirmingOnline`:** `true` όσο εκκρεμεί το 2s debounce
  offline→online· `isConfirmedOffline => _isInitialized && !_isOnline && !_isConfirmingOnline`.
  Καμία νέα κατάσταση «unknown» στο UI/στις φραγές.
- **Generation guard `_statusRevision`:** κάθε αλλαγή/ακύρωση αυξάνει το revision· το
  `_confirmOnlineStatus(revision)` απορρίπτει stale αποτέλεσμα.
- **`_isDisposed` guard:** σε `_initConnectivity`/`_confirmOnlineStatus` ώστε να μη γίνεται
  ασύγχρονη εργασία/`notifyListeners` μετά το `dispose`.
- **Ειδοποιήσεις:** `notifyListeners` όταν αλλάζει η αναμονή (`_isConfirmingOnline`), με
  gate `_isInitialized`· καθαρισμός της αναμονής σε offline/αποτυχία confirm/αρχικό σφάλμα.
- **Tests:** προαιρετική ένεση `Connectivity` στον constructor για ελεγχόμενα scenarios.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/services/connectivity_service.dart` | `_isConfirmingOnline`, `isConfirmedOffline`, `_statusRevision` + `_confirmOnlineStatus(revision)`, `_isDisposed`, προαιρετικό `connectivity` στον constructor, ενημερώσεις `notifyListeners`. |
| `test/unit/core/services/connectivity_service_aud048_test.dart` | Νέο: 8 tests — αρχικό online/offline, unstable/error confirm, αρχικό σφάλμα, ακύρωση debounce, stale confirm race, listener ειδοποιήσεις. |
| `pubspec.yaml` | `2.4.19+59` → `2.4.20+60` (PATCH + build). |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0 errors / 0 warnings / 0 info).
- `flutter test` ✅ **1142/1142** (από **1134/1134**, +8 tests).
- `flutter build apk --debug` ✅ · `flutter build apk --release` ✅ (2.4.20+60).
- Device test: POCO X3 ✅ (build 2.4.20+60).

## Backups

- `backups/2026-12-19-aud048-connectivity/lib__core__services__connectivity_service.dart` — πριν την αλλαγή κώδικα.
- `backups/2026-12-19-aud048-debug-build/pubspec.yaml.bak` — πριν το version bump.
- `backups/2026-12-19-aud048-device-docs/` — πριν την ενημέρωση `error_list.md` / `oldsessions.md` / `DESIGN.md`.

## Εκκρεμότητες

- Κανένα ανοιχτό σημείο από το AUD-048.
- Ανεξάρτητα ανοιχτά: **E125/E126**, **E128** (P3), **E111** (χωρίς προτεραιότητα), **AUD-006-R4** (Low) και τα Info/Low του audit — βλ. `error_list.md`.
