# 117 — E146: ψευδές offline banner στα «Στατιστικά από Tags»

**Ημερομηνία:** 2026-12-17 · **Έκδοση:** 2.4.16+56 (χωρίς bump) · **Εύρημα:** E146 ✅ FIXED

## Πλαίσιο

Κατά την είσοδο στα «Στατιστικά από Tags» με ενεργή σύνδεση δικτύου εμφανιζόταν για λίγο το banner «Εκτός σύνδεσης – χρήση τοπικών δεδομένων» (και εικονίδιο `cloud_off`) και μετά εξαφανιζόταν.

Αιτία:

- Το `options_page.dart` δημιουργούσε **νέο** `ConnectivityService()` μέσα στο τοπικό `MultiProvider` της διαδρομής «Στατιστικά από Tags» (και αντίστοιχα στο «Στόχος Εξοικονόμησης»), αντί να χρησιμοποιεί το global instance που έχει ήδη αρχικοποιηθεί στο startup (`main.dart`, `prepareStartup`).
- Το νέο `ConnectivityService` ξεκινά με `_isOnline = false`, άρα `isOffline == true` μέχρι να ολοκληρωθεί το async `checkConnectivity()` και το 2s debounce μετάβασης offline→online (`_confirmOnlineStatus`), οπότε και ειδοποιεί `notifyListeners`.
- Το `TagStatsPage` χρησιμοποιεί `connectivity.isOffline` για το banner (`_buildOfflineBanner`), το εικονίδιο header και τον έλεγχο κατά τη δημιουργία αναφοράς (snackbar «Εκτός σύνδεσης…»).
- Άρα το μήνυμα ήταν false positive από το προσωρινά offline νέο instance και έσβηνε μόλις επιβεβαιωνόταν το online.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/presentation/screens/options/options_page.dart` | Στις διαδρομές «Στόχος Εξοικονόμησης» και «Στατιστικά από Tags»: `ChangeNotifierProvider(create: (_) => ConnectivityService())` → `ChangeNotifierProvider<ConnectivityService>.value(value: context.read<ConnectivityService>())`, ώστε να επαναχρησιμοποιείται ο έτοιμος global service. |

Δεν άλλαξαν οι κανόνες του `ConnectivityService` (debounce/έλεγχοι) ούτε schema/rules/providers δεδομένων. Και οι δύο διαδρομές σταθεροποιήθηκαν ώστε να μη δημιουργούν νέο instance.

## Quality gates

- `flutter analyze` ✅ **No issues found** (0 errors / 0 warnings / 0 info).
- `flutter test` ✅ **1030/1030**.
- `git diff --check` ✅ καθαρό.
- Καμία αλλαγή έκδοσης (`2.4.16+56`).

## Backups

`backups/options_page_20261217_offlineflash.bak`, `backups/error_list.md_20261217_offlineflash.bak`, `backups/oldsessions.md_20261217_offlineflash.bak`. Κανένα credentials/secret σε backups ή repo.

## Εκκρεμότητες

- Οπτικός έλεγχος από τον χρήστη: είσοδος στα «Στατιστικά από Tags» με δίκτυο → κανένα στιγμιαίο offline banner· έλεγχος και πραγματικής απώλειας σύνδεσης.
- Δεν εκτελέστηκε device test ή build σε αυτό το session.

## Device test

Device test: POCO X3 ✅ (build 2.4.16+56)
