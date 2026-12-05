# 89 — Δεξαμενή Πετρελαίου: δέσμευση ορατών διαστάσεων πριν την αποθήκευση (AUD-038)

**Ημερομηνία:** 2026-12-05 · **Έκδοση:** `2.3.29+36` · **Εύρημα:** AUD-038 (P3) → ✅ FIXED

## Απόφαση

| # | Κανόνας |
|---|---|
| 1 | Η «Αποθήκευση ρυθμίσεων» δεσμεύει **όλες** τις ορατές τιμές πριν από τη γραφή (ό,τι φαίνεται στα πεδία, ακόμη και χωρίς ENTER) |
| 2 | Μη έγκυρη διάσταση → inline σφάλμα σε κάθε μη έγκυρο πεδίο, κεντρικό μήνυμα του πρώτου, scroll στη κάρτα· **καμία εγγραφή, κανένα success** |
| 3 | Κενή διάσταση = **0**, σύμφωνα με την υπάρχουσα `AmountFieldPolicy.dimension` (δεν μπλοκάρει) |
| 4 | Έγκυρο μη δεσμευμένο κείμενο δεν χάνεται σε άσχετο parent rebuild (`_syncControllers` conditional) |
| 5 | Αλλαγή τύπου δεξαμενής συνεχίζει να καθαρίζει πεδία/σφάλματα και να φορτώνει τις αποθηκευμένες διαστάσεις του νέου τύπου |

## Αλλαγές

| Αρχείο | Τι άλλαξε |
|---|---|
| `presentation/screens/options/oil/utils.dart` | Νέο tri-state `validateOilDimension` + `oilDimensionError` (κεντρική `MessagePolicy`)· `parseOilDimension` παραμένει ίδιο API· `buildNumberField` δέχεται προαιρετικά `externalErrorText`/`onResult` |
| `presentation/screens/options/oil/dimensions_card.dart` | Δημόσιο `DimensionsCardState`· `commitPendingValues()` → πρώτο `AmountInvalid` ή `null`· `_commitVisibleValues` (ορατά πεδία μόνο, κενό = 0, μία κλήση `onChanged` μόνο σε αλλαγή)· inline external errors ανά πεδίο· conditional `_syncControllers` με δείκτες τελευταίας κατάστασης· `KeyedSubtree` ανά τύπο ώστε να καθαρίζουν και τα εσωτερικά σφάλματα των πεδίων· `mounted` guard στο post-frame |
| `presentation/screens/options/oil_page.dart` | `GlobalKey<DimensionsCardState>`· σειρά save: `_isSaving` → offline → `_settings` → `unfocus` → δέσμευση· fail closed αν λείπει το state· μπλοκάρισμα με `AppMessenger.error` + scroll (250 ms, alignment 0.1)· success μόνο μετά την επιτυχή εγγραφή |
| `test/unit/presentation/screens/options/oil/dimensions_card_test.dart` (νέο) | 6 widget tests: `1.5` invalid/χωρίς `onChanged`, `1,5` → 1.5, κενό 200 → 0, rebuild διατηρεί κείμενο, αλλαγή τύπου καθαρίζει/συγχρονίζει, μη ορθογώνιος αγνοεί κρυφό dim3 |

**Τι δεν άλλαξε:** `firestore.rules`, schema, `TankSettings`/`save`, `TankCalculator`, ροή
αγοράς (`purchase_card.dart`), `PurchaseHistorySheet`, providers, navigation, layout,
μηνύματα επιτυχίας/προειδοποίησης, full-page error αποτυχημένης εγγραφής (AUD-041),
ανάγνωση αποθηκευμένων δεδομένων (AUD-039/040). Καμία νέα εξάρτηση.

## Συμπεριφορά

- `1.5` (τελεία δεκαδικών) → inline «Μη έγκυρη μορφή αριθμού…», κεντρικό μήνυμα, scroll στη κάρτα· τίποτα δεν γράφεται.
- `1,5` → δεσμεύεται ως 1.5 και ακολουθεί η κανονική εγγραφή.
- Κενό πεδίο με παλιά τιμή 200 → δεσμεύεται ως 0.
- Διόρθωση πεδίου καθαρίζει το inline σφάλμα του (μέσω `onResult`).
- Άσχετο rebuild (π.χ. αλλαγή ύψους) δεν αντικαθιστά έγκυρο μη δεσμευμένο κείμενο.
- Αλλαγή τύπου: νέο state πεδίων, καθαρά σφάλματα, διαστάσεις του νέου τύπου.

## Quality gates

- `flutter analyze` **0 errors / 0 warnings / 0 info**.
- `flutter test` **642/642** (6 νέα).
- `flutter build apk --release` ✅ · εγκατάσταση σε POCO X3 ✅.
- Device test: POCO X3 ✅ (build 2.3.29+36).

## Backups

`backups/2026-12-05-aud038/`: `dimensions_card.dart`, `oil_page.dart`, `utils.dart`,
`pubspec.yaml`, `error_list.md`, `DESIGN.md`, `oldsessions.md`.
