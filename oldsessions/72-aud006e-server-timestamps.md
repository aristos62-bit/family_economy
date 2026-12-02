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
- **Νέο εύρημα (P2, προϋπάρχον, εκτός scope):** στο device test η αγορά καυσίμου έσβησε το `dimensions_by_type` του `settings/oil_tank` — το `purchase_card.dart:127` ξαναχτίζει το `TankSettings` χωρίς `dimensionsByType` και το merge γράφει `{}`. Καταγράφηκε στο `error_list.md`· το doc επαναφέρθηκε χειροκίνητα μετά το test.

### Device test

Εκτελέστηκε στις 2026-12-02 στο POCO X3 (`9593c01e`, Android, demo user, package `com.example.family_economy`, build 2.3.22 από `flutter build apk --debug`) με τα demo credentials (εκτός repo). Έλεγχος μέσω Firestore REST μετά από κάθε ενέργεια UI· screenshots/logs στο `device test/`.

| Ροή | Αποτέλεσμα |
|---|---|
| Budget create (Οικιακά 10 €) | ✅ `created_at` = `updated_at` = `2026-12-02T12:38:35.782Z` (server) |
| Budget edit (15 €) | ✅ `created_at` αμετάβλητο, `updated_at` = `12:41:19.129Z` |
| Budget soft delete | ✅ `updated_at` = `12:44:09.932Z`, `deleted=true` |
| stats4 auto-create | ✅ 17 νέα docs, `created_at` = `updated_at` = `12:49:03.545Z`, όλα `deleted=false` |
| Tags C/U/D | ✅ create `12:55:27.722Z` → edit `12:58:30.662Z` → delete `13:00:40.355Z`· `created_at` σταθερό |
| Transaction expense C/D | ✅ create `13:11:25.818Z` → delete `13:17:04.626Z`, `deleted=true`· υπόλοιπο λογαριασμού επανήλθε |
| Transfer C/D (2 legs) | ✅ create `13:20:11.264Z` → delete `13:24:48.481Z`, και τα 2 legs `deleted=true`· υπόλοιπα επανήλθαν |
| Scheduled expense C/D | ✅ create `13:37:08.921Z` → cancel `13:42:19.944Z`, `deleted=true`, `is_executed=false` |
| Notification C/U/D | ✅ create `13:54:13.642Z` → edit `13:57:23.455Z` → delete `13:59:15.271Z`· `scheduled_for` έμεινε client |
| Oil purchase | ✅ `created_at` ως Firestore `Timestamp` `14:09:04.702Z`· `purchase_date` έμεινε ISO string |
| Oil tank settings | ✅ `updated_at` server `14:09:04.834Z`· `last_purchase_date` έμεινε ISO string |
| Account create | ✅ `created_at` = `updated_at` = `14:25:17.393Z` |
| Account edit | ✅ `created_at` αμετάβλητο, `updated_at` = `14:26:46.809Z` |
| Account soft delete | ✅ `updated_at` = `14:27:29.713Z`, `deleted=true` |
| Logcat | ✅ **0** `PERMISSION_DENIED` σε όλη τη διάρκεια |

**Δεν εκτελέστηκαν σε συσκευή (καλύπτονται από analyze/unit tests):** νέος χρήστης/onboarding root create, βιομετρικά settings, offline create + reconnect, options info card, recurring notification spawn. Δεν βρέθηκε ένδειξη προβλήματος στις υπόλοιπες ροές.

**Καθαρισμός:** hard delete και των 9 test docs (budget, tag, notification, transaction, 2 transfer legs, scheduled, oil_purchase, account) + επαναφορά `settings/oil_tank` στις τιμές πριν το test (συμπεριλαμβανομένου του `dimensions_by_type`)· επαληθεύτηκε ότι το doc ταιριάζει 1:1 με το snapshot. Επαλήθευση baseline: accounts 11/4, transactions 120/57, budgets 326/18, tags 6/5 (active 5), notifications 6/0, oil_purchases 0· Alfa `current_balance=10300` (ίδιο με πριν το device test).

### Backups

- `backups/2026-12-02-aud006e/` — 16 αρχεία κώδικα/test + `error_list.md` + `oldsessions.md` (pre-αλλαγών).

### Αρχεία

- Επεξεργασία: 15 Dart αρχεία + `test/unit/models/budget_model_test.dart` (βλ. πίνακα)
- Docs: `error_list.md`, `oldsessions.md`, το παρόν κεφάλαιο
- **Χωρίς version bump · χωρίς αλλαγή rules/pubspec**
