# 92 — AUD-042: πρώτη μεταφορά offline

**Ημερομηνία:** 2026-12-06 · **Έκδοση:** `2.3.31+38` · **Εύρημα:** AUD-042 (P2) → ✅ FIXED

## Device debug

Pixel 9 emulator, release `2.3.30+37`, δύο disposable χρήστες, από 2 λογαριασμοί
(100 € / 0 €) και καμία μεταφορά πριν.

| Δοκιμή | Ενέργεια | Αποτέλεσμα |
|---|---|---|
| A | Πρώτη μεταφορά 30 € offline, **app ανοιχτό**, μετά επιστροφή δικτύου | Μήνυμα «καταχωρήθηκε τοπικά» μετά ~3″· όταν επέστρεψε το δίκτυο: 70 € / 30 € — **συγχρονίστηκε** |
| B | Ίδιο, αλλά **force-stop** μετά το μήνυμα· μετά online + επανεκκίνηση | Υπόλοιπα **100 € / 0 €**, καμία μεταφορά — **απώλεια** |

Το μήνυμα `queued` είναι απλώς το timeout 3″ του `awaitWriteOutcome`, όχι
απόδειξη ότι το batch μπήκε στην ουρά. Στη δοκιμή B είχε ξεκινήσει μόνο η
εγγραφή της κατηγορίας «Μεταφορά»· το batch των δύο σκελών δεν είχε φτιαχτεί.

## Αιτία

Η `_getOrCreateTransferCategory` έκανε `query.get()` και `await set()` **πριν**
από το batch. Offline το `await` έμενε pending· το Dart continuation χανόταν
με το force-stop και το batch δεν έφτανε ποτέ σε `commit()`.

## Αλλαγές

| Αρχείο | Τι άλλαξε |
|---|---|
| `core/services/transactions_actions_service.dart` | Νέα `_readTransferCategoryFromCache` (`Source.cache`, χωρίς δίκτυο) + `_addTransferCategoryToBatch`· αφαίρεση `_getOrCreateTransferCategory`· η κατηγορία μπαίνει στο batch των άμεσων μεταφορών |
| `services/scheduled_transactions_service.dart` | Ίδιο μοτίβο για τις προγραμματισμένες μεταφορές (cache-only + κατηγορία στο batch) |
| `test/unit/core/services/transactions_actions_service_aud042_test.dart` *(νέο)* | 3 cases: νέος χρήστης, legacy κατηγορία, επαναχρησιμοποίηση |
| `integration_test/aud042_transfer_offline_emulator_test.dart` *(νέο)* | Offline πρώτη μεταφορά σε Firestore emulator: ολόκληρο το batch στην τοπική ουρά → sync με `enableNetwork` |
| `tools/emulator_test/run-aud042-transfer.ps1` *(νέο)* | Runner του integration test (demo project + open rules) |
| `DESIGN.md` | §5.11 και §8.1: cache-only κατηγορία + δημιουργία στο ίδιο batch |
| `error_list.md` | AUD-042 → FIXED, ενημέρωση μετρητών |

**Τι δεν άλλαξε:** `firestore.rules`, schema/indexes, onboarding, providers, UI
layout, μηνύματα, υπόλοιπα/ποσά, scheduled execution policy.

## Συμπεριφορά

- Πρώτη μεταφορά (νέος χρήστης ή cache miss): 5 writes σε **ένα batch** —
  κατηγορία `cat-transfer`, 2 σκέλη, 2 ενημερώσεις υπολοίπων.
- Offline το batch μπαίνει στην τοπική ουρά με το πρώτο `commit()`· ένα
  force-stop μετά δεν χάνει τη μεταφορά, γιατί δεν περιμένει continuation.
- Υπάρχουσα κατηγορία «Μεταφορά» (legacy) βρίσκεται από την cache και
  χρησιμοποιείται χωρίς νέα εγγραφή.
- Η προγραμματισμένη μεταφορά ακολουθεί τον ίδιο κανόνα (2 σκέλη + κατηγορία).

## Tests

- `flutter analyze` **0/0/0**.
- `flutter test` **704/704** (701 + 3 νέα AUD-042).
- Integration test (Firestore emulator, offline→online) ✅ — `tools/emulator_test/run-aud042-transfer.ps1`.
- Device test: Pixel 9 ✅ (build 2.3.31+38).

## Ρίσκα / σημειώσεις

- Αν υπάρχει legacy κατηγορία «Μεταφορά» μόνο στον server και όχι στην cache,
  το fallback δημιουργεί την `cat-transfer` (κρυφό διπλότυπο). Είναι σπάνιο·
  το σταθερό id dedupes τις συσκευές και η παλιά κατηγορία παραμένει ενεργή.
- Η cache-only ανάγνωση είναι τοπική· δεν περιμένει δίκτυο, αλλά δεν
  εγγυάται hit σε καθαρή cache — γι' αυτό υπάρχει το fallback.
- Το μήνυμα «καταχωρήθηκε τοπικά» εξακολουθεί να εμφανίζεται στο timeout 3″·
  πλέον όμως το batch είναι ήδη στην ουρά.
- Web: η ουρά χάνεται με reload (memory-only cache, AUD-047) — εκτός εύρους.

## Τεκμηρίωση

`DESIGN.md` §5.11, §8.1. `error_list.md` AUD-042 → FIXED.
`oldsessions.md` + κεφάλαιο 92.
