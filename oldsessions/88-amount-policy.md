# 88 — Ενιαία πολιτική ελληνικών αριθμών/ποσών (AUD-034…037)

**Ημερομηνία:** 2026-12-05 · **Έκδοση:** `2.3.28+35` · **Ευρήματα:** AUD-034 (P1), AUD-035 (P1), AUD-036 (P1), AUD-037 (P2) → ✅ FIXED

## Απόφαση

Μία κεντρική γραμματική για **όλα** τα ποσά, χωρίς τοπικούς parsers:

| # | Κανόνας |
|---|---|
| 1 | Είσοδος χρήστη: κόμμα δεκαδικών, τελεία χιλιάδων· `1.5` **μη έγκυρο**, `1.500` = 1500 |
| 2 | Αποθηκευμένα: machine-first (`1.500` = 1,5), αλλιώς ελληνική γραμματική· όριο Firestore **1 δισ.** |
| 3 | Μη αναγνώσιμη αποθηκευμένη τιμή → `null` (ποτέ σιωπηλό `0.0`) |
| 4 | Τριπλή κατάσταση: `AmountValid` / `AmountEmpty` / `AmountInvalid` |
| 5 | Κεντρική πύλη πριν από αποθήκευση· restore/duplicate abort σε μη αναγνώσιμο ποσό |
| 6 | Ποσοστό στόχου: ακέραιο **1–50**· converter: χωρίς όριο 1 δισ., έως 10 δεκαδικά |
| 7 | Εμφάνιση μέσω `NumberDisplay` (el_GR, χωρίς εκθετική μορφή) |

## Αλλαγές

| Αρχείο | Τι άλλαξε |
|---|---|
| `core/utils/amount_parser.dart` (νέο) | `AmountParseResult`, `AmountFieldPolicy` (money/budget/initialBalance/pricePerLiter/liters/dimension/percentage/converter), `parseAmountInput`, `validateAmountInput`, machine-first `parseStoredAmount` |
| `core/utils/number_display.dart` (νέο) | `decimal` / `percent` / `quantity` / `rate` / `compact` με `el_GR`, ασφαλές `—` για μη πεπερασμένα |
| `core/widgets/custom_currency_field.dart` | Policy-driven πεδίο, tri-state `onResult`, `externalErrorText`, blur formatting μόνο σε έγκυρη τιμή |
| `core/utils/currency_formatter.dart` | Νέο `formatForInput`· αφαίρεση παλιού parsing και `StringCurrencyExtension` |
| `core/utils/message_policy.dart` | Ενιαία μηνύματα μορφής/ορίων και `restoreUnreadableAmount` |
| `transaction_entry_details_step.dart`, `transaction_entry_state.dart`, `transaction_edit_sheet.dart` | Ποσό μέσω policy, prefill `parseStoredAmount` + `formatForInput`, save gate, preview |
| `input_budget_page.dart` | Save gate που σαρώνει **όλα** τα controllers, ανοίγει την πρώτη κατηγορία με σφάλμα και κάνει scroll· κενό/μηδέν = αφαίρεση με επιβεβαίωση |
| `accounts_page.dart`, `account_restore_policy.dart`, `account_restore_service.dart`, `account_duplicate_service.dart` | Αρχικό υπόλοιπο policy/save gate· `unreadableAmount` abort στο preview και στο fresh plan πριν από κάθε γραφή |
| `options/oil/*` | Τιμή/λίτρα έως 3 δεκαδικά, διαστάσεις έως 2· μη έγκυρο κείμενο δεν μηδενίζει· oil displays |
| `unit_converter_page.dart` | Converter policy, κενό/μη έγκυρο → `—`, χωρίς `eE` στο input, `NumberDisplay` |
| `stats3_page.dart`, `stats4_budget_page.dart`, `home_page.dart`, `chart_helpers.dart` | Ενιαία εμφάνιση ποσών/ποσοστών· percentage 1–50 και φραγή υπολογισμού |
| `test/unit/core/utils/amount_parser_test.dart`, `number_display_test.dart` (νέα), `currency_formatter_test.dart`, `chart_helpers_test.dart` | Νέα cases + ενημέρωση προσδοκιών (`tooManyDecimals`, `zero`) |

**Τι δεν άλλαξε:** `firestore.rules`, schema, providers, routes, dependencies,
`README.md`, `AGENTS.md`. Καμία νέα αποθηκευμένη δομή.

## Συμπεριφορά

- Μη έγκυρη είσοδος (`1.5`, υπερβολικά δεκαδικά, αρνητικό, μηδέν όπου απαγορεύεται) → inline μήνυμα και μπλοκαρισμένη αποθήκευση.
- Blur/ENTER μορφοποιεί μόνο έγκυρη τιμή· το μη έγκυρο κείμενο μένει για διόρθωση.
- Προϋπολογισμός: κρυφό μη έγκυρο πεδίο ανοίγει/οδηγεί στο σφάλμα αντί να αποθηκευτεί σιωπηλά.
- Επαναφορά/διπλότυπο: μη αναγνώσιμο αποθηκευμένο ποσό → ματαίωση πριν από οποιαδήποτε εγγραφή.
- Πετρέλαιο: μη έγκυρη διάσταση δεν αντικαθίσταται από `0`· αγορά με μη έγκυρη τιμή/λίτρα μπλοκάρεται με προειδοποίηση.
- Μετατροπέας: μη έγκυρο/κενό → `—`· Stats4: ποσοστό εκτός 1–50 ή δεκαδικό → φραγή υπολογισμού.

## Quality gates

- `flutter analyze` **0 errors / 0 warnings / 0 info**.
- `flutter test` **636/636**.
- `flutter build apk --debug` ✅ · εγκατάσταση σε POCO X3 ✅.
- Device test: POCO X3 ✅ (build 2.3.28+35).

## Εκκρεμότητες

- **AUD-038 (P3, OPEN):** στη Δεξαμενή Πετρελαίου, μη έγκυρη διάσταση δείχνει inline σφάλμα αλλά η αποθήκευση συνεχίζει με τις τελευταίες έγκυρες τιμές και εμφανίζει success. Καταγράφηκε στο `error_list.md`· δεν διορθώθηκε σε αυτό το session (εκτός εγκεκριμένου scope).

## Backups

`backups/2026-12-05-amount-policy/` — 27 αρχεία κώδικα/tests/docs + `final-docs/` με τα τρία docs πριν από την τελική ενημέρωση.
