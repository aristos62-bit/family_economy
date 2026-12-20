# 127 — P3 follow-up στατιστικών: tagNames, κοινός adapter αναφορών, ετικέτα υποκατηγορίας (E155–E159)

**Ημερομηνία:** 2026-12-20 · **Έκδοση:** 2.4.23+63 · **Ευρήματα:** E155 ✅ FIXED · E156 ✅ FIXED · E157 ✅ FIXED · E158 ✅ FIXED · E159 ✅ FIXED

## Πλαίσιο

Μετά το E125/E126/E152/E153 (commit `5cf45a1`, `2.4.22+62`) ο εξωτερικός έλεγχος P3 εντόπισε: επανυπολογισμό του `StatsTagReportRow.tagNames` σε κάθε πρόσβαση (comparator sort Tag/`_tagLabel`/exports), ασυνέπεια μορφοποίησης tags στο `stats_page` (χωρίς dedupe/collation), διπλότυπα closures lookups στις δύο σελίδες, και εκκρεμότητες τεκμηρίωσης (DESIGN/error_list/έκδοση). Η πρώτη παρτίδα (tag sort/export vs label, κοινό `resolveReportReferences`, ετικέτα υποκατηγορίας χωρίς κενά μέρη) υλοποιήθηκε στο commit `efa49fd` χωρίς καταγραφή, κατά ρητή εντολή· εδώ ολοκληρώνεται και τεκμηριώνεται.

## Αποφάσεις

- **Ορφανός λογαριασμός:** παραμένει ως έχει (κενή ετικέτα, `accountId: null` → `__orphan__`) — απόφαση σχεδιασμού (DESIGN §5.21/Δ3), όχι bug.
- **`tagNames`:** `late final` πεδίο (υπολογισμός μία φορά ανά γραμμή) μέσω κοινού `StatsTagReportPolicy.formatTagNames(tags)`· χρήση και στο `stats_page`.
- **Comparator sort Tag:** προϋπολογισμένα `names`/`key` στον decorated comparator (χωρίς επαναλαμβανόμενες κλήσεις getter).
- **Lookups:** παραμένουν εκτός καθαρού policy· νέος presentation adapter `report_reference_lookups.dart` (`buildReportReferenceResolver`) που δένει providers → callbacks μία φορά ανά αναφορά και καλεί `TransactionReferencePolicy.resolveReportReferences`.
- **Έκδοση:** bump `2.4.22+62` → `2.4.23+63` (PATCH + build, κανόνας DESIGN §1.5).

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/stats_report_policy.dart` | E155: `late final tagNames` + προϋπολογισμένο `names`/`key` στον comparator sort Tag· E156: δημόσιο `StatsTagReportPolicy.formatTagNames`· E158: `_subcategoryGroupLabel` σε αμφότερες `groupRows` (commit `efa49fd`)· E159: `tagNames` ενιαίο (dedupe + collation). |
| `lib/core/utils/transaction_reference_policy.dart` | E159: `TransactionReportReferenceFields` + `resolveReportReferences` (καθαρή συνάρτηση με injected lookups, commit `efa49fd`). |
| `lib/presentation/screens/stats/report_reference_lookups.dart` | Νέο (E157): `buildReportReferenceResolver` — κοινός adapter providers → `resolveReportReferences`. |
| `lib/presentation/screens/stats/stats_page.dart` | E157: χρήση κοινού resolver αντί διπλών closures· E156: tagNames μέσω `formatTagNames`· E158/E159: μέσω policy (commit `efa49fd`). |
| `lib/presentation/screens/stats/tag_stats_page.dart` | E157: χρήση κοινού resolver αντί διπλών closures· E158/E159: μέσω policy (commit `efa49fd`). |
| `test/unit/core/utils/stats_report_policy_test.dart` | Tests E155/E156 (`formatTagNames`) + E158/E159 (commit `efa49fd`). |
| `test/unit/core/utils/transaction_reference_policy_test.dart` | Tests `resolveReportReferences` (commit `efa49fd`). |
| `DESIGN.md` | Έκδοση `2.4.23+63`, 154 Dart αρχεία, §3 ρόλοι policy/helper, §5.21 ενημέρωση (E155–E158). |
| `error_list.md` | E155–E159 FIXED (20/12/2026, `2.4.23+63`) + γραμμή «Νέα ευρήματα 20/12/2026». |
| `pubspec.yaml` | `2.4.22+62` → `2.4.23+63`. |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1256/1256** (από **1248/1248**· +8 tests συνολικά στα commits `efa49fd` + follow-up).
- Χωρίς device test/build (αλλαγές σε καθαρή λογική policy, σειρά tags exports, ετικέτες ομάδων).

## Backups

- `backups/2026-12-20-e125-e126-p3-fixes/` — 6 αρχεία πριν το commit `efa49fd`.
- `backups/2026-12-20-p3-followup/` — 8 αρχεία πριν το follow-up (κώδικας/tests/docs/pubspec).

## Εκκρεμότητες

- Ανοιχτά παραμένουν: **E151**, **E154** (νέα ευρήματα), **E128** (P3), **E111** (χωρίς προτεραιότητα), **AUD-006-R4** (Low) + τα λοιπά ανοιχτά audit — βλ. `error_list.md`.
