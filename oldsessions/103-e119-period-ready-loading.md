# 103 — E119: readiness περιόδου μετά το άνοιγμα με cache

**Ημερομηνία:** 09/12/2026 · **Έκδοση:** `2.4.9+49` · **Τύπος:** PATCH (bug fix)

## Πρόβλημα

Μετά το E118, το `TransactionsProvider.isPeriodReady(period, start, end)` επέστρεφε
`true` όταν υπήρχαν listener + cache + ίδιο range. Μετά το κλείσιμο του τελευταίου
lease ο listener σταματά αλλά το cache μένει (σκόπιμα, για άμεση εμφάνιση).
Στο επόμενο άνοιγμα της περιόδου δημιουργούνταν νέος listener με
`_loadingStates[period] = true`, αλλά το `isPeriodReady` αγνοούσε τόσο το loading
όσο και το σφάλμα. Έτσι το `budget_page` μπορούσε να συγχρονίσει Spent από το
παλιό cache πριν φτάσει το πρώτο snapshot της νέας συνδρομής.

## Διόρθωση

Στο `lib/providers/transactions_provider.dart` το `isPeriodReady` ελέγχει πλέον
πρώτα:

1. `isLoadingPeriod(period)` → `false`
2. `getErrorForPeriod(period) != null` → `false`
3. τους υπάρχοντες ελέγχους listener / cache / range

Η σταθερή κατάσταση (listener + cache + ίδιο range, χωρίς loading/error)
παραμένει `true`, άρα οι υπόλοιπες ροές δεν αλλάζουν. Το cache εξακολουθεί να
εμφανίζεται αμέσως· μόνο ο υπολογισμός Spent περιμένει το πρώτο snapshot.

Προστέθηκε test-only hook `seedPeriodReadinessForTest` (range/loading/error και
αδρανής listener) ώστε το `isPeriodReady` να ελέγχεται χωρίς Firebase.

Καμία αλλαγή σε UI, Firestore, `firestore.rules`, indexes ή schema.

## Tests

Νέα ομάδα `TransactionsProvider — E119 readiness`:

- true με listener/cache/range και χωρίς loading/error
- false όσο φορτώνει, ακόμη και με cache και listener
- false όταν υπάρχει σφάλμα, ακόμη και με cache και listener
- false όταν το range δεν ταιριάζει

## Quality gates

- `flutter analyze` → **No issues found** (0/0/0)
- `flutter test` → **768/768 passed**
- `flutter build apk --debug` → ✅ (`2.4.9+49`)
- Device test: Pixel 9 ✅ (build 2.4.9+49)

## Αρχεία

- `lib/providers/transactions_provider.dart`
- `test/unit/providers/transactions_provider_test.dart`
- `pubspec.yaml` (2.4.9+49)
- `DESIGN.md`, `error_list.md`, `oldsessions.md`

Backups: `backups/2026-12-09-e119/`
