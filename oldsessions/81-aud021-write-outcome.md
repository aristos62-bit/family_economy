# Session 81 (2026-12-03) — AUD-021: αληθινή έκβαση εγγραφών κινήσεων

> **Κεφάλαιο 81/81** · **Ημερομηνία:** 2026-12-03 · **Έκδοση:** `2.3.23+30` · **Εύρημα:** AUD-021/SEC-021

## Στόχος

Να μη δείχνεται «Η κίνηση αποθηκεύτηκε» πριν επιβεβαιώσει ο server.
Η UI περιμένει την πραγματική έκβαση και διαλέγει μήνυμα/reset ανάλογα.

## Αποφάσεις

1. **1Α:** καλύπτονται create, scheduled create, edit, delete. Εκτός:
   reschedule/cancel από αρχική και cancel από τη σελίδα προγραμματισμένων.
2. **2Α:** αναμονή έως 3 s με spinner· reset μόνο σε confirmed/queued·
   η φόρμα μένει ανέπαφη σε denied/failed.
3. **3Α:** καθυστερημένη άρνηση μετά το timeout → μόνο log (τεκμηριωμένο
   residual).
4. **4Α:** ένα γενικό μήνυμα «καταχωρήθηκε τοπικά»· επανάχρηση
   `writeDenied`/`actionError`.

## Αλλαγές

- Νέο `lib/core/utils/write_outcome.dart` (pure Dart):
  - enum `WriteOutcome { confirmed, queued, denied, failed }`.
  - `awaitWriteOutcome(write, timeout: 3s, onLateError)` — δεν κάνει
    Firestore κλήσεις· ταξινομεί με `UserDocPolicy.writeErrorKind`.
  - timeout → `queued` (η εγγραφή μπορεί να είναι στην ουρά)·
    offline codes → `queued`· `permission-denied` → `denied`· άλλο → `failed`.
  - late error callback (default: `DebugConfig.print`, χωρίς ποσά/IDs).
- `lib/core/utils/message_policy.dart`: νέο `writeQueued`.
- `transaction_entry_details_step.dart`:
  - immediate create: await outcome → μήνυμα → reset μόνο σε confirmed/queued.
  - scheduled create: αφαιρέθηκε το background fire-and-forget + outer timeout·
    await outcome με το ίδιο pattern.
  - `_SaveButton` → stateful με τοπικό `_isSaving`, spinner + «Αποθήκευση...»,
    guard διπλού tap· αφαίρεση νεκρών `onSaveStart`/`onSaveComplete`.
  - κοινό `_showOutcomeMessage` (success/info/error).
- `transactions_show_page.dart`:
  - delete/edit: await outcome πριν το μήνυμα· success μόνο σε confirmed·
    info σε queued· rollback + error σε denied/failed.
  - νέο `_showInfoSnack` (ίδιο scaffold messenger key).
- Tests: `test/unit/core/utils/write_outcome_test.dart` — **11 νέα**.
- Docs: `DESIGN.md` §3 (νέο util), `error_list.md` AUD-021 → ✅ FIXED,
  `oldsessions.md`.
- **Καμία αλλαγή έκδοσης:** `2.3.23+30`.

## Τι δεν άλλαξε

- `TransactionsActionsService`, `ScheduledTransactionsService`,
  `firestore.rules`, schema, indexes, providers.
- Καμία νέα εξάρτηση.

## Edge cases

- **Timeout 3 s:** η εγγραφή συνεχίζει· τυχόν μεταγενέστερο σφάλμα δεν αλλάζει
  το UI — μόνο log. Αν ήταν denial, η εγγραφή δεν έγινε και η τοπική ουρά
  μπορεί να την κρατήσει μέχρι να απορριφθεί· residual του 3Α.
- **Queued:** μήνυμα πληροφορίας (όχι success), reset φόρμας, η κίνηση
  εμφανίζεται από το cache.
- **Denied/failed:** κανένα reset· ο χρήστης βλέπει error και μπορεί να
  διορθώσει/επαναλάβει.
- **Delete/edit:** το optimistic UI μένει σε confirmed/queued· rollback μόνο
  σε denied/failed.
- Οι ροές εκτός 1Α δεν άλλαξαν.

## Quality gates

- `flutter analyze`: **No issues found**.
- `flutter test`: **539/539** (528 + 11 νέα).
- `flutter build apk --debug`: ✅ (build 2.3.23+30).
- `firestore.rules`: χωρίς αλλαγή.

## Device test

Device test: POCO X3 ✅ (build 2.3.23+30)

## Ανοιχτά

- **AUD-022** (SEC-022) — επόμενο Medium στη σειρά audit.

## Backups

`backups/2026-12-03-aud021-write-outcome/` — `transaction_entry_details_step.dart`,
`transactions_show_page.dart`, `message_policy.dart`, `DESIGN.md`,
`error_list.md`, `oldsessions.md`.

## Αρχεία

- `lib/core/utils/write_outcome.dart` (νέο)
- `lib/core/utils/message_policy.dart`
- `lib/presentation/screens/transactions/transaction_entry_details_step.dart`
- `lib/presentation/screens/transactions/transactions_show_page.dart`
- `test/unit/core/utils/write_outcome_test.dart` (νέο)
- `DESIGN.md`, `error_list.md`, `oldsessions.md`
