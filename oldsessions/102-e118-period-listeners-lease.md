# 102 — E118: κλείσιμο listeners περιόδων με lease

**Ημερομηνία:** 08/12/2026
**Έκδοση:** 2.4.8+48
**Εύρημα:** E118 — ✅ FIXED

## Πρόβλημα

Το `TransactionsProvider.loadPeriod` άνοιγε έναν Firestore listener ανά
period key και τον κρατούσε στο `_periodListeners`. Καμία σελίδα δεν τον
έκλεινε φεύγοντας: το Ημερολόγιο κρατούσε έναν listener ανά μήνα και το
stats3 έναν ανά έτος, μέχρι logout. Αποτέλεσμα: ενεργά queries και
επιπλέον reads/rebuilds σε κάθε εγγραφή, χωρίς λάθος δεδομένων ή crash.

## Λύση

- Νέο καθαρό `core/utils/period_lease_policy.dart`: `PeriodLeasePolicy`
  (μετρητής κατόχων ανά key, `acquire`/`release`/`releaseAll`) και
  `PeriodLease` (ασφαλές, idempotent release).
- `TransactionsProvider.retainPeriod(key, start, end)` → lease + `loadPeriod`.
  Το `lease.release()` μειώνει τον μετρητή· ο listener κλείνει **μόνο**
  όταν φύγει ο τελευταίος κάτοχος, ώστε κοινά keys (π.χ. «Μήνας» σε δύο
  γραφήματα) να μην κλείνουν πρόωρα.
- Με το τελευταίο release: αφαίρεση του subscription από τον χάρτη **πριν**
  το cancel, καθαρισμός range/loading/error και notify σε microtask· το
  cache μένει, ώστε η επιστροφή στη σελίδα να δείχνει αμέσως τα
  προηγούμενα δεδομένα.
- `clearAllCache`/`dispose` μηδενίζουν και τους μετρητές· το
  `permission-denied` δεν τους πειράζει· `reloadCurrentPeriod` αμετάβλητο.
- 9 σελίδες κρατούν από ένα lease και το απελευθερώνουν στο dispose:
  Ημερολόγιο (νέο dispose), stats3 (νέο dispose), Προϋπολογισμός,
  Φόρμα budget, graf_1/2/3/5/7.
- Εκτός scope: stats/stats2/tagstats και τα route-local providers.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/period_lease_policy.dart` | Νέο: policy + lease |
| `lib/providers/transactions_provider.dart` | `retainPeriod`/`releasePeriod`, ασφαλές stop, clear counters |
| `lib/presentation/screens/calendar/calendar_page.dart` | Lease μήνα + νέο dispose |
| `lib/presentation/screens/stats/stats3_page.dart` | Lease έτους + νέο dispose |
| `lib/presentation/screens/budget/budget_page.dart` | Lease `BUDGETS_PAGE` |
| `lib/presentation/screens/budget/input_budget_page.dart` | Lease `INPUT_BUDGET_PAGE` |
| `lib/presentation/screens/charts/graf_1_page.dart` | Lease περιόδου |
| `lib/presentation/screens/charts/graf_2_page.dart` | Lease περιόδου |
| `lib/presentation/screens/charts/graf_3_page.dart` | Lease περιόδου |
| `lib/presentation/screens/charts/graf_5_page.dart` | Lease περιόδου |
| `lib/presentation/screens/charts/graf_7_monthly_trend_page.dart` | Lease `YEAR_TREND` |
| `test/unit/core/utils/period_lease_policy_test.dart` | 5 tests policy |
| `test/unit/providers/transactions_provider_test.dart` | 4 tests lease/provider |
| `pubspec.yaml` | `2.4.7+47` → `2.4.8+48` |
| `DESIGN.md` | §5.2 TransactionsProvider |
| `error_list.md` | E118 → ✅ FIXED |
| `oldsessions.md` | Νέο κεφάλαιο 102 |

Δεν άλλαξαν `firestore.rules`, schema, indexes ή UI.

## Έλεγχοι

- `flutter analyze` → **No issues found**
- `flutter test` → **764/764 passed**
- `flutter build apk --debug` → ✅ (2.4.8+48)
- Device test: POCO X3 ✅ (build 2.4.8+48)

## Αρχεία

- `lib/core/utils/period_lease_policy.dart`
- `lib/providers/transactions_provider.dart`
- 9 σελίδες (Ημερολόγιο, stats3, budget, input budget, graf_1/2/3/5/7)
- `test/unit/core/utils/period_lease_policy_test.dart`
- `test/unit/providers/transactions_provider_test.dart`
- `pubspec.yaml` (2.4.8+48)
- `DESIGN.md`, `error_list.md`, `oldsessions.md`

Backups: `backups/2026-12-08-e118/`
