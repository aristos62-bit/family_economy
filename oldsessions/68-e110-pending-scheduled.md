# Session 59 (2026-12-01) — E110: εκκρεμείς προγραμματισμένες εκτός γραφημάτων & αναλύσεων

> **Κεφάλαιο 68/68** · **Ημερομηνία:** 2026-12-01 · **Σχετικά:** E110

### Πλαίσιο

Ο χρήστης ανέφερε ότι τα γραφήματα της Αρχικής και οι αναλύσεις περιλαμβάνουν
**μελλοντικές κινήσεις που δεν έχουν εκτελεστεί**. Έλεγχος του git: το bug
υπάρχει από το initial commit (`cd4f722`) — κανένα fix δεν το δημιούργησε.
Η σημασιολογική παλινδρόμηση ήρθε με το **E20** (`f1af8d4`): ο κανόνας
«μετράει ό,τι έχει εφαρμοστεί» μπήκε **μόνο** στο υπόλοιπο, ενώ γραφήματα και
αναλύσεις συνέχισαν να αθροίζουν ό,τι έχει `deleted == false`.

### Αιτία

- Το `TransactionModel` δεν κρατούσε `is_scheduled`/`is_executed`.
- Το `getTransactionsForPeriod` επέστρεφε ολόκληρο το cache της περιόδου.
- Ο κανόνας υπήρχε ήδη σωστά στο `AccountBalanceRules` (E20) αλλά δεν
  χρησιμοποιούνταν έξω από το υπόλοιπο.
- Παγίδα: `is_scheduled` ≠ μελλοντική. Αποτυχημένη εκτέλεση (ανεπαρκές
  υπόλοιπο) μένει `is_scheduled:true, is_executed:false` με **παρελθούσα**
  ημερομηνία· τα φίλτρα `includeFuture` δεν τη βλέπουν.

### Κανόνας (μία αλήθεια)

| Ημερομηνία | Κατάσταση | Μετράει; |
|---|---|---|
| οποιαδήποτε | `deleted: true` | ❌ |
| παρελθόν/μέλλον | `is_scheduled && !is_executed` | ❌ |
| παρελθόν/μέλλον | εκτελεσμένη ή legacy χωρίς πεδία | ✅ |
| μέλλον | άμεση κίνηση (χωρίς flags) | ✅ (E20) |

### Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/account_balance.dart` | Νέος πυρήνας `isPending(isScheduled, isExecuted)`· το `isPendingScheduled(map)` τον καλεί (χωρίς διπλό κανόνα) |
| `lib/providers/transactions_provider.dart` | `TransactionModel.isScheduled`/`isExecuted` (parse `?? false`) + getter `isPendingScheduled`· `getTransactionsForPeriod(period, {includePendingScheduled = false})` φιλτράρει by default· το `getFilteredTransactionsForPeriod` περνά το opt-in |
| `lib/core/utils/monthly_trend.dart` | Skip εκκρεμών (defense-in-depth για καθαρή συνάρτηση) |
| `lib/presentation/screens/charts/graf_6_page.dart` | Skip εκκρεμών στο δικό του query |
| `lib/presentation/screens/stats/stats4_budget_page.dart` | Skip εκκρεμών + μελλοντικών σε εύρος/ποσά ιστορικού μέσου |
| `lib/core/utils/budget_spent_sync_policy.dart` | `isScheduled`/`isExecuted` στο fingerprint (το Spent δεν παγώνει μετά από εκτέλεση) |
| `test/unit/...` (4 αρχεία) | 7 νέα tests |

### Τι διορθώθηκε χωρίς αλλαγή σελίδας

graf_1/2/3/5/7, Μέσοι Όροι, stats_page, stats3, tag stats, budgets page,
input budget, ημερολόγιο — όλα διαβάζουν πλέον το φιλτραρισμένο
`getTransactionsForPeriod`.

**Δεν άλλαξε:** graf_4 (διαβάζει `current_balance`), λίστα Συναλλαγών (ήδη
σωστή), σελίδα/executor προγραμματισμένων (δικά τους queries), Firestore
queries/rules/indexes, UI/κείμενα/a11y. Legacy docs χωρίς πεδία → `false`,
άρα ίδια συμπεριφορά.

### Quality gates

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze` | ✅ 0 errors / 0 warnings / 0 info |
| `flutter test` | ✅ **453/453** |
| Device test POCO X3 | ✅ 5/5 (μετρήσεις· βλ. παρακάτω) |

### Device test (POCO X3, `2.3.22+29`)

| # | Έλεγχος | Αποτέλεσμα |
|---|---|---|
| 1 | Νέα εκκρεμής 500,00 € (20/12) → εβδομαδιαία «Έξοδα» Αρχικής | ✅ 0,00 € (`e110_39_home_after_schedule.png`) |
| 2 | «Κατηγορίες Εξόδων» **Εβδομάδα** με υπάρχουσα εκκρεμή 400,00 € (2/12) | ✅ «Δεν βρέθηκαν έξοδα» (`e110_44_expense_chart_week.png`) |
| 3 | «Κατηγορίες Εξόδων» **Μήνας** με εκκρεμείς 400 + 200 + 500 | ✅ «Δεν βρέθηκαν έξοδα» (`e110_50_expense_chart_month.png`) |
| 4 | Λίστα προγραμματισμένων | ✅ η 500,00 € εμφανίστηκε στις 20/12 (`e110_42_scheduled_scrolled.png`) |
| 5 | Ακύρωση 500,00 € | ✅ εξαφανίστηκε (`e110_62_cancelled.png`) |

Δεν εκτελέστηκαν σε device (χωρίς αλλαγή ρολογιού/root): εκτελεσμένη
προγραμματισμένη, αποτυχημένη παρελθούσα, legacy doc χωρίς flags — καλύπτονται
από τα unit tests. Η άμεση μελλοντική κίνηση (E20) παραμένει καλυμμένη από το
παλιό device test E20. Λεπτομέρειες: `device test/E110_device_tests.md`.

**Παρατήρηση εκτός E110:** στο dialog «Βιομετρική Ταυτοποίηση» εμφανίστηκε
`BOTTOM OVERFLOWED BY 30 PIXELS` σε landscape (debug)· δεν άλλαξε καμία ρύθμιση.
Καταγράφηκε για χωριστό έλεγχο, δεν διορθώθηκε εδώ.

### Εκκρεμότητες

- **Καμία ενεργή.** Πιθανό follow-up (δεν άνοιξε ID): τα `includeFuture:false`
  σε stats_page/tag_stats/stats3/graf_6 κόβουν με ημερομηνία και
  **εκτελεσμένες** μελλοντικές κινήσεις — αντίστροφη ασυνέπεια, εκτός scope.
- Νέο εύρημα εκτός E110: debug overflow 30 px στο dialog βιομετρικών σε
  landscape (βλ. παραπάνω) — δεν άνοιξε ID, προς απόφαση χρήστη.

### Backups

`backups/*_e110_20261201_134748.bak` — 12 αρχεία (κώδικας, tests, docs).

### Αρχεία

- Επεξεργασίες: 6 dart αρχεία + 4 test αρχεία + `DESIGN.md` (§5.2, §5.6)
- Docs: `error_list.md` (E110), `oldsessions.md`, το παρόν κεφάλαιο
- Device test: `device test/E110_device_tests.md` + screenshots/logs `e110_*`
- Νέα: —

**Commit:** `38384c4` (κώδικας) · docs/device-test: _(βλ. επόμενο commit)_
