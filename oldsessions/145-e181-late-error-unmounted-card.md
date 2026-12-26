# 145 - E181: late σφάλμα αγοράς μετά την αφαίρεση της κάρτας (root messenger)

**Ημερομηνία:** 2026-12-26 · **Έκδοση:** 2.4.35+75 (bump) · **Ευρήματα:** E181 → FIXED

## Πρόβλημα

- Στο `handleLateError` του `PurchaseCard` περνούσε `context: context` (`State.context`). Αν ο χρήστης είχε φύγει από τη σελίδα πριν έρθει το late σφάλμα, το `State.context` πετάει exception και το μήνυμα δεν εμφανιζόταν ποτέ — η αγορά είχε απορριφθεί χωρίς ειδοποίηση.
- Το υπάρχον test (`queued + late error`) κάλυπτε μόνο την περίπτωση που η κάρτα είναι ακόμη ανοιχτή.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/presentation/screens/options/oil/purchase_card.dart` | `handleLateError`: `context: mounted ? context : rootContext` και `localMessenger: mounted ? localMessenger : null` (με κλειστή κάρτα το μήνυμα πηγαίνει στον root messenger). |
| `test/unit/presentation/screens/options/oil/purchase_card_test.dart` | Νέο widget test: αφαίρεση κάρτας πριν το late error → rollback + μήνυμα `actionError('καταχώρησης αγοράς')` στον root messenger, χωρίς exception. |
| `DESIGN.md`, `error_list.md`, `oldsessions.md` | §1/§5.12, κατάσταση E181, ευρετήριο. |

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test --timeout 60s` → **1439/1439**.
- `flutter build apk --debug` → ✅ `2.4.35+75`.

## Backups

- `backups/2026-12-26-e181-late-error-context/` — pre-fix αντίγραφα κώδικα/tests/docs/`pubspec.yaml`.
