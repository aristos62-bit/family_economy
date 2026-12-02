# Session 53 (2026-11-29) — SEC-007: device tests 15–20

> **Κεφάλαιο 62/62** · **Ημερομηνία:** 2026-11-29 · **Σχετικά:** SEC-007, SEC-008, E106

### Πλαίσιο

Ολοκλήρωση των device tests 15–20 της φάσης SEC-007/008 σε POCO X3
(`9593c01e`, `com.example.family_economy`, debug build `2.3.20+27`).
Τα tests 15–20 εκτελέστηκαν από τον assistant μέσω `adb`· ο χρήστης
δημιούργησε τον λογαριασμό δοκιμής `test@yahoo.com` / `********` (test 15).

### Αποτελέσματα

| # | Έλεγχος | Αποτέλεσμα | Στοιχεία |
|---|---|---|---|
| 15 | Εγγραφή νέου λογαριασμού | ✅ PASS | root doc 20 πεδία, `onboarding_completed:true`, 1 account, 14 categories |
| 16 | Banner denial με tag 62 πεδίων | ✅ PASS | `TEST-DENY` ανέπαφο· banner παραμένει μετά από νέο snapshot· κλείσιμο με Χ |
| 17 | Batch budget (νέο + soft-delete) | ✅ PASS | `Starting 1 budgets + 1 deletes` → `Server confirmed 2 writes`· παλιό `deleted:true`, νέο 150 € |
| 18 | Προφίλ `updated_at` | ✅ PASS | `updated_at` = `2026-11-29T17:28:38.905Z` (serverTimestamp), `display_name` = «Test» |
| 19 | Dark / 320 dp / 600 dp | ✅ PASS | `wm density 540` (320 dp) & `288` (600 dp)· Home + Προϋπολογισμοί χωρίς overflow· reset σε 440 |
| 20 | Clean install | ✅ PASS | `pm clear` → login → Home χωρίς deny (listeners για `2myjS2…`, μηδέν permission errors) |

### Test 16 — λεπτομέρειες

- Δημιουργήθηκε tag `test-deny-61` με 62 πεδία μέσω Admin REST (όριο κανόνα: 60).
- Αλλαγή ονόματος από UI → banner «Η αλλαγή δεν αποθηκεύτηκε. Ελέγξτε τα στοιχεία και δοκιμάστε ξανά.»
- Server-side: `name: TEST-DENY`, `updated_at` αμετάβλητο.
- Νέο tag `NEW-TAG` από UI → νέο snapshot, banner παραμένει (late-denial handler OK).

### Test 17 — λεπτομέρειες

- Δημιουργία `TestBudget` (Διατροφή 100 €) → 1 write, 18 πεδία.
- Επεξεργασία σε 150 € → `BATCH SAVE: Starting 1 budgets + 1 deletes` → `2 writes`.
- Server: `4Q4JQ2…` `deleted:true` + `JGMCm1…` `deleted:false` 150 € — ατομικό, χωρίς μερικό write.

### Εύρημα E106 (νέο, ⏳ OPEN)

Κατά το test 17, η επεξεργασία budget χωρίς επιλεγμένο φίλτρο κατηγορίας:

- Η φόρμα δείχνει μόνο το dropdown «Φίλτρο Κατηγοριών»· η λίστα κατηγοριών
  εμφανίζεται **μόνο** με επιλεγμένο φίλτρο (`input_budget_page.dart:1087`).
- Σε edit mode το φίλτρο δεν αρχικοποιείται και το «Ποσό» μένει **κενό**
  ακόμη και μετά την επιλογή «Διατροφή».
- Αποθήκευση → `Starting 0 budgets + 1 deletes` → το παλιό doc γίνεται
  `deleted:true` χωρίς νέο doc (απώλεια προϋπολογισμού).
- Πιθανή αιτία: το prefill/controller init τρέχει μόνο μία φορά στο
  `_isLoading` post-frame (`input_budget_page.dart:647-733`) και δεν
  επαναλαμβάνεται όταν φορτώσουν οι κατηγορίες.
- Δεν διορθώθηκε — εκτός φάσης SEC-007/008· καταγράφηκε στο `error_list.md`.

### Καθαρισμός

- `firebase firestore:delete users/2myjS2N2ZJVZd7hIs5jK2gTAUeq2 --recursive --force`
  → root 404, 0 docs σε accounts/categories/budgets/tags/transactions.
- `accounts:batchDelete` → Auth lookup κενό για `test@yahoo.com`.
- Ο `test@yahoo.com` δεν ήταν στο `access_allowlist` (6 docs, ανενεργά).

### Quality gates

- Δεν έγιναν αλλαγές κώδικα σε αυτό το κεφάλαιο (μόνο docs).
- Προηγούμενα gates παρέμειναν: `flutter analyze` 0/0/0 · `flutter test` 416/416.
- Live ruleset: `29996b48-28e3-487e-a7b6-3a5d85f30209` (361 γρ., SHA `ce6e53c0…`).

### Εκκρεμότητες

- **E106** ⏳ OPEN — edit budget χάνει το ποσό και διαγράφει το budget.
- **SEC-008** ⏸️ DEFERRED (κεφ. 61) — allow-list ανενεργή, υποδομή έτοιμη.
- **SEC-010** ⏳ OPEN — επαλήθευση email στην εγγραφή.

### Backups

- `backups/2026-11-29-device-tests/B1-error_list.md`
- `backups/2026-11-29-device-tests/B2-oldsessions.md`
