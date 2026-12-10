# 107 — Stats: πύλη περιόδου, live επιλογές & StatsReportPolicy

**Ημερομηνία:** 10/12/2026 · **Έκδοση:** `2.4.11+51` (χωρίς bump) · **Τύπος:** διόρθωση + refactor

## Πλαίσιο

- Η «Ανάλυση Εσόδων Εξόδων» μπορούσε να βγάλει κενή/ελλιπή αναφορά αν ο χρήστης πατούσε «Δημιουργία αναφοράς» πριν φτάσει το πρώτο snapshot της περιόδου ή όσο ο listener ήταν σε σφάλμα.
- Οι επιλογές κατηγοριών/υποκατηγοριών δεν καθαρίζονταν live: κατηγορία/υποκατηγορία που διαγραφόταν από άλλη συσκευή έμενε «επιλεγμένη», και νέα υποκατηγορία σε πλήρως επιλεγμένη κατηγορία έμπαινε ξετσεκαρισμένη — κίνδυνος σιωπηλής απώλειας ποσών από την αναφορά.
- Το `stats_page.dart` είχε ενσωματωμένη λογική ταξινόμησης/ομαδοποίησης/συνόλων και δικές του data classes.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `core/utils/stats_report_policy.dart` *(νέο)* | `StatsReportRow`, `StatsSortOption`, `StatsGroupOption`· `total`/`subtotals`, `sortRows`, `groupRows` (injected day/month labels), `categoryIdsSelectingWithoutSubcategory`, `orphanCategoryTypes` |
| `core/utils/message_policy.dart` | Νέο `periodStillLoading` |
| `presentation/screens/stats/stats_page.dart` | Πύλη `getErrorForPeriod`/`isPeriodReady` πριν το `_isGenerating`· live cleanup επιλογών + auto-select νέων subs σε πλήρως επιλεγμένη κατηγορία· ανάθεση σε `StatsReportPolicy`· αφαίρεση `_ReportRow`/`_SortOption`/`_GroupOption` |
| `test/unit/core/utils/stats_report_policy_test.dart` *(νέο)* | 22 tests (σύνολα, ταξινόμηση, ομαδοποίηση, without/ορφανά) |

## Αποφάσεις

1. Η πύλη μπαίνει μετά τους υπόλοιπους ελέγχους και πριν το `_isGenerating`· το κείμενο σφάλματος του provider δεν προβάλλεται — `MessagePolicy.actionError('φόρτωσης κινήσεων')`.
2. Το `wasFullySelected` υπολογίζεται μετά τον καθαρισμό και πριν το `putIfAbsent`· κενό σύνολο = πλήρες (E114), άρα οι νέες υποκατηγορίες παίρνουν `true`.
3. Ο καθαρισμός αφορά μόνο κλειδιά εκτός `visibleCategories`/ενεργών subs· οι ενεργές επιλογές δεν αγγίζονται.
4. Η πολιτική μένει χωρίς Flutter/Firebase/intl· οι ετικέτες ημέρας/μήνα inject-άρονται από τη σελίδα (ίδιο `DateFormat`/locale).
5. Τα enums κράτησαν σειρά/ετικέτες → ίδια dropdowns, preview και Excel/PDF.
6. Η `tag_stats_page` δεν άλλαξε (δικοί της `_TagReportRow`/enums) — πιθανό μελλοντικό εύρημα για κοινή πολιτική.

## Έλεγχος

- `flutter analyze` → **No issues found** (0/0/0)
- `flutter test` → **859/859 passed** (+22)
- `flutter build apk --release` → `2.4.11+51`
- Device test: POCO X3 ✅ (build 2.4.11+51)

## Εκκρεμότητες

- **E125:** η ταξινόμηση χρησιμοποιεί `String.compareTo` (όχι locale-aware για ελληνικά) — P3, καταγράφηκε στο `error_list.md`.
- **E126:** η ομαδοποίηση χρησιμοποιεί το εμφανιζόμενο όνομα (ομώνυμες κατηγορίες ενώνονται) — P3.
- `tag_stats_page`: παράλληλοι τύποι/λίγο-πολύ ίδια λογική, υποψήφια για την ίδια πολιτική.

## Backups

- `backups/2026-12-10-stats-live-selection-cleanup/stats_page.dart`
- `backups/2026-12-10-stats-report-policy/stats_page.dart`
- `backups/2026-12-10-stats-docs/` — `DESIGN.md`, `oldsessions.md`, `error_list.md`
