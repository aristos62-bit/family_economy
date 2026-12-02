# Session 60 (2026-12-01) — SEC-002: credentials εκτός repo

> **Κεφάλαιο 70/70** · **Ημερομηνία:** 2026-12-01 · **Σχετικά:** AUD-002 (SEC-002), AUD-004 (SEC-004), εξωτερικό audit V1

### Πλαίσιο

Εξωτερικό security audit (`family_economy_audits/SECURITY_AUDIT.md`, V1, 01/12/2026) με 33 ευρήματα.
Πρώτο στη σειρά κατά σοβαρότητα το **SEC-002** (High): ζωντανά demo credentials σε scripts δοκιμών.
Το audit έτρεξε χωρίς git και υπέθεσε ότι ήταν committed· η επαλήθευση έδειξε ότι το `device test/`
ήταν **untracked αλλά όχι ignored** (0 tracked files, 0 commits) — δηλαδή ένα `git add .` μακριά από το repo.

### Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `.gitignore` | `device test/` (ολόκληρος ο φάκελος, αντί μόνο `backup/`) + `.env`/`.env.*` (κλείνει και AUD-004) |
| `device test/tools/demo_auth.ps1` (νέο) | Loader χωρίς secrets: `FAMECO_DEMO_EMAIL`/`FAMECO_DEMO_PASSWORD` → `%USERPROFILE%\.family_economy\demo_credentials.ps1`· αλλιώς καθαρό σφάλμα |
| `e15_login.ps1`, `e15_ui.ps1`, `l18_ui.ps1` | dot-source του loader· `adb shell input text "$DemoEmail"`/`"$DemoPassword"` |
| `e101_rest.ps1`, `e106_setup.ps1` | dot-source του loader· `SignIn $DemoEmail $DemoPassword` |
| `e19_setup.ps1`, `e26_verify.ps1`, `e34_setup.ps1` | Usage comments με placeholders (`<demo-email>`/`<demo-password>`) — χωρίς dot-source, ώστε να φορτώνουν οι συναρτήσεις χωρίς credentials |
| `device test/E87_E88_device_tests.md` | Κωδικός → `********` |
| `oldsessions/62-device-tests-15-20.md` | Κωδικός `test@…` → `********` (εξαίρεση στον κανόνα «δεν ξαναγράφονται παλιά κεφάλαια»· λόγος ασφάλειας, tracked doc) |

**Δεν έγινε history rewrite:** `git log --all -- "device test"` = 0 commits· ο demo κωδικός δεν υπάρχει σε
tracked αρχείο. Το μόνο tracked credential ήταν ο κωδικός του `test@…` στο κεφ. 62 (λογαριασμός που
διαγράφηκε στο ίδιο κεφάλαιο) — μασκαρίστηκε στο working tree, μένει στο history.

### Quality gates

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `Select-String '123456'` σε `device test/**/*.ps1,*.md` | ✅ 0 |
| `demo@yahoo.com` σε scripts | ✅ 0 |
| `git grep '123456' -- '*.md'` | ✅ 0 |
| PowerShell parser σε 18 scripts | ✅ 0 errors |
| `git check-ignore` (`device test/…`, `.env`, `.env.local`) | ✅ ignored |
| Loader smoke test (env vars) | ✅ `$DemoEmail`/`$DemoPassword` γεμίζουν |
| `flutter analyze` / `flutter test` | — δεν άλλαξε Dart (`lib/` ανέπαφο) |

Χωρίς version bump (καμία αλλαγή σε `lib/`).

### Εκκρεμότητες

- **Χειροκίνητο:** rotation του demo κωδικού στο Firebase console σε ισχυρό **αλφαριθμητικό**
  (χωρίς κενά/specials, ώστε να δουλεύει το `adb shell input text`) και εγγραφή του στο
  `%USERPROFILE%\.family_economy\demo_credentials.ps1`.
- Επόμενο audit finding: **AUD-006 / SEC-006** (validation στους Firestore rules).
- `family_economy_security_report.md` παραμένει untracked στο root — να αποφασιστεί αν θα μπει
  στο `.gitignore` (AUD-003).

### Backups

- Εντός repo: `backups/2026-12-01-sec002/gitignore.bak`, `error_list.md.bak`
- Εκτός repo (περιέχουν κωδικό): `family_economy_audits/backups/2026-12-01-sec002/` — 8 scripts
  + `E87_E88_device_tests.md` + `62-device-tests-15-20.md`

### Αρχεία

- Νέα: `device test/tools/demo_auth.ps1`
- Επεξεργασία: `.gitignore`, 8 scripts, 2 docs, `error_list.md`
- Docs: `oldsessions.md`, το παρόν κεφάλαιο
- **Commit:** δεν έγινε σε αυτό το βήμα
