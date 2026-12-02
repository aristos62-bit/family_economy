# Session 62 (2026-12-02) — AUD-006e: server-side timestamps

> **Κεφάλαιο 72/72** · **Ημερομηνία:** 2026-12-02 · **Σχετικά:** AUD-006 (SEC-006), AUD-006-R1/R3

### Πλαίσιο

Το τελευταίο υπο-βήμα του AUD-006: τα audit timestamps (`created_at` / `updated_at`, root `schema_updated_at` / `last_sync_at`) γράφονταν ακόμη από το ρολόι της συσκευής. Στόχος να τα σφραγίζει ο server, χωρίς αλλαγή `firestore.rules` και χωρίς να αγγίξουν οι ημερομηνίες που εκφράζουν επιχειρησιακό γεγονός.

Αποφάσεις χρήστη (όλες «όπως προτείνεις»):

| # | Απόφαση |
|---|---|
| 1Α | Budget create/update split: `toMap(forCreate:)` + `createUuids` + stats4 `forCreate: true`· το edit δεν στέλνει `created_at` |
| 2Α | Oil πλήρης εναρμόνιση σε Firestore `Timestamp` + `updated_at` στο `TankSettings.toMap` |
| 3Α | AUD-006-R1 μετατίθεται στο 006f |
| 4Α | Νέο unit test για το `BudgetModel.toMap` |

### Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/services/auth_service.dart` | Root create: `schema_updated_at`, `last_sync_at`, `created_at`, `updated_at` → `FieldValue.serverTimestamp()`· αφαίρεση τοπικού `now` |
| `lib/core/services/biometric_settings_service.dart` | `setEnabled` / `setMode` / `saveAll`: `updated_at` → serverTimestamp |
| `lib/services/onboarding_service.dart` | Root update + default account + κατηγορίες/υποκατηγορίες: `created_at`/`updated_at` → serverTimestamp |
| `lib/presentation/screens/accounts/accounts_page.dart` | Δημιουργία λογαριασμού: `created_at`/`updated_at` → serverTimestamp· το update έγραφε ήδη server |
| `lib/core/services/transactions_actions_service.dart` | Create income/expense + 2 legs transfer + transfer category: audit timestamps → serverTimestamp· `date` μένει client |
| `lib/services/scheduled_transactions_service.dart` | Create scheduled + 2 legs scheduled transfer + transfer category: audit timestamps → serverTimestamp· `scheduled_for_date` μένει client |
| `lib/providers/tags_provider.dart` | `toFirestore` (create-only), `updateTag`, `deleteTag`: `updated_at` → serverTimestamp· in-memory `updatedAt` μένει για optimistic UI |
| `lib/models/notification_model.dart` | `toMap` (create/spawn-only): `created_at`/`updated_at` → serverTimestamp· `delivered_at`/`read_at`/`dismissed_at`/`recurring_end_at` μένουν client |
| `lib/models/budget_model.dart` | `toMap({bool forCreate = false})`: `updated_at` πάντα server· `created_at` μόνο όταν `forCreate` |
| `lib/providers/budgets_provider.dart` | `saveBudgetBatch` με required `createUuids`· `toMap(forCreate: createUuids.contains(uuid))` και στα δύο write paths |
| `lib/presentation/screens/budget/input_budget_page.dart` | Χτίζει `createUuids` από τις νέες γραμμές (`row.existing == null`) με το ίδιο uuid του `BudgetModel` |
| `lib/presentation/screens/stats/stats4_budget_page.dart` | Τα 3 create-only `toMap` → `toMap(forCreate: true)` |
| `lib/presentation/screens/options/oil/purchase_card.dart` | `created_at` αγοράς → serverTimestamp (Timestamp, όχι ISO string)· `purchase_date` μένει ISO |
| `lib/presentation/screens/options/oil/tank_settings.dart` | Προσθήκη `updated_at` → serverTimestamp στο `toMap` |
| `lib/presentation/screens/options/oil_page.dart` | `updated_at` ρυθμίσεων → serverTimestamp· `last_purchase_date` μένει ISO |
| `test/unit/models/budget_model_test.dart` | +3 έλεγχοι: create έχει `created_at`/`updated_at` ως `FieldValue`, update δεν έχει `created_at`, `start_date`/`end_date` strings |

**Δεν άλλαξαν:** `firestore.rules`, `pubspec.yaml`, version, in-memory `DateTime` πεδία μοντέλων, parsers, UI/navigation, τα dead `toMap` των `accounts_provider`/`categories_provider`, η λογική `Schema.decide`.

**Domain ημερομηνίες που μένουν client:** `date`, `scheduled_for_date`, `purchase_date`, `last_purchase_date`, `last_usage_end_date`, `archived_at`, `delivered_at`/`read_at`/`dismissed_at`, `recurring_end_at`, `deleted_at`.

### Γιατί χρειάστηκε το budget split

Το `SetOptions(merge: true)` δεν ξεχωρίζει create από update. Οι κανόνες απαιτούν `created_at` στο create και το απαγορεύουν στο update (E106 / `DESIGN.md` §8.9). Άρα:

- νέο budget → `toMap(forCreate: true)` → `created_at` + `updated_at` serverTimestamp,
- υπάρχον budget → `toMap()` → μόνο `updated_at`, ώστε το merge να μην αγγίξει το αρχικό `created_at`.

Το `input_budget_page` ξέρει ποιες γραμμές είναι νέες από το `plan.rows` (`existing == null`) και περνά το αντίστοιχο `createUuids`.

### Quality gates

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze` | ✅ No issues found (11.8s) |
| `flutter test` | ✅ **464/464** (461 + 3 νέα) |
| Rules tests | Δεν ξανατρέχτηκαν — `firestore.rules` αναλλοίωτο (114/114 από 006d) |

### Ρίσκα / παρατηρήσεις

- **AUD-006-R1** ⏳: δύο ταυτόχρονες πρώτες συνδέσεις — το `created_at` παραμένει immutable· μετατίθεται στο 006f.
- **Budget merge-create edge:** αν ένα budget doc λείπει server-side πριν το save (hard delete/cleanup race), το merge-create απορρίπτεται επειδή λείπει `created_at` — αποτυγχάνει κλειστά.
- **Pending sentinels:** το `ensureUserDocument` επιστρέφει το payload με `FieldValue`· οι callers διαβάζουν μόνο currency/security flags/`schema_version`, όχι timestamps.
- **Νέο εύρημα (P3, εκτός scope):** το «Τελευταίος συγχρονισμός» (`options_page.dart:1461`) δείχνει την ημερομηνία δημιουργίας· το `last_sync_at` γράφεται μόνο στο root create. Καταγράφηκε στο `error_list.md`.

### Device test

Εκτελείται μετά το commit/push στο POCO X3 (`9593c01e`) με τα demo credentials (εκτός repo): νέος χρήστης/onboarding, budget create + edit (το `created_at` μένει αμετάβλητο), stats4 auto-create, tags C/U/D, notification C/U/D + recurring spawn, oil purchase/settings, account create/update, transaction/transfer/scheduled create, offline create + reconnect, options info card.

### Backups

- `backups/2026-12-02-aud006e/` — 16 αρχεία κώδικα/test + `error_list.md` + `oldsessions.md` (pre-αλλαγών).

### Αρχεία

- Επεξεργασία: 15 Dart αρχεία + `test/unit/models/budget_model_test.dart` (βλ. πίνακα)
- Docs: `error_list.md`, `oldsessions.md`, το παρόν κεφάλαιο
- **Χωρίς version bump · χωρίς αλλαγή rules/pubspec**
