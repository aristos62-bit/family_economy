# Session 66 (2026-12-02) — AUD-011: επανέλεγχος — mitigated

> **Κεφάλαιο 77/77** · **Ημερομηνία:** 2026-12-02 · **Έκδοση:** `2.3.22+29` (χωρίς bump) · **Εύρημα:** AUD-011/SEC-011

## Αφορμή

Κατά την εξήγηση του Πακέτου Β, ο χρήστης δοκίμασε λάθος email στο login και πήρε «Λάθος email ή κωδικός» — όχι «Δεν βρέθηκε χρήστης». Ζητήθηκε επανέλεγχος του AUD-011.

## Ευρήματα

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `mapFirebaseError` | `invalid-credential` → «Λάθος email ή κωδικός» |
| REST login, τυχαίο ανύπαρκτο email | `INVALID_LOGIN_CREDENTIALS` (όχι `EMAIL_NOT_FOUND`) |
| REST password reset, ανύπαρκτο email | `200 OK` (όχι `EMAIL_NOT_FOUND`) |
| Firebase project config | `emailPrivacyConfig.enableImprovedEmailPrivacy: true` |

**Συμπέρασμα:** το login και η επαναφορά δεν διαρρέουν ύπαρξη email. Το AUD-011 όπως είναι γραμμένο (login/επαναφορά) **δεν αναπαράγεται**.

## Απόφαση

- `AUD-011` → ✅ **MITIGATED** (όχι FIXED — η προστασία είναι ρύθμιση Firebase, όχι αλλαγή κώδικα).
- **Προϋπόθεση:** το `enableImprovedEmailPrivacy` πρέπει να μείνει ενεργό.
- Τα branches `user-not-found`/`wrong-password` μένουν ως dead code· αν το setting απενεργοποιηθεί, θα ξαναδιαρρέουν (defense-in-depth, όχι ενεργό κενό).
- Το signup (`email-already-in-use`) είναι ξεχωριστό enumeration vector, εκτός scope του AUD-011.
- Καμία αλλαγή κώδικα· μόνο `error_list.md`/`oldsessions.md`.

## Backups

`backups/2026-12-02-aud011/`: `error_list.md`, `oldsessions.md` (`.bak`).

## Επόμενα

- **AUD-014** (SEC-014, Medium) — επόμενο στη σειρά audit.
- **AUD-006-R4** (Low) — onboarding race.
- **Πακέτο Β** — δεν έχει εγκριθεί.
