# 137 — E167: σειρά εκκίνησης `_setupOfflineReconciler`

**Ημερομηνία:** 2026-12-23 · **Έκδοση:** 2.4.29+69 · **Ευρήματα:** E167 ✅ FIXED

## Πλαίσιο

- Το E120 (2.4.11+51) στήνει τον reconciler (`ConnectivityService.onConfirmedOnline` + `authStateChanges` → `OfflineTransactionReconciler`) αμέσως μετά το Firebase init, **πριν** από τα Firestore `Settings`, το `runStartupCleanup`, το `clearPersistence` (Web) και το `setLoggingEnabled`.
- Έτσι ένα `onConfirmedOnline`/auth event μπορούσε θεωρητικά να αγγίξει Firestore πριν ρυθμιστούν τα settings/καθαριστεί η cache· το σφάλμα καταγράφεται μόνο με log.
- Μετά τη μετακίνηση δεν χάνεται reconciliation: αν ο χρήστης είναι ήδη online, ο νέος auth listener εκπέμπει αμέσως τον τρέχοντα χρήστη (native + Web `yield currentUser`), άρα καλείται `reconcileIfSignedIn`.

## Αλλαγή

- `lib/main.dart`: αφαιρέθηκαν οι 3 γραμμές μετά το `DebugConfig.startup("Firebase initialized")` (σχόλιο/κλήση/κενή) και προστέθηκαν 5 γραμμές (κενή + 3 σχόλια E120/E167 + κλήση) μετά το `DebugConfig.startup("Firestore configured")`.
- Νέα θέση κλήσης: **γραμμή 309** (block `305–309`)· η `_reconcilerWired` (μία φορά ανά διεργασία) και το `resetStartupForTest` μένουν ως έχουν.
- `DESIGN.md`: ευθυγράμμιση §4.1 (πίνακας βημάτων 1–14 με πραγματικές γραμμές + νέα γραμμή **11α** `305–309`), σημείωση E120 (βήμα 11α — E167, guard test), αναφορές `main.dart` (§4.4, §5.9, §6.2, §8.5, §11 L36), έκδοση §1 (`2.4.29+69`).
- `error_list.md`: E167 κλειστό.

## Guard test

- Νέο `test/unit/core/startup/main_startup_order_test.dart`: ελέγχει ότι η μοναδική κλήση `_setupOfflineReconciler(connectivityService);` βρίσκεται μετά από `FirebaseFirestore.instance.settings = Settings(`, `SessionCleanupService.instance.runStartupCleanup(`, `await _clearLegacyWebCacheIfNeeded();` και `FirebaseFirestore.setLoggingEnabled(` και πριν το `DebugConfig.startup("runApp starting");` (όχι το πρώτο `runApp(` του `ErrorApp`).
- Πριν τη μετακίνηση απέτυχε αναμενόμενα (`Expected <9331>, Actual <10554>` στο `Settings(`)· μετά περνά.

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test` → **1351/1351**.
- `flutter build apk --debug` → ✅ `app-debug.apk` (`2.4.29+69`).
- Device test: POCO X3 ✅ (build 69).

## Backups

- `backups/2026-12-23-e167-offline-reconciler-order/` — `main.dart`, `pubspec.yaml`, `error_list.md`, `DESIGN.md`, `oldsessions.md` πριν την αλλαγή.
- `backups/2026-12-23-e167-docs-alignment/` — docs (`DESIGN.md`, `error_list.md`, `oldsessions.md`, `AGENTS.md`, `README.md`, κεφάλαιο 137) πριν τη διόρθωση διατύπωσης/ευθυγράμμιση.
