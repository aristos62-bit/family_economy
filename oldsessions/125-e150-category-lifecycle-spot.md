# 125 — E150: SPoT κύκλου ζωής κατηγοριών/υποκατηγοριών

**Ημερομηνία:** 2026-12-19 · **Έκδοση:** 2.4.21+61 · **Εύρημα:** E150 ✅ FIXED

## Πλαίσιο

Ο κύκλος ζωής κατηγοριών/υποκατηγοριών ήταν διάσπαρτος: οι σελίδες έγραφαν απευθείας
στο Firestore, το όριο ονόματος δεν ταυτιζόταν με τα rules, ο έλεγχος διαγραφής δεν
ταιριάζε σωστά υποκατηγορίες (ίδια `sub-1…n` ανά κατηγορία), δεν έλεγχε ενεργά budgets
με ενιαίο τρόπο και offline/cache απαντήσεις μπορούσαν να επιτρέψουν διαγραφή. Τα
αποτελέσματα εγγραφής/απόρριψης δεν ήταν ενιαία και ένα διπλό tap μπορούσε να ανοίξει
δύο φορές τον διάλογο ενεργειών.

## Αποφάσεις

- **Διπλό match:** για υποκατηγορίες απαιτείται **`category_id` + `subcategory_id`** σε
  transactions, budgets και `CategoryBudgetUsage.count`· για κατηγορία αρκεί `category_id`.
  Strict budget gate: μόνο `deleted == false && is_active == true` (legacy/ανενεργά δεν
  μπλοκάρουν).
- **`CategoriesProvider`:** προαιρετικό `FirebaseFirestore? db` (lazy getter), όλα τα
  reads/writes μέσω `_db`, tests-only read hooks (`readQuery`, `readTimeout`).
- **Typed αποτέλεσμα:** `CategoryWriteResult` κρατά `WriteOutcome` **ή**
  `CategoryWriteRejection`· η UI δείχνει πρώτα το ελληνικό policy μήνυμα και καλεί
  `showWriteOutcome` μόνο μετά από πραγματική εγγραφή.
- **Advisory έλεγχος (L51):** `checkCanDelete` με `Source.server` + timeout **5″**· κάθε
  σφάλμα/offline → `unknown` → καμία διαγραφή· ο έλεγχος επαναλαμβάνεται μέσα στη
  διαγραφή, αλλά το read→write παράθυρο παραμένει.
- **Διπλό tap:** `Set<String> _checkingIds` ανά σελίδα (κλειδί uuid) — προσθήκη πριν το
  `checkCanDelete`, αφαίρεση σε `finally`, αγνόηση δεύτερου tap, χωρίς spinner/νέο widget.
- **Όριο ονόματος/σειρά:** max **200 UTF-16 code units** (`.length`, ίδιο με το `size()`
  των rules — όχι runes), `nameKey`
  trim + σύμπτυξη κενών + lowercase + τελικό `ς`→`σ`, `nextDisplayOrder` max+1 (κενό → 1),
  client-side μοναδικότητα (L52), stale ids σε `included_subcategory_ids` (L53).
- **Συμφωνία client/rules & provider scope:** το `strMax` των rules μετρά `size()`
  (UTF-16 units), γι' αυτό το policy/`maxLength` ακολουθεί την ίδια μέτρηση· οι σελίδες
  περνούν τον provider από το `Consumer` στους handlers (κανένα
  `context.read<CategoriesProvider>()` πάνω από το `ChangeNotifierProvider` της σελίδας).
- **Architecture guard:** allowlist εγγραφών `categories`/`subcategories` + στενή εξαίρεση
  μόνο στο system-transfer chunk του `transactions_actions_service.dart` (με `SetOptions(merge: true)`).
- **Indexes:** τα queries του `checkCanDelete` είναι equality-only → index merging· κανένα
  νέο composite index. `firestore.rules` δεν άλλαξε (ήδη `strMax(name,200)` + allowlists).

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/category_lifecycle_policy.dart` | Νέο καθαρό Dart: `categoryMaxNameLength`, `CategoryNameValidation`, `nameKey`, `nextDisplayOrder`, typed `CategoryWriteRejection`/`CategoryDeleteDecision`. |
| `lib/core/utils/category_budget_usage.dart` | Νέο καθαρό Dart: strict budget gate + διπλό `category_id`/`subcategory_id` match. |
| `lib/providers/categories_provider.dart` | Lazy `_db`, typed CRUD κατηγορίας/υποκατηγορίας, `checkCanDelete` server-only/re-check, μοναδικότητα/όρια/display order, normalization `ensureDefaultSubcategory` με `nameKey`. |
| `lib/presentation/dialogs/edit_category_dialog.dart` | `maxLength: 200` + policy validation/trim, διατήρηση `errorText: _nameError`. |
| `lib/presentation/dialogs/category_actions_dialog.dart` | `deleteDecision` + δυναμικά policy μηνύματα blocked/unknown. |
| `lib/presentation/screens/categories/expense_categories_page.dart` | Provider migration (handlers μέσω `Consumer`), `_checkingIds`, typed rejection/write outcome, αφαίρεση direct Firestore. |
| `lib/presentation/screens/categories/income_categories_page.dart` | Ίδια ροή με expense (provider μέσω `Consumer`, `_checkingIds`, typed results). |
| `test/unit/core/utils/category_lifecycle_policy_test.dart` | Νέο (19 tests): validation/UTF-16 length, nameKey/final sigma, display order, Typed decisions. |
| `test/unit/core/utils/category_budget_usage_test.dart` | Νέο (8 tests): strict gate + διπλό match. |
| `test/unit/providers/categories_provider_test.dart` | Νέο (29 tests): CRUD/validation/duplicates/order, `checkCanDelete`, offline/timeout, re-check χωρίς write, `ensureDefaultSubcategory`. |
| `test/unit/presentation/dialogs/category_dialogs_test.dart` | Νέο (12 tests): inline errors, trim, maxLength, emoji 100/101 (UTF-16), actions allowed/blocked/unknown. |
| `test/unit/architecture/category_writes_guard_test.dart` | Νέο (8 tests): allowlist, system-transfer εξαίρεση, απαγόρευση `context.read<CategoriesProvider>`, checklist markers σελίδων/dialog. |
| `pubspec.yaml` | `2.4.20+60` → `2.4.21+61` (PATCH + build). |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0 errors / 0 warnings / 0 info).
- `flutter test` ✅ **1218/1218** (από **1142/1142**, +76 tests).
- Ενημερώθηκαν docs: `DESIGN.md` (§1.1/§1.5.2/§3/§5.2/§5.20/§6.3/§7.1/§8.9/§11 L51–L53), `error_list.md`, `oldsessions.md`.
- Device test: POCO X3 ✅ (build 2.4.21+61)

## Backups

- `backups/2026-12-19-e150-category-lifecycle/` — πριν από αλλαγές κώδικα/tests/docs/pubspec (10 αρχεία).
- `backups/2026-12-19-e150-fix/` — πριν από τα fixes του device test (κώδικας/tests/docs).
- `backups/2026-12-19-e150-fix-docs/` — πριν από το docs sync (4 αρχεία).

## Εκκρεμότητες

- Κανένα ανοιχτό σημείο από το E150.
- Ανεξάρτητα ανοιχτά: **E125/E126**, **E128** (P3), **E111** (χωρίς προτεραιότητα) και **AUD-006-R4** (Low) — βλ. `error_list.md`.
