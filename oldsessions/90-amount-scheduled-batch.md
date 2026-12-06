# 90 — Batch διορθώσεων 05–06/12/2026 (AUD-050/052–057, AUD-040/041/043/044)

**Ημερομηνία:** 2026-12-06 · **Έκδοση:** `2.3.29+36` · **Ευρήματα:** AUD-050/052–057 + AUD-040/041/043/044 → ✅ FIXED (11)

## Πλαίσιο

Μετά το AUD-038 (κεφ. 89) εκτελέστηκαν 13 commits σε δύο ημέρες: επτά διορθώσεις στην πολιτική/εμφάνιση ποσών (05/12) και τέσσερις σε προγραμματισμένες κινήσεις/μεταφορές (06/12), μαζί με δύο UX commits για τις εκκρεμείς προγραμματισμένες. Καμία αλλαγή σε `firestore.rules`, schema ή dependencies· κανένα version bump.

## Αλλαγές

### Ποσά & εμφάνιση (05/12)

| Εύρημα | Τι άλλαξε |
|---|---|
| **AUD-050** (P1) | `_greekPattern` στο `amount_parser.dart`: το ακέραιο μέρος είναι `0` ή ξεκινά από 1–9· `0.500`, `0.001`, `01.500`, `007` απορρίπτονται αντί να διαβαστούν ως 500/1/1500/7. |
| **AUD-052** (P1) | Αφαιρέθηκε το `FilteringTextInputFormatter` από το `CustomCurrencyField`· το κείμενο επικόλλησης μένει ως έχει (`-250`, `1 500`, `1e3`) και απορρίπτεται από τον parser με μήνυμα. |
| **AUD-053** (P3) | Το μήνυμα σφάλματος ποσού τυλίγεται (`helperMaxLines`) και το `enabledBorder` γίνεται κόκκινο χωρίς focus· widget tests light/dark. |
| **AUD-054** (P3) | Υπόλοιπα `toStringAsFixed` σε προγραμματισμένες (σελίδα + ειδοποιήσεις), πίτα/φόρμα budget και διπλό `€` → `CurrencyFormatter.format` (`1.500,50 €`). |
| **AUD-055** (P3) | Ποσοστά `graf_2/3/5/7` και σταθμισμένοι μήνες `stats2_averages_page` → `NumberDisplay` (`45,3%`). |
| **AUD-056** (P3) | `AmountFieldPolicy.pricePerLiter` δέχεται **4** δεκαδικά· τα prefill σε `future_level_card`/`purchase_history` δεν στρογγυλεύουν πλέον στα 3. |
| **AUD-057** (P3) | Μετατροπέας: αφαιρέθηκαν τα φίλτρα από τα 3 πεδία· νέο `_BlurErrorField` με μήνυμα + κόκκινο πλαίσιο στο blur αντί για σιωπηλό «—». |

### Προγραμματισμένες & μεταφορές (06/12)

| Εύρημα | Τι άλλαξε |
|---|---|
| **AUD-043** (P3) | `tagIds` περνούν από τη φόρμα στην `_saveScheduledTransaction` και στο `ScheduledTransactionsService` (single + και τα δύο σκέλη μεταφοράς)· τα tags γράφονται αντί για `[]`. |
| **AUD-044** (P3) | Η λίστα περνά `newNotes: result.notes ?? ''`· το κενό πεδίο σβήνει την παλιά σημείωση αντί να στέλνει `null`. |
| **AUD-041** (P2) | Σε μεταφορές με `transfer_peer_account_id`, η επεξεργασία δεν διαβάζει το peer leg: `peerAccountId = transfer_peer_account_id`, `oldPeerAmount = -oldThisAmount`. Legacy μεταφορές χωρίς το πεδίο συνεχίζουν με ανάγνωση. Έτσι offline edit δεν δηλώνεται ψευδώς `queued`. |
| **AUD-040** (P2) | Στη λίστα κινήσεων, pending scheduled (`is_scheduled && !is_executed`) ο κάδος καλεί `cancelScheduledTransaction` (typed `ScheduledCancelOutcome`) και όχι απλή `delete`· offline → «Η ακύρωση απαιτεί σύνδεση» χωρίς εγγραφή· reload μετά την ακύρωση. Μηνύματα στο `MessagePolicy`. |

### UX εκκρεμών προγραμματισμένων (06/12)

- Το κουμπί επεξεργασίας είναι disabled για pending scheduled, με tooltip και μήνυμα σε tap (`scheduledNotEditable`).
- Τα μηνύματα ακύρωσης (`scheduledCancelNeedsConnection`, `scheduledCancelled`, `alreadyExecuted`, `alreadyCancelled`, `notFound`, `inconsistentPair`, `cancelError`) μεταφέρθηκαν στο `MessagePolicy`.

## Commits

| Commit | Περιεχόμενο |
|---|---|
| `4f2e028` | AUD-050 + AUD-052 |
| `2857f64` | AUD-053 |
| `2e90a2f` | AUD-054 |
| `a5cf27d` | AUD-055 |
| `7dc4bda` | AUD-056 |
| `71f2362` (+`b4c97aa`) | AUD-057 |
| `9dfbd60`, `eccdb40` | AUD-043 |
| `7770062` | AUD-044 |
| `9269ece` | AUD-041 |
| `0d4da65` | AUD-040 |
| `e44001d`, `0280cef` | UX pending scheduled (disabled edit + μηνύματα) |

## Quality gates

- `flutter analyze` **0 errors / 0 warnings / 0 info**.
- `flutter test` **650/650** (06/12/2026).
- Rules αμετάβλητα: emulator **119/119**, deployed `family-economy-d1b4d`.
- Καμία αλλαγή σε schema/dependencies· `pubspec.yaml` παραμένει `2.3.29+36`.

## Τι δεν άλλαξε

- `firestore.rules`, `firestore.indexes.json`, models/schema, providers, navigation.
- Η ροή δημιουργίας/επεξεργασίας κίνησης εκτός από τα παραπάνω σημεία.
- Το `error_list.md` κρατά την ιστορική ανάλυση των ευρημάτων· οι στάσεις ενημερώθηκαν σε ✅ FIXED 06/12/2026.

## Εκκρεμότητες

- **AUD-039** (P1) παραμένει η επόμενη προτεραιότητα.
- **AUD-042** (P2) προς device debug· μετά AUD-026 (Low) και AUD-045…AUD-049.
- Σύνολο ανοιχτών μετά τη δέσμη: **17** (βλ. `error_list.md`).

## Backups

- `backups/2026-12-06-aud043/`, `backups/2026-12-06-aud044/`, `backups/2026-12-06-aud057/`.
- Docs sync: `backups/2026-12-06-docs-sync/`.
