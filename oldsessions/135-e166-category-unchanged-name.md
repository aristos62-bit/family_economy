# 135 — E166: early-exit αμετάβλητου ονόματος σε updateCategory/updateSubcategory (follow-up E154)

**Ημερομηνία:** 2026-12-21 · **Έκδοση:** 2.4.27+67 (χωρίς bump) · **Ευρήματα:** E166 ✅ (follow-up E154)

## Πλαίσιο

- Μετά το E154 (`CategoryLifecyclePolicy.nameKey` → `GreekCollationPolicy.sortKey`), οι έλεγχοι διπλότυπου ονομάτων αγνοούν τόνους/διαλυτικά.
- `EditCategoryDialog` επιστρέφει πάντα `name` μαζί με `icon_index` (και όταν αλλάζει μόνο το εικονίδιο).
- `CategoriesProvider.updateCategory`/`updateSubcategory` έτρεχαν πάντα duplicate check με `exceptUuid`, χωρίς guard αμετάβλητου ονόματος. Αν υπήρχε legacy ζεύγος που διαφέρει μόνο σε τόνους/διαλυτικά (π.χ. «Καφές»/«Καφες»), edit μόνο εικονιδίου απορριπτόταν ως «διπλότυπο όνομα».
- Το `accounts_page.dart` είχε ήδη αντίστοιχο early-exit από το E154 — οι κατηγορίες/υποκατηγορίες δεν είχαν.

## Αποφάσεις / Αλλαγές

- **Guard αμετάβλητου ονόματος:** `unchangedName = existing != null && CategoryLifecyclePolicy.nameKey(existing.name) == normalizedKey`· όταν ισχύει, παραλείπεται μόνο ο duplicate check (η `CategoryNameValidation` προηγείται πάντα).
- **`updateCategory`:** χρήση του υπάρχοντος `existing = findCategoryByUuid(categoryId)`.
- **`updateSubcategory`:** χρήση του υπάρχοντος `findSubcategoryByUuid(categoryId, subcategoryId)` (αντί inline loop).
- Πραγματική μετονομασία σε άλλο υπάρχον όνομα συνεχίζει να απορρίπτεται· create ροές άθικτες· default subcategory (`ensureDefaultSubcategory`) άθικτο — επιβεβαιώθηκε ότι δεν χρειάζεται αλλαγή (ίδιος κανόνας `nameKey` σε 1044/1050/1203) και κατοχυρώθηκε με test το edge case «διαγραμμένη default χωρίς τόνους → restored με το δικό της όνομα».
- Follow-up του E154· το E154 παραμένει ✅ FIXED (20/12/2026, `2.4.25+65`) — δεν αλλάζει η αρχική διόρθωση/ημερομηνία, μόνο προστέθηκε σημείωση follow-up στο `error_list.md`.

| Αρχείο | Αλλαγή |
|---|---|
| `lib/providers/categories_provider.dart` | `updateCategory`: `unchangedName` guard πριν το `_hasDuplicateCategory`· `updateSubcategory`: `unchangedName` guard με `findSubcategoryByUuid` πριν το `_hasDuplicateSubcategory` |
| `test/unit/providers/categories_provider_test.dart` | +3 tests: E166 ζεύγος τόνων (κατηγορία + υποκατηγορία, edit εικονιδίου επιτρέπεται / rename απορρίπτεται)· `ensureDefaultSubcategory` διαγραμμένη default χωρίς τόνους → restored με δικό της όνομα |
| `DESIGN.md` | §5.20/§5.22: τεκμηρίωση early-exit E166 |
| `error_list.md` | νέο E166 ✅ FIXED + follow-up σημείωση σε E154 + σύνολα |

## Quality gates

- `flutter analyze` → **No issues found** (0/0/0).
- `flutter test` → **1321/1321** (34/34 στο `categories_provider_test.dart`, +3 νέα).
- Device test: — (αμιγώς provider/test αλλαγή, χωρίς UI/device απαίτηση).

## Backups

- `backups/2026-12-21-e166-unchanged-name/categories_provider.dart`, `categories_provider_test.dart` — πριν τις αλλαγές κώδικα/tests.
- `backups/2026-12-21-e166-docs/DESIGN.md`, `error_list.md`, `oldsessions.md` — πριν την τεκμηρίωση.

## Εκκρεμότητες

- **E166:** ✅ FIXED.
- **E154:** ✅ FIXED (το follow-up E166 έκλεισε — δεν απομένει ανοιχτό σημείο από E154).
- Ανοιχτά συνολικά **11** (6 audit + AUD-006-R4 + E128 + E161–E163) — βλ. `error_list.md`.
