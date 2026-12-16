# 111 — AUD-047: καθυστερημένη απόρριψη queued εγγραφής + ειλικρινής Web προειδοποίηση

**Ημερομηνία:** 2026-12-16 · **Έκδοση:** 2.4.14+54 · **Εύρημα:** AUD-047 (P3) → ✅ FIXED

## Στόχος

Καμία queued εγγραφή κίνησης να μη χάνεται σιωπηλά: επέκταση E120 (journal + reconciler) με μόνιμο banner για απορρίψεις, ειλικρινή προειδοποίηση στο Web (memory-only ουρά) και χειρισμό late error — χωρίς νέο μηχανισμό, rules/schema ή αυτόματη επανεγγραφή.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `core/utils/offline_transaction_journal.dart` | Νέο kind `delete` (ρητό wire literal, `v=1`)· `_trim` με όριο 50 και προτεραιότητα στα pending (θυσιάζονται πρώτα τα παλαιότερα rejected), κοινή για `encode`/`upsert` |
| `core/services/offline_transaction_reconciler.dart` | Κλάδος `delete`: doc λείπει ή `deleted:true` → clear, αλλιώς rejected(unknown)· `_publishRejected` dedupe (καμία ειδοποίηση αν δεν άλλαξε η λίστα)· `_notifyRejected` ουδέτερο κείμενο + timeout 3s |
| `core/utils/message_policy.dart` | `queuedMessage(isWeb, verification)`, `queuedWebWarning` + `queuedWebWarningDuration` 8″, λεκτικά banner (`rejectedEntryLine`, υπόδειξη «ισχύει για όλες»), `rejectedBanner*` |
| `core/widgets/offline_rejected_banner.dart` | **Νέο**: μόνιμο banner (τίτλος/πλήθος, έως 3 γραμμές + «+N ακόμη», υπόδειξη, «Κατάλαβα» → clearRejected + κενό notifier)· injectable notifier + uid· `Semantics` liveRegion |
| `presentation/screens/transactions/transactions_show_page.dart` | Offline delete journal με guard `txUuid` + αφαίρεση σε μη-queued· `onLateError` → reconcile (delete/edit)· queued μήνυμα Web warning 8″ χωρίς persist· banner στο body· listener/dispose sto reconciler |
| `presentation/screens/transactions/transaction_entry_details_step.dart` | `onLateError` → reconcile (create/scheduledCreate)· `_showOutcomeMessage(needsVerification)` με `queuedMessage` (Web warning 8″) |
| `presentation/screens/home/home_page.dart` | Banner πάνω από `Expanded(PageView)` |
| `main.dart` | Auth listener καθαρίζει το `rejected` notifier σε sign-out και πριν από κάθε sign-in reconcile |
| Tests | journal delete/trim, service delete, reconciler delete/POSTPONE/dedupe, message_policy, νέο `offline_rejected_banner_test.dart` |

## Residuals (DESIGN §11)

- L43: offline edit μόνο ποσού → ίδιες αναφορές → παραμένει σιωπηλή απώλεια· κανένα ψευδές μήνυμα.
- Μεταφορές create/scheduled/edit χωρίς journal· delete καλύπτεται.
- L46: UI χωρίς widget tests (καλύπτεται από analyze + χειροκίνητο smoke).
- L47: reconcile race — νέα γραμμή πιάνεται στον επόμενο γύρο/εκκίνηση.
- L48: «Κατάλαβα» καθαρίζει όλα τα rejected (δηλώνεται στην υπόδειξη).
- Όριο 50 / downgrade / `_notifyRejected` χωρίς unit test.

## Quality gates

`flutter analyze` ✅ No issues found · `flutter test` ✅ **953/953** · `flutter build apk --debug` ✅ · `flutter build web` ✅ · Chrome smoke Web ✅ (κεφ. 112).

Device test: POCO X3 ✅ (build 2.4.14+54)
