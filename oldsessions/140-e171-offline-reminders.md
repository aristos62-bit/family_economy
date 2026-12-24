# 140 — E171: offline-first υπενθυμίσεις, atomic spawn & startup reschedule

**Ημερομηνία:** 2026-12-24 · **Έκδοση:** 2.4.32+72 · **Ευρήματα:** E171 ✅ FIXED · νέο L58 (`DESIGN.md`)

## Πλαίσιο

- **E171 (επιβεβαιώθηκε):** `NotificationsProvider.createNotification`/`updateNotification` περίμεναν το Firestore `set`/`update`, που offline δεν ολοκληρώνεται → ο διάλογος ημέρας «κόλλαγε» και ο `_syncNotificationsFromProvider` (σύγκριση μόνο μήκους/IDs) δεν έβλεπε αλλαγές.
- Ίδιο μπλοκάρισμα σε `skipRecurringOccurrence` (σειριακό spawn: update τρέχοντος → await → set επόμενου), `markAsDelivered`/catch-up/auto-engine, με `serverTimestamp` σε `delivered_at`/`dismissed_at` (τοπικό snapshot δεν έδειχνε αμέσως delivered), χωρίς guards διπλού spawn/rollback, και startup reschedule πίσω από το catch-up.
- Τοπικός προγραμματισμός ειδοποίησης καλούνταν μετά από await Firestore → offline δεν γινόταν ποτέ.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/providers/notifications_provider.dart` | Injectable `db`/`commitBatch`/`notificationsService`/`writeTimeout` (default 3s) + lazy `_db`. Όλα τα CRUD μέσω `_commitBatch` + `awaitWriteOutcome` → records `({WriteOutcomeResult result, bool localScheduleFailed})`· validation exceptions πριν από κάθε write· `create`/`update`/`delete`/`deleteRecurringSeries`: best-effort τοπικός προγραμματισμός/ακύρωση μετά την έναρξη του write, rollback σε denied/failed, `localScheduleFailed` σε αποτυχία χωρίς abort/cancel/rethrow· `deleteRecurringSeries` chunks ≤450 με παράλληλα commits. Atomic `WriteBatch` σε `skipRecurringOccurrence`/`markAsDelivered`: ανάγνωση `current`, guard `current == null || deliveredAt != null || deleted` → `WriteOutcomeResult.empty()`, lock `_catchUpInProgress` ανά uuid, `delivered_at`/`dismissed_at`/`deleted` = `Timestamp.now()`, set επόμενης εμφάνισης στο ίδιο batch (stop condition → μόνο τρέχον), rollback τοπικά σε denied/failed. `markAsDelivered`/catch-up/auto-engine χωρίς αναμονή server (`unawaited(_finishDeliverOccurrence)`), μόνο το «Μόνο αυτό» περιμένει outcome ≤`writeTimeout`. Startup: πρώτα diff-reschedule γνωστών μελλοντικών, μετά catch-up· `_autoRecurringInitialTimer` cancel στο `dispose`. |
| `lib/core/utils/message_policy.dart` | Νέο `notificationNotScheduled` («Η υπενθύμιση αποθηκεύτηκε, αλλά δεν προγραμματίστηκε ειδοποίηση. Ελέγξτε τις άδειες ειδοποιήσεων.»). |
| `lib/models/notification_model.dart` | Νέο `hasSameContent(NotificationModel other)` (+ `_sameMoment`/`_sameMomentOrNull`): σύγκριση ουσιαστικών πεδίων χωρίς `createdAt`/`updatedAt` (pending `serverTimestamp` → ψευδο-αλλαγή). |
| `lib/services/notifications_service.dart` | `@visibleForTesting NotificationsService.forTesting()` για fake subclass στα tests. |
| `lib/presentation/screens/calendar/calendar_page.dart` | `_showOutcomeNotice` (`WriteOutcomeResult` → priority: partial/denied/failed error, `localScheduleFailed` warning, queued info/native & warning/Web μέσω `MessagePolicy.queuedMessage(isWeb: kIsWeb, verification: false)`, confirmed success)· `_addNotification`/`_editNotification`/`_deleteNotification` (one/series/non-recurring) χειρίζονται records· `_syncNotificationsFromProvider` συγκρίνει ανά uuid με `hasSameContent`· χωρίς `AppMessenger` (E170 guard). |
| `test/unit/providers/notifications_provider_test.dart` | Νέο (14 tests): FakeFirebaseFirestore + `Completer` `commitBatch` + fake `NotificationsService` — queued offline, local schedule failure/denied rollback, validation πριν write, atomic spawn ενός commit, `markAsDelivered` μη-blocking, stop condition, guards delivered/unknown/double-tap lock, skip denied rollback, startup diff-reschedule πριν catch-up χωρίς server, series delete. |
| `test/unit/models/notification_model_test.dart` | Νέο (4 tests): `hasSameContent` αγνοεί audit timestamps, ανιχνεύει αλλαγές πεδίων/nullable deliveredAt/recurring. |
| `test/unit/core/messaging/l11_guard_test.dart` | Νέο E171 test markers (`_showOutcomeNotice`, `hasSameContent`, `awaitWriteOutcome`, `_commitBatch`, `Timestamp.now()`, `localScheduleFailed`, `forTesting`, χωρίς `AppMessenger` στο calendar, σειρά permissions πριν catch-up). |
| `pubspec.yaml`, `DESIGN.md`, `error_list.md`, `oldsessions.md` | `2.4.31+71` → `2.4.32+72`· §5.2 `NotificationsProvider`, §5.1/L1 μετρητές `FirebaseFirestore.instance` 51→40 (providers 20→9), §11 νέο **L58** (δύο συσκευές ταυτόχρονα offline)· E171 ✅ FIXED, μετρητές 10→9 ανοιχτά, κεφάλαιο 140. |

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test` → **1373/1373** (+19 tests).
- `flutter build apk --debug` → ✅ `build\app\outputs\flutter-apk\app-debug.apk` (`2.4.32+72`).
- Καμία αλλαγή σε `firestore.rules`/schema/πακέτα/αρχιτεκτονική.

## Device test

- Device test: POCO X3 ✅ (build 72)

## Εκκρεμότητες

- Ανοιχτά συνολικά **9**: 5 από τα 33 του audit + **AUD-006-R4** (Low) + **E161** + **E163** + **E169** (candidate)· βλ. `error_list.md`.
- Νέος περιορισμός **L58** (`DESIGN.md` §11): δύο συσκευές ταυτόχρονα offline μπορούν να παράγουν διπλή επόμενη εμφάνιση της ίδιας σειράς (χωρίς server-side uniqueness).

## Backups

- `backups/2026-12-24-e171-offline-reminders/` — `notifications_provider.dart`, `calendar_page.dart`, `notification_model.dart`, `notifications_service.dart`, `message_policy.dart`, `l11_guard_test.dart`, `pubspec.yaml`, `error_list.md`, `DESIGN.md`, `oldsessions.md` (πριν τα edits).
