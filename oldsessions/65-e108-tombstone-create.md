# Session 56 (2026-11-30) — E108: tombstone create σε σκέλος μεταφοράς που λείπει

> **Κεφάλαιο 65/65** · **Ημερομηνία:** 2026-11-30 · **Σχετικά:** E108, E11, L23, SEC-007, `firestore.rules`

### Πλαίσιο

Εύρημα: η διαγραφή μεταφοράς γράφει tombstone με `set(merge)` στα δύο legs.
Αν το ένα leg **λείπει** (E11/L23), το `set(merge)` γίνεται **create** με μόνο
`{deleted, updated_at}`. Το `create` των `transactions` του SEC-007 απαιτεί
`amount` → PERMISSION_DENIED σε **όλο** το batch, άρα η διαγραφή της μεταφοράς
(και το account-delete cascade) αποτυγχάνει.

### Αιτία

Το rewrite του SEC-007 (`fa7e887`) αντικατέστησε το ανοιχτό create
(`isOwner() && parentActive()`) με πλήρες payload validation που απαιτεί
`amount`. Το missing-leg create ήταν πάντα νόμιμο πριν — απλώς δεν είχε
καταγραφεί ως εξαίρεση και δεν είχε test.

| Ροή | Payload (`set(merge)`) | Πριν `fa7e887` | Μετά `fa7e887` |
|---|---|---|---|
| Διαγραφή μεταφοράς (`transactions_actions_service.dart:378-392`) | `{deleted, updated_at}` | allow | **deny** (λείπει `amount`) |
| Διαγραφή λογαριασμού (`:976-980`, χρήση `:995-996, :1066-1069`) | `{deleted, annulled_by_account_deleted, updated_at}` | allow | **deny** |

Το υπάρχον test (`firestore.rules.test.js:316-331`) έκανε `update()` σε
υπαρκτό doc, άρα δεν κάλυπτε το create.

### Διόρθωση (rules-only)

`firestore.rules`, μέσα στο `match /transactions/{transactionId}`:

- `isTombstoneCreate()` — keys ⊆ `['deleted','updated_at','annulled_by_account_deleted']`,
  `deleted == true`, `updated_at is timestamp`, marker ≤128.
- `isFullCreate()` — το παλιό πλήρες payload (`amount` number, `deleted` bool,
  `updated_at` timestamp, `notes` ≤500 ή null, marker ≤128).
- `allow create: isOwner() && subCreateOk() && (isTombstoneCreate() || isFullCreate())`.

Το `parentActive()` παραμένει μέσω `subCreateOk()`· updates και πλήρη creates
δεν άλλαξαν. Δεν μπήκε existence check στην εφαρμογή γιατί θα χαλούσε τη
διαγραφή offline.

### Tests

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `npm run test:rules` | ✅ **26/26** (22 παλιά + 4 νέα) |
| Νέο: batch (υπάρχον leg update + missing leg tombstone) | ✅ allow |
| Νέο: tombstone create με `annulled_by_account_deleted` | ✅ allow |
| Νέο: tombstone create με επιπλέον πεδίο | ✅ deny |
| Νέο: ελλιπές create με `deleted:false` | ✅ deny |
| `flutter analyze` | ✅ 0 errors / 0 warnings / 0 info |
| `flutter test` | ✅ **429/429** (καμία αλλαγή Dart) |

Επιπλέον probed στον emulator πριν το edit: `serverTimestamp()` σε create
περνά ως `timestamp`, και full create με `amount` συνεχίζει να περνά.

### Deploy

`firebase deploy --only firestore:rules` → ✅ compiled + released στο
`cloud.firestore` (project `family-economy-d1b4d`).

### Device test (POCO X3 NFC, `9593c01e`, Android 12, build 2.3.20+27)

Λογαριασμός `demo@yahoo.com`. Προσομοίωση missing leg: δημιουργία transfer
1 € Alfa → E26-B από την εφαρμογή, φυσική διαγραφή του peer leg μέσω REST,
μετά διαγραφή του transfer από την εφαρμογή.

| # | Έλεγχος | Αποτέλεσμα |
|---|---|---|
| 1 | Transfer 1 € Alfa → E26-B | ✅ group `04494fea…`, Alfa −1, E26-B +1 |
| 2 | Διαγραφή peer leg μέσω REST | ✅ 404 (missing) |
| 3 | Διαγραφή transfer από την εφαρμογή | ✅ χωρίς σφάλμα· το item εξαφανίστηκε |
| 4 | REST: missing leg | ✅ υπάρχει ως tombstone με **μόνο** `{deleted, updated_at}` (χωρίς `amount`) |
| 5 | REST: υπάρχον leg | ✅ `deleted=true`, `updated_at` ενημερώθηκε |
| 6 | Υπόλοιπα | ✅ Alfa 10.003 €, E26-B 2.500 € (επανήλθαν) |

### Περιορισμός

Κάθε create-tombstone κάνει 2 access calls (`exists` + `get` από το
`parentActive()`). Σε account-delete pair-chunks (έως 499 writes), αν ένα chunk
περιέχει 10+ missing legs, το batch μπορεί να φτάσει το όριο των 20 access
calls. Είναι η ίδια συμπεριφορά με πριν το `fa7e887` και αφορά μόνο παθολογικά
δεδομένα· δεν άλλαξε το chunking (θα επηρέαζε offline/απόδοση). Πιθανό
μελλοντικό optimization: `parentActive()` με ένα `get()` αντί `exists` + `get`.

### Αρχεία

- `firestore.rules` — `isTombstoneCreate()`/`isFullCreate()` + νέο `allow create`
- `tools/rules_test/firestore.rules.test.js` — 4 νέα checks
- `DESIGN.md` — §7.1/§7.2/§12 (εξαίρεση E108, 26 checks)
- `error_list.md` — E108 ✅ FIXED + αιτία/όριο 20 calls
- `oldsessions.md` — ευρετήριο/κατάσταση
- Backups: `backups/2026-11-30-e108-tombstone-create/`

**Commit:** `07903cc`
