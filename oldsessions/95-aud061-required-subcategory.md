# Session 84 (2026-12-07) — AUD-061: υποχρεωτική πραγματική υποκατηγορία

> **Κεφάλαιο 95/95** · **Ημερομηνία:** 2026-12-07 · **Σχετικά:** AUD-061, AUD-049 · commit `aud061`

### Πλαίσιο

Η εισαγωγή κίνησης επέτρεπε «Παράλειψη» στο βήμα υποκατηγορίας (`subcategory_id = null`). Το edit sheet μηδένιζε σιωπηλά διαγραμμένη κατηγορία και το save έγραφε `category_id: null` (AUD-049). Η «Χωρίς Κατηγορία» υπήρχε ως πραγματική υποκατηγορία μόνο στις 8 κατηγορίες εξόδων· τα έσοδα και οι custom κατηγορίες χωρίς υποκατηγορίες δεν είχαν fallback.

### Αποφάσεις χρήστη

1. Καμία νέα κίνηση εσόδου/εξόδου χωρίς πραγματικό `subcategory_id`.
2. Default ανά τύπο: έσοδα «Χωρίς Υποκατηγορία», έξοδα «Χωρίς Κατηγορία».
3. Παλιές κινήσεις με null μένουν legacy και καλύπτονται από το AUD-059· καμία migration.
4. Εκκρεμείς scheduled με null: καμία αλλαγή στη ροή εκτέλεσης.
5. Διαγραμμένη κατηγορία/υποκατηγορία σε edit: διατηρείται το raw id με synthetic item.
6. Default με `hidden: true` δεν ξεκλειδώνεται (rules)· δημιουργείται νέα ορατή default με auto id.

### Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/subcategory_policy.dart` | `defaultSubcategoryDocId` (`sub-default`), `defaultNameForType`, `shouldOfferDefaultTile`, `DefaultSubcategoryPlan` + `planDefaultSubcategory` |
| `lib/providers/categories_provider.dart` | `hasSubcategoriesLoadedFor` (per-category `containsKey`, χωρίς global OR)· `DefaultSubcategoryOutcome`/`DefaultSubcategoryResult`· `ensureDefaultSubcategory`: active → return, deleted → μόνο `deleted:false` + `updated_at`, hidden/κατειλημμένο fixed id → auto id, αλλιώς create στο fixed id χωρίς merge· επανέλεγχος σε denied/failed |
| `lib/presentation/screens/transactions/transaction_entry_state.dart` | `selectSubcategory` μόνο με πραγματικό id· `canEnterDetails` απαιτεί υποκατηγορία |
| `lib/presentation/screens/transactions/transaction_entry_details_step.dart` | Αφαίρεση «Παράλειψης»· πλακίδιο default όταν η κατηγορία φόρτωσε και έχει 0 ενεργές· spinner πριν τη φόρτωση· save gate |
| `lib/presentation/screens/transactions/widgets/transaction_edit_sheet.dart` | Καμία σιωπηλή μηδένιση· synthetic items «(Διαγραμμένη κατηγορία/υποκατηγορία)»· υποχρεωτική υποκατηγορία για legacy null· δημιουργία default όταν λείπει |
| `test/unit/core/utils/subcategory_policy_test.dart` | 8 νέα tests για όνομα, id, tile και plan |
| `pubspec.yaml` | `2.4.0+40` → `2.4.1+41` |
| `DESIGN.md` | Έκδοση + ευθύνη `ensureDefaultSubcategory` στο §5.2 |

### Τεχνικές λεπτομέρειες

- Ο `CategoriesProvider` είναι ο μόνος writer της default· κρατά τον raw χάρτη και τους listeners. Καμία νέα εξάρτηση, καμία επιπλέον ανάγνωση Firestore.
- Το `set` γίνεται χωρίς `merge`: σε υπάρχον doc θα ήταν update με `created_at` και τα rules θα το απέρριπταν (AUD-006-R4). Σε `denied` γίνεται επανέλεγχος του τοπικού χάρτη· το race δύο συσκευών αφήνει σωστό doc αλλά μπορεί να δείξει μήνυμα (residual).
- Τα rules επιτρέπουν μόνο `name`, `icon_index`, `updated_at`, `deleted` σε update· γι' αυτό το un-delete γράφει μόνο τα δύο πεδία.
- Τα transactions rules δεν ελέγχουν ύπαρξη category/subcategory, άρα η διατήρηση διαγραμμένων ids είναι έγκυρη.
- Μεταφορές, AUD-059 reads, budgets, graf_5/graf_7, calendar flag και onboarding defaults έμειναν ανέγγιχτα.

### Quality gates

- `flutter analyze` ✅ No issues found
- `flutter test` ✅ 728/728 (19 policy tests)
- Καμία αλλαγή σε `firestore.rules`, schema ή `TransactionModel`

### Device test

Device test: Pixel 9 emulator ✅ (build 2.4.1+41)
