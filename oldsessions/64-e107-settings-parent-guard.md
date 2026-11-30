# Session 55 (2026-11-30) — E107: guard γονέα στο update του `settings`

> **Κεφάλαιο 64/64** · **Ημερομηνία:** 2026-11-30 · **Σχετικά:** E107, SEC-006b, SEC-007, `firestore.rules`

### Πλαίσιο

Εύρημα: στο `settings` το `update` έχασε το `parentActive()` που είχε. Άμεση
συνέπεια: όσο το root doc είναι σημασμένο `deleted:true` (διαγραφή
λογαριασμού σε εξέλιξη), μια δεύτερη συσκευή μπορεί ακόμη να γράψει στο
`settings/oil_tank` με `set(merge:true)`.

### Αιτία

Δεν χάθηκε στο deploy· χάθηκε στο rewrite των κανόνων του SEC-007
(commit `fa7e887`).

| Έκδοση | `settings` |
|---|---|
| `6d44c64` (SEC-006b) | `allow read, delete: …;` + `allow create, update: … && parentActive();` |
| `fa7e887` (SEC-007) | `allow read, delete: if isOwner();` + `create: subCreateOk();` + `update: subUpdateOk();` |

Το `subUpdateOk()` είναι μόνο `keysOk() && userIdUpdateOk()` (`firestore.rules:69-71`),
ενώ το `parentActive()` μπήκε μόνο στο `subCreateOk()` (`:65-67`).

Γιατί συνέβη:

- Το SEC-007 ομαλοποίησε όλες τις Tier B υποσυλλογές στα δύο helpers.
- Το design (`DESIGN.md` §7.2, κεφ. 52 γρ. 38, κεφ. 60 γρ. 38) έλεγε «parentActive
  μόνο στα create» — για να μη σπάνε τα cascade deletes και να μη ξεπερνιέται
  το όριο των **20 access calls** στα batches.
- Το `settings` ήταν η μόνη αφανής εξαίρεση στον κώδικα: το `6d44c64` το είχε
  σκόπιμα σε `create, update` (μέρος του «second-device guard»), αλλά η εξαίρεση
  δεν καταγράφηκε ποτέ στο DESIGN/chapters και δεν είχε test.
- Το rewrite ακολούθησε τα docs· η ενιαία γραμμή `create, update` έγινε
  `create: subCreateOk()` + `update: subUpdateOk()` και το guard έμεινε μόνο
  στο create.
- Τα emulator tests (`tools/rules_test/firestore.rules.test.js:140-184`) έλεγχαν
  create και delete με `deleted:true`, **όχι update** — γι' αυτό πέρασαν 20/20.

### Επίπτωση

- Με `deleted:true`, η δεύτερη συσκευή μπορεί να κάνει **update** σε υπάρχον
  `settings/oil_tank` (και σε κάθε άλλη υποσυλλογή — το `settings` ήταν απλώς
  αυτό που είχε τον guard).
- Τα **creates** κόβονται από το `subCreateOk()`· τα **deletes** μένουν ελεύθερα
  για το cascade.
- Το `oil_tank` γράφεται με `set(merge:true)` (`oil_page.dart:230`,
  `tank_settings.dart:121`): αν το doc υπάρχει → update (επιτρέπεται), αν έχει
  διαγραφεί → create (κόβεται).
- Το cascade διαγράφει με doc references (`account_deletion_service.dart:227-277`),
  άρα ένα update δεν «σώζει» το doc από τη διαγραφή. Με τη σημερινή ροή δεν
  προκύπτει μόνιμο κατάλοιπο από αυτό και μόνο· το πρόβλημα είναι ότι σπάει το
  invariant «καμία εγγραφή μετά τον marker» και είναι defense-in-depth regression
  (ο client guard μπορεί να αργήσει ή να είναι offline· οι κανόνες είναι η
  τελευταία γραμμή). Αν αλλάξει το cascade, το παράθυρο μπορεί να γίνει διαρροή.

### Διόρθωση

`firestore.rules:321-327`:

```rules
// ✅ SETTINGS
// E107/SEC-006b: guard γονέα και στο update (όχι μόνο στο create).
match /settings/{settingId} {
  allow read, delete: if isOwner();
  allow create: if isOwner() && subCreateOk();
  allow update: if isOwner() && subUpdateOk() && parentActive();
}
```

Γιατί μόνο στο `settings`: εκεί οι εγγραφές είναι μεμονωμένα `set(merge)` —
2 access calls ανά update, κάτω από το όριο των 10 για single-doc requests.
Τα υπόλοιπα updates μένουν ως είχαν (create-only by design), ώστε να μην
κινδυνεύουν τα batched saves (π.χ. budgets) από το όριο των 20 access calls.

### Tests

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `npm run test:rules` | ✅ **22/22** (20 παλιά + 2 νέα) |
| Νέο: settings update με ενεργό root | ✅ allow |
| Νέο: settings update με `deleted:true` | ✅ deny |
| `flutter analyze` | ✅ 0 errors / 0 warnings / 0 info |
| `flutter test` | ✅ **429/429** (καμία αλλαγή Dart) |

### Deploy

`firebase deploy --only firestore:rules` → ✅ compiled + released στο
`cloud.firestore` (project `family-economy-d1b4d`).

### Device test (POCO X3 NFC, `9593c01e`, Android 12, build 2.3.20+27)

Λογαριασμός `demo@yahoo.com`. Το `settings/oil_tank` υπήρχε ήδη
(`tank_type=horizontalCylinder`, `dim1=80`, `dim2=200`, `current_height_cm=8.5`).

| # | Έλεγχος | Αποτέλεσμα |
|---|---|---|
| 1 | Ρυθμίσεις → Εργαλεία → Δεξαμενή Πετρελαίου | ✅ 8.5 πόντοι, 11%, 57.2 λίτρα |
| 2 | Αλλαγή ύψους 8.5 → 12.5 + Αποθήκευση | ✅ 16%, 100.3 λίτρα· REST `current_height_cm=12.5` |
| 3 | Έξοδος από τη σελίδα και επανείσοδος | ✅ 12.5 πόντοι, 16%, 100.3 λίτρα (persisted) |
| 4 | Επαναφορά 8.5 + Αποθήκευση | ✅ REST `current_height_cm=8.5`· UI 11%, 57.2 λίτρα |
| 5 | Logout + επαναφορά συσκευής | ✅ οθόνη σύνδεσης· `stayon=false`, timeout 60 s, auto-rotate on |

Στοιχεία: `device test/E107_device_test.md`, `device test/screenshots/e107_0*.png`,
`device test/logs/e107_*.xml`.

### Αρχεία

- `firestore.rules` — `allow update` στο `settings` + `parentActive()`
- `tools/rules_test/firestore.rules.test.js` — 2 νέα checks
- `DESIGN.md` — §7.1/§7.2/§7.3/§12 (εξαίρεση `settings`, 22 checks)
- `error_list.md` — E107 ✅ FIXED + αιτία/απόδειξη
- `oldsessions.md` — ευρετήριο/κατάσταση
- `device test/E107_device_test.md` + screenshots/logs
- Backups: `backups/2026-11-30-e107-settings-parent-guard/`

**Commit:** `{{COMMIT}}`
