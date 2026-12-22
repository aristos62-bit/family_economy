# 134 — E160 (TalkBack semantic helpers & checkboxes) / E164 / E165: ανακοινώσεις & SPoT στα Προϋπολογισμό/Στατιστικά

**Ημερομηνία:** 2026-12-21 · **Έκδοση:** 2.4.27+67 (χωρίς bump) · **Ευρήματα:** E160 ✅, E164 ✅, E165 ✅

## Πλαίσιο

- **E160:** τα `Semantics(label:…, button: true, child: IconButton/TextButton/ElevatedButton)` χωρίς `excludeSemantics`/`container`/`MergeSemantics` δημιουργούσαν ξεχωριστό μη-clickable outer node + κενό/διαφορετικό clickable inner node → TalkBack λέει σκέτο «κουμπί»/«Ακύρωση» και «…κουμπί, απενεργοποιημένο» σε προσωρινά disabled κουμπιά. Αντιμετωπίζεται σταδιακά με κοινά SPoT helpers.
- **E164:** στη ροή προγραμματισμένης κίνησης η ανακοίνωση focus μετά το κουμπί «Αποθήκευση κίνησης» ακουγόταν πριν την κύρια ανακοίνωση αποθήκευσης (`FocusScope.of(context).unfocus()`).
- **E165:** στη σελίδα Προϋπολογισμών η κάρτα προϋπολογισμού ανακοινωνόταν δύο φορές (label + liveRegion «Πορεία/Σύνολο» συγχωνευμένα σε ένα node) και με παραπλανητικό hint «Πατήστε για επιλογές ή λεπτομέρειες» ενώ δεν ήταν clickable· επιπλέον τα ορατά κείμενα κάρτας/κατηγορίας/υποκατηγορίας διπλασίαζαν το label.

## Αποφάσεις

- **SPoT helpers στο `AccessibilityService`:** `semanticButton` → `Semantics(container: true, label, hint, button: true, enabled: onPressed != null, excludeSemantics: true, onTap: onPressed, child: child)`. Προστέθηκαν `semanticIconButton(label, button: IconButton, hint)` και `semanticMaterialButton(label, button: ButtonStyleButton, hint)` που διαβάζουν `button.onPressed` για το `enabled`.
- **Σταδιακή εφαρμογή E160** ανά ομάδα οθονών, με TalkBack επιβεβαίωση ανά ομάδα.
- **E164:** `FocusManager.instance.primaryFocus?.unfocus()` αντί `FocusScope.of(context).unfocus()` στη γραμμή 737 του `transaction_entry_details_step.dart` (όχι αλλαγή δομής ροής).
- **E165:** `container: true` σε κάρτα/liveRegion/κατηγορία/υποκατηγορία, αφαίρεση hint από μη-clickable κάρτα, `ExcludeSemantics` στα ορατά κείμενα (κάρτα: όνομα/λογαριασμός/διάρκεια· κατηγορία/υποκατηγορία: ορατά ποσά/ποσοστά/ετικέτες). Το «Σελίδα Προϋπολογισμών…» (`announceAfterFirstFrame`) μένει ως έχει κατά απόφαση χρήστη. Το «επιλεγμένο» προέρχεται από το `selected=true` της καρτέλας bottom nav (φυσιολογική συμπεριφορά TalkBack).
- Χρήση `uiautomator dump` + parsing XML για επιβεβαίωση του accessibility tree πριν/μετά (ένα node ανά κάρτα, ξεχωριστό liveRegion).
- **Υπόλοιπα σημεία E160 (36 σε 11 αρχεία):** ίδια λογική helpers· στα σημεία με `selected` (περίοδοι Γραφημάτων, `FilterChip`, «Από/Προς» μετατροπέα) χειροκίνητο `Semantics(container/button/selected/enabled/excludeSemantics/onTap)` χωρίς επιπλέον «(επιλεγμένο)» στο label (διπλή ανάγνωση)· inline async closures → τοπικές συναρτήσεις (`pickDate`, `pickEditDate`, `swapCurrencies`, `searchCrypto`, `selectCustomPeriod`). `_WatchedCryptoCard`: εξωτερικό node κάρτας με `onTap` χωρίς `excludeSemantics` (για να μη χαθεί το «Αφαίρεση») + `excludeFromSemantics: true` στο `GestureDetector` και `ExcludeSemantics` στα ορατά παιδιά.
- **Checkboxes `stats_page.dart`:** custom labels/ανακοινώσεις με `semanticButton` όπως στο `tag_stats_page.dart` (Έσοδα/Έξοδα, λογαριασμοί, κατηγορίες, υποκατηγορίες, σχόλια)· ημερομηνίες χωρίς «Τρέχουσα» + `announcePolite`.
- **«Τρέχουσα/Τρέχον» σε labels επιλογής:** αφαίρεση παντού (`general_view_page`, `graf_5_page`, `graf_7_monthly_trend_page`, `purchase_card`, `calendar_page`, `stats_page`) → «Επιλεγμένη περίοδος/κατηγορία/ημερομηνία», «Επιλεγμένο», «Μήνας».

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/accessibility/accessibility_service.dart` | Προστέθηκαν `semanticIconButton` / `semanticMaterialButton` (SPoT helpers E160) με βάση το `semanticButton`. |
| `test/unit/core/accessibility/accessibility_service_semantic_button_test.dart` | Νέο: 7 tests για τα helpers. |
| `lib/presentation/screens/transactions/transactions_show_page.dart` | Pilot E160: 7 σημεία helpers. |
| `lib/presentation/screens/transactions/transaction_entry_details_step.dart` | E160: 4 σημεία helpers· E164: `FocusManager.instance.primaryFocus?.unfocus()` (γρ. 737). |
| `lib/presentation/screens/transactions/widgets/transaction_edit_sheet.dart` | E160 ομάδα «Κινήσεις»: helpers (`semanticMaterialButton` κ.λπ.). |
| `lib/presentation/screens/budget/budget_page.dart` | E160 ομάδα Budget: 8 σημεία helpers/χειροκίνητα Semantics· E165: `container: true` σε κάρτα/liveRegion/κατηγορία/υποκατηγορία, αφαίρεση hint, `ExcludeSemantics` σε ορατά κείμενα. |
| `lib/presentation/screens/budget/input_budget_page.dart` | E160 ομάδα Budget: 3 σημεία σε date field/«Άκυρο»/«Αποθήκευση» με τοπική `pickDate`. |
| `lib/presentation/screens/stats/stats4_budget_page.dart` | E160 ομάδα Budget: 9 σημεία (export appbar/κάτω, chevron, «Υπολόγισε Στόχο», αποθήκευση)· `_PeriodChip` χειροκίνητο `Semantics` με `selected`· αφαίρεση εξωτερικού `Semantics(button:true)` σε μη-clickable card και helper στο πραγματικό `ElevatedButton.icon`. |
| `lib/presentation/screens/stats/tag_stats_page.dart`, `lib/presentation/screens/tags/tags_management_page.dart` | E160 ομάδα Tags/Στατιστικά: 10 σημεία· checkboxes με `semanticButton` custom label/ανακοινώσεις (Έσοδα/Έξοδα, λογαριασμοί, tags, σχόλια). |
| `unit_converter_page.dart` (10), `stats3_page.dart` (7), `stats_page.dart` (5), `stats2_averages_page.dart` (5), `general_view_page.dart` (3), `calendar_page.dart`, `graf_6_page.dart`, `view_option_page.dart`, `scheduled_transactions_page.dart`, `purchase_card.dart`, `purchase_history.dart` (1 έκαστο) | E160 υπόλοιπα 36 σημεία σε 11 αρχεία· side-effect fixes (`selected` labels, crypto card). |
| `stats_page.dart` (Ανάλυση Εσόδων/Εξόδων) | Ημερομηνίες `Ημερομηνία από/έως: …` + ανακοινώσεις επιλογής· custom labels/ανακοινώσεις σε 5 ομάδες checkboxes. |
| `general_view_page.dart`, `graf_5_page.dart`, `graf_7_monthly_trend_page.dart`, `purchase_card.dart`, `calendar_page.dart` | Αφαίρεση «Τρέχουσα/Τρέχον» από labels επιλογής. |
| `error_list.md` | E160 → ✅ FIXED· ενημέρωση συνόλων/κεφαλίδας. |
| `oldsessions.md` | Κεφ. 134, τρέχουσα κατάσταση. |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0) σε κάθε βήμα.
- `flutter test` ✅ **1318/1318** (7 νέα tests helpers E160).
- `flutter build apk --debug` + install ✅ (2.4.27+67).

## Device test

Device test: POCO X3 ✅ (build 2.4.27+67)

## Backups

- `backups/2026-12-21-e160-semantic-button/`, `backups/2026-12-21-e160-semantic-icon-button/` — SPoT helpers.
- `backups/2026-12-21-e160-pilot-transactions-show/` — pilot.
- `backups/2026-12-21-e160-group-a-transactions/` — ομάδα «Κινήσεις».
- `backups/2026-12-21-e164-save-unfocus/transaction_entry_details_step.dart` — E164.
- `backups/2026-12-21-e160-group-b-budget/` — ομάδα Budget.
- `backups/2026-12-21-e164-budget-card-semantics/` — E165 φάση 1 (container/hint).
- `backups/2026-12-21-e164-budget-double-labels/` — E165 φάση 2 (ExcludeSemantics).
- `backups/2026-12-21-docs-e160-e164/` — `error_list.md`, `oldsessions.md` πριν την τεκμηρίωση.
- `backups/2026-12-21-e160-group-c-tags/`, `backups/2026-12-21-e160-tag-stats-checkbox-custom-label/`, `backups/2026-12-21-e160-tag-stats-checkbox-announce/` — ομάδα Tags/checkboxes.
- `backups/2026-12-21-e160-remaining-36/` — υπόλοιπα 36 σημεία (11 αρχεία).
- `backups/2026-12-21-e160-side-effect-fixes/` — διορθωτικά side effects.
- `backups/2026-12-21-e160-stats-page-fixes/` — Ανάλυση Εσόδων/Εξόδων + «Τρέχουσα».
- `backups/2026-12-21-docs-e160-final/` — docs πριν το κλείσιμο E160.

## Εκκρεμότητες

- **E160:** ✅ FIXED (device pass, όλα τα σημεία).
- Ακόμα ανοιχτά: **E161–E163** και σύνολο **8 ανοιχτά** audit (βλ. `error_list.md`).
