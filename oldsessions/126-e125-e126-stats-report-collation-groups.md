# 126 — E125/E126: Ελληνική collation & grouping με IDs στις αναφορές (με E152/E153)

**Ημερομηνία:** 2026-12-19 · **Έκδοση:** 2.4.22+62 · **Ευρήματα:** E125 ✅ FIXED · E126 ✅ FIXED · E152 ✅ FIXED · E153 ✅ FIXED

## Πλαίσιο

Η `StatsReportPolicy` ταξινομούσε με raw `String.compareTo` (λάθος σειρά για ελληνικά με τόνους/τελικό `ς`) και ομαδοποιούσε με το εμφανιζόμενο όνομα (ομώνυμες κατηγορίες/υποκατηγορίες/λογαριασμοί/tags ενώνονταν). Το `tag_stats_page` είχε δικό του αντίγραφο λογικής με private enums/row, ένωνε tags σε string `', '` (split για chips — σπάει με κόμμα στο όνομα), έδειχνε κενό για διαγραμμένη/κρυφή υποκατηγορία και το `stats2` χρησιμοποιούσε hardcoded «Άγνωστη Κατηγορία/Υποκατηγορία». Νέα ευρήματα E151 (budget grouping) και E154 (duplicate checks) καταγράφηκαν OPEN χωρίς αλλαγή κώδικα.

## Αποφάσεις

- **Collation:** νέο καθαρό `GreekCollationPolicy` (0 deps): trim + `\s+`→κενό + lowercase + `ς`→`σ` + αφαίρεση τόνων/διαλυτικών (precomposed χάρτης + combining U+0300–U+036F) + raw tie-break· decorate-sort-undecorate. Γνωστό όριο: polytonic U+1F00–U+1FFF δεν αποσυντίθεται. Το `CategoryLifecyclePolicy.nameKey` δεν αγγίχτηκε.
- **Grouping:** `StatsReportGroup(key,label,rows)` με σταθερά keys από IDs/flags (`categoryId`/`__orphan__`/`__none__`, `catKey\u0000subKey`, `accountId`/`__orphan__`, day/month label, none → `Όλες οι Κινήσεις`) σε σειρά πρώτης εμφάνισης· subtotals ανά `group.key`· ομώνυμες οντότητες με διαφορετικά IDs ξεχωριστές (ίδιες ετικέτες, χωρίς «(2)»)· ορφανά ίδιου τύπου σε κοινή ομάδα· κενή κατηγορία/λογαριασμός → κενή ετικέτα.
- **Tags:** `StatsTagRef{id,name,color}` + `StatsTagReportRow.tags` (χωρίς split)· grouping tag από ταξινομημένα unique tag IDs (dedupe), κενό → `__none__`/`Χωρίς Tag`· `StatsTagSortOption`/`StatsTagGroupOption` στο policy με ίδια labels/order.
- **E153:** κοινές `TransactionReferencePolicy.orphanCategoryLabel`/`orphanSubcategoryLabel` σε `tag_stats_page` (`findSubcategoryByUuid` + `deleted/hidden`) και `stats2_averages_page`.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/greek_collation_policy.dart` | Νέο: `sortKey`, `comparePrepared`, `compare` (καθαρό Dart). |
| `lib/core/utils/stats_report_policy.dart` | IDs/flags στο `StatsReportRow`, `StatsReportGroup`, `groupRows` → list groups, `subtotals(groups)`, collation στους sorters· `StatsTagRef`/`StatsTagReportRow`/`StatsTagReportPolicy` + tag enums με collation & grouping ανά tag IDs. |
| `lib/providers/tags_provider.dart` | `tags` getter με `GreekCollationPolicy`. |
| `lib/presentation/screens/stats/stats_page.dart` | Rows με IDs/flags, preview/DataTable/Excel/PDF ανά groups (`subtotals[group.key]`), guards `none` διατηρούνται. |
| `lib/presentation/screens/stats/tag_stats_page.dart` | Χρήση policy row/enums· αφαίρεση private `_TagReportRow`/`_TagSortOption`/`_TagGroupOption`· chips από `row.tags`· E153 orphan labels· exports ανά groups. |
| `lib/presentation/screens/stats/stats2_averages_page.dart` | E153 orphan labels· E125 collation ταξινόμησης υποκατηγοριών. |
| `test/unit/core/utils/greek_collation_policy_test.dart` | Νέο (8 tests): κενά/lowercase/ς/τόνοι/tie-break/όριο polytonic/σειρά. |
| `test/unit/core/utils/stats_report_policy_test.dart` | Ενημέρωση σε groups/IDs/flags + tests collation, ομώνυμων ομάδων, tag rows/sort/group (44 tests). |
| `pubspec.yaml` | `2.4.21+61` → `2.4.22+62` (PATCH + build). |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1248/1248** (από **1218/1218**, +30 tests).
- Ενημερώθηκαν docs: `DESIGN.md` (έκδοση, 153 Dart αρχεία, policy ρόλοι, §5.21), `error_list.md` (E125/E126/E152/E153 FIXED, E151/E154 OPEN), `oldsessions.md`.
- Device test: POCO X3 ✅ (build 2.4.22+62)

## Backups

- `backups/2026-12-19-e125-e126/` — 10 αρχεία (κώδικας/tests/docs/pubspec) πριν τις αλλαγές.

## Εκκρεμότητες

- Ανοιχτά νέα ευρήματα: **E151** (budget grouping keys/νεκρό `groupedBudgets`), **E154** (duplicate checks χωρίς Greek collation) — βλ. `error_list.md`.
- Ανεξάρτητα ανοιχτά: **E128** (P3), **E111**, **AUD-006-R4**.
