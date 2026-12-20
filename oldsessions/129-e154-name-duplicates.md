# 129 — E154: κοινή ελληνική collation στους ελέγχους διπλότυπων ονομάτων

**Ημερομηνία:** 2026-12-20 · **Έκδοση:** 2.4.25+65 · **Εύρημα:** E154 ✅ FIXED

## Πλαίσιο

Οι έλεγχοι διπλότυπων ονομάτων σε tags/accounts χρησιμοποιούσαν απλό `trim().toLowerCase()` (χωρίς τελικό `ς`/τόνους/διαλυτικά/σύμπτυξη κενών), ενώ οι αναφορές χρησιμοποιούσαν ήδη το `GreekCollationPolicy.sortKey` (E125). Έτσι «Καφές»/«ΚΑΦΕΣ»/«Καφε\u0301ς» δεν ταυτίζονταν στους ελέγχους, ενώ θεωρούνταν ίδια στα reports. Το ίδιο κενό υπήρχε και στο `CategoryLifecyclePolicy.nameKey` (E150), που έκανε trim/κενά/lowercase/`ς`→`σ` αλλά χωρίς τόνους.

## Αποφάσεις

- **Ένας κανόνας παντού:** επανάχρηση του υπάρχοντος `GreekCollationPolicy.sortKey` χωρίς νέο policy/helper: tags, accounts (ενεργοί + διεγραμμένοι), early-exit επεξεργασίας λογαριασμού και `CategoryLifecyclePolicy.nameKey` (delegate). Χωρίς migration δεδομένων (μόνο συγκρίσεις).
- **Διόρθωση καταγραφής:** οι γραμμές `TagsProvider` 239/306 ήταν τα `trimmedName`· οι πραγματικοί έλεγχοι είναι 251/318.
- **Νόημα early-exit `accounts_page.dart:584`:** δεν είναι έλεγχος έναντι άλλων λογαριασμών αλλά παράλειψη του `checkForEditAccount` όταν το όνομα δεν άλλαξε· πλέον «ίδιο όνομα» σημαίνει ίδιο `sortKey` (αλλαγή μόνο τόνων/διαλυτικών/τελικού σίγμα/κενών/πεζών-κεφαλαίων δεν τρέχει duplicate check). Ο πραγματικός έλεγχος μένει στο `AccountDuplicateService`.
- **Σημασιολογία που δεν αλλάζει:** `activeAccountNameExists` ελέγχει μόνο `AccountsProvider.accounts` (ενεργοί, μη deleted — όχι αρχειοθετημένοι/legacy inactive) με `excludeUuid`· `findDeletedAccountByName` μόνο `deleted == true` docs (κενό όνομα → `null`)· `updateTag` ελέγχει διπλότυπο μόνο για μη κενό όνομα.
- **Testability με υπάρχοντα πρότυπα:** lazy `_db` στο `TagsProvider` (όπως `CategoriesProvider`) και προαιρετικό `db` στο `findDeletedAccountByName` (όπως `AccountRestoreService`).

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/category_lifecycle_policy.dart` | `nameKey` → `GreekCollationPolicy.sortKey` (delegate). |
| `lib/providers/tags_provider.dart` | `createTag`/`updateTag` duplicate checks με `sortKey`· lazy `_db` + προαιρετικό `db` στον constructor (4 usages). |
| `lib/services/account_duplicate_service.dart` | `activeAccountNameExists`/`findDeletedAccountByName` με `sortKey`· προαιρετικό `db` στο `findDeletedAccountByName`. |
| `lib/presentation/screens/accounts/accounts_page.dart` | Early-exit ίδιου ονόματος με `sortKey` πριν το `checkForEditAccount`. |
| `test/unit/providers/tags_provider_test.dart` | Νέο (5 tests): create/update διπλότυπο «Καφές»/«ΚΑΦΕΣ»/decomposed/κενά, διαφορετική λέξη, διαγραμμένο tag, ίδιο tag επιτρέπεται. |
| `test/unit/services/account_duplicate_service_test.dart` | Νέο (4 tests): active collation/excludeUuid, deleted collation/κενό/μη-deleted. |
| `test/unit/core/utils/greek_collation_policy_test.dart` | +1 E154 παραδείγματα. |
| `test/unit/core/utils/category_lifecycle_policy_test.dart` | Ενημέρωση expect (χωρίς τόνους) + E154 accent/διαλυτικά tests (+1). |
| `test/unit/providers/categories_provider_test.dart` | +2 tests: accent-insensitive διπλότυπα κατηγορίας/υποκατηγορίας. |
| `DESIGN.md` | Έκδοση `2.4.25+65`, §3 ρόλοι, §5.20/§5.21/§5.22, L52/L54. |
| `error_list.md` | E154 → ✅ FIXED + detail block + counts (`11 ανοιχτά`). |
| `oldsessions.md` | Τρέχουσα κατάσταση, κεφ. 129, σύνοψη γραμμής, consistency. |
| `pubspec.yaml` | `2.4.24+64` → `2.4.25+65`. |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1274/1274** (από **1261/1261**, +13 tests).
- Χωρίς device test/build (καθαρή λογική collation/duplicate checks).

## Backups

- `backups/2026-12-20-e154-name-duplicates/` — 11 αρχεία πριν τις αλλαγές (κώδικας/tests/docs/pubspec).

## Εκκρεμότητες

- Ανοιχτά παραμένουν: **E128** (P3), **E111** (χωρίς προτεραιότητα), **AUD-006-R4** (Low) + τα λοιπά ανοιχτά audit — σύνολο 11, βλ. `error_list.md`.
