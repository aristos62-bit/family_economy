# Session 63 (2026-12-02) — P2: διατήρηση `dimensions_by_type` στην αγορά καυσίμου

> **Κεφάλαιο 73/73** · **Ημερομηνία:** 2026-12-02 · **Σχετικά:** εύρημα από device test AUD-006e, `error_list.md` P2

### Πλαίσιο

Στο device test του AUD-006e βρέθηκε ότι μετά από αγορά καυσίμου το `users/{uid}/settings/oil_tank` είχε `dimensions_by_type = {}` αντί για τις αποθηκευμένες διαστάσεις (`horizontalCylinder: [80, 200, 0]`). Το φαινόμενο είναι προϋπάρχον και ανεξάρτητο από τα server timestamps.

### Αιτία

Στο `purchase_card.dart` (`_savePurchase`) το ενημερωμένο `TankSettings` ξαναχτίζεται με όλα τα πεδία **εκτός** από `dimensionsByType`. Το πεδίο παίρνει την default τιμή `const {}` και το `TankSettings.save()` — που κάνει `set(toMap(), SetOptions(merge: true))` — γράφει κενό map, σβήνοντας τις διαστάσεις όλων των τύπων δεξαμενής.

### Διόρθωση

| Αρχείο | Αλλαγή |
|---|---|
| `lib/presentation/screens/options/oil/purchase_card.dart` | `dimensionsByType: widget.settings.dimensionsByType` στον constructor του `updatedSettings` (γραμμή 140) |

Η αγορά συνεχίζει να ενημερώνει μόνο `currentHeight`, `avgCostPerLiter`, `litersAtLastPurchase`, `lastPurchaseDate` και `updated_at`· οι διαστάσεις περνούν αυτούσιες από το φορτωμένο `widget.settings`. Αν το doc δεν είχε `dimensions_by_type`, το `fromFirestore` συμπληρώνει ήδη τον τρέχοντα τύπο από τα παλιά πεδία, άρα η διόρθωση καλύπτει και legacy docs.

### Quality gates

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ **464/464** |
| Rules / pubspec / version | Χωρίς αλλαγή |

### Device test

Δεν εκτελέστηκε σε συσκευή σε αυτή τη φάση — απαιτεί rebuild/install. Η ροή ελέγχθηκε με ανάγνωση κώδικα (το `widget.settings` είναι το ίδιο αντικείμενο που φορτώνει το `oil_page`) και με τα παραπάνω gates. Το `settings/oil_tank` του demo χρήστη είχε ήδη επαναφερθεί στο snapshot πριν το device test του 006e.

### Backups

- `backups/2026-12-02-p2-oil-dims/purchase_card.dart.pre-fix`
- `backups/2026-12-02-p2-oil-dims/error_list.md.pre-fix`
- `backups/2026-12-02-p2-oil-dims/oldsessions.md.pre-fix`

### Αρχεία

- Κώδικας: `lib/presentation/screens/options/oil/purchase_card.dart` (1 γραμμή)
- Docs: `error_list.md` (P2 → ✅ FIXED), `oldsessions.md`, το παρόν κεφάλαιο
- **Χωρίς version bump**
