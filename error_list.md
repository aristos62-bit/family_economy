# error_list.md — Ευρήματα & εκκρεμότητες

> **Ρόλος:** η μοναδική λίστα με τα προβλήματα που βρίσκουμε, τη σειρά διόρθωσης και την κατάστασή τους.
> **Πότε διαβάζεται:** στην **αρχή κάθε session** (μαζί με `AGENTS.md` και `oldsessions.md`).
> **Κανόνας:** τίποτα δεν διαγράφεται — αλλάζει μόνο η **Κατάσταση** και συμπληρώνεται η ημερομηνία.
> **Τεχνικές λεπτομέρειες:** `DESIGN.md` · ιστορικό ενεργειών: `oldsessions.md`.
> **Device tests:** **1 γραμμή μόνο μετά από επιτυχή ολοκλήρωση** (`Device test: <device> ✅ (build X)`) — καμία ανάλυση σεναρίων/logs/ιστορικό.

## Σειρά εκκρεμοτήτων (τι κάνουμε μετά)

> **Ενεργή σειρά (19/12/2026):** τα ευρήματα του εξωτερικού security audit — βλ. **«Security Audit 01/12/2026»** παρακάτω. Τα **AUD-009**, **AUD-017**, **AUD-023**, **AUD-026**, **AUD-039**, **AUD-042**, **AUD-049**, **AUD-058**, **AUD-059**, **AUD-061**, το **E120** (με ενσωματωμένο το AUD-060), το **E127** (SPoT αθροισμάτων) και το **AUD-047** (16/12/2026, `2.4.14+54`) έκλεισαν· τα **E129–E134** ✅ FIXED (16/12/2026)· **AUD-046** ✅ FIXED (17/12/2026, `2.4.16+56` — `oldsessions/118-aud046-scheduled-resume-online.md`: έλεγχος προγραμματισμένων σε resume/online + ασφαλείς διάλογοι αποτυχημένων)· follow-up **AUD-046-R1–R4** ✅ FIXED (17/12/2026, `2.4.16+56` — `oldsessions/119-aud046-followup-dialog-safety.md`)· **AUD-045** ✅ FIXED (18/12/2026, `2.4.18+58` — `oldsessions/122-aud045-reschedule-online.md`: online-only `rescheduleFailedTransaction` σε `runTransaction` + typed outcome, offline guard πριν το date picker, rules hardening)· **AUD-048** ✅ FIXED (19/12/2026, `2.4.20+60` — `oldsessions/124-aud048-connectivity-confirm.md`: εκκρεμής επιβεβαίωση online/`isConfirmedOffline`, generation guard, `_isDisposed`, 8 tests)· το **AUD-006-R4** (Low) μένει εκτός σειράς audit· τα **E135–E143** ✅ FIXED (16/12/2026, `2.4.15+55`, ομάδα «Προϋπολογισμοί» — `oldsessions/113-budgets-total-preserved-totals.md`)· follow-up **E135/E139/E140** ✅ FIXED (17/12/2026, `2.4.16+56` — `oldsessions/114-budgets-followup-batch-calendar.md`)· **E144** ✅ FIXED (17/12/2026, `2.4.16+56` — `oldsessions/115-presentation-color-tokens.md`: hardcoded χρώματα `lib/presentation` → `ColorsUI` tokens/contrast)· **E145** ✅ FIXED (17/12/2026, `2.4.16+56` — `oldsessions/116-stats2-back-arrow-color.md`: back arrow «Μέσοι Όροι Κατανάλωσης» σε onPrimary αντί για textPrimary)· **E146** ✅ FIXED (17/12/2026, `2.4.16+56` — `oldsessions/117-stats-tag-offline-flash.md`: επαναχρήση global `ConnectivityService` αντί νέου instance) · **E147** ✅ FIXED (18/12/2026, `2.4.16+56`, χωρίς bump — `oldsessions/120-e147-contrast-spot-unification.md`: ενοποίηση contrast/χρωμάτων εκτός `presentation` με `ColorsUI` tokens/helpers)· τα υπόλοιπα ανοιχτά (**AUD-001**, **AUD-013**, **AUD-027**, **AUD-028**, **AUD-030–AUD-033** — Info/Low) μένουν εκτός ενεργής σειράς. Το **AUD-060** δεν είναι πλέον ξεχωριστό εύρημα· **E148** ✅ FIXED (18/12/2026, `2.4.17+57` — `oldsessions/121-e148-stats4-exclusions.md`: εξαιρέσεις λογαριασμών/κατηγοριών/υποκατηγοριών στον «Στόχο Εξοικονόμησης» + κοινό `ReportSelection`)· **E149** ✅ FIXED (19/12/2026, `2.4.19+59` — `oldsessions/123-e149-budget-scope.md`: scope επιλογών στα budgets stats4 + Spent + preservation/rules/tests). Απομένουν εκτός ενεργής σειράς: **E125/E126**, **E128** (P3), **E111** (χωρίς προτεραιότητα) και **AUD-006-R4** (Low) — δεν έχει οριστεί επόμενη προτεραιότητα.

> **Νέα ευρήματα 10/12/2026 (stats):** **E123/E124** ✅ FIXED (πύλη περιόδου, live επιλογές αναφοράς) · **E125/E126** ⏳ OPEN (P3) · **E127** ✅ FIXED (14/12/2026, `MovementSumPolicy` — ενιαίο SPoT αθροισμάτων) · **E128** ⏳ OPEN (P3, κινήσεις εκτός ορατού καταλόγου).

> **Νέα ευρήματα 16/12/2026:** **AUD-047** ✅ FIXED (`2.4.14+54`: καθυστερημένη απόρριψη queued εγγραφής + ειλικρινής Web προειδοποίηση) · **E129/E130/E131** ✅ FIXED (επεξεργασία προϋπολογισμού, χωρίς bump) · **E132/E133** ✅ FIXED (`2.4.14+54`: Web σύνδεση/AppStart) · **E134** ✅ FIXED (περιττό reload στο «Κατάλαβα», χωρίς bump) · **E135** ✅ FIXED (`2.4.15+55`: σταματά η δημιουργία `total`, απόκρυψη/φιλτράρισμα legacy `total`, ρητός καθαρισμός με επιβεβαίωση) · **E136** ✅ FIXED (`2.4.15+55`: τα preserved μέλη μεταφέρονται στη νέα ταυτότητα ομάδας) · **E137** ✅ FIXED (`2.4.15+55`: απενεργοποίηση αυτόματου cleanup ορφανών) · **E138** ✅ FIXED (`2.4.15+55`: ένας ορισμός «χρησιμοποιημένου» μόνο από ποσά κατηγοριών) · **E139** ✅ FIXED (`2.4.15+55`: ειλικρινές `WriteOutcomeResult` σε save/delete/update, Web queued warning) · **E140** ✅ FIXED (`2.4.15+55`: ημερολογιακή αριθμητική ημερομηνιών, DST) · **E141** ✅ FIXED (`2.4.15+55`: «Εβδομάδα» σε τοπική ημερομηνία) · **E142** ✅ FIXED (`2.4.15+55`: theme-aware χρώματα) · **E143** ✅ FIXED (`2.4.15+55`: αφαίρεση debug prints «ΑΦΑΙΡΕΣΕ ΜΕΤΑ»). **Follow-up 17/12/2026 (`2.4.16+56`):** E135 legacy `total` εκτός preserved/carry· E139 ενιαία σειρά saves→deletes σε chunks ≤499 (ένα atomic batch όταν σύνολο ≤499)· E140 `CalendarDatePolicy.addDays` στο `_getBudgetDateRange` του stats4.

> **Νέα ευρήματα 17/12/2026:** **AUD-046** ✅ FIXED (χωρίς bump, `2.4.16+56`: έλεγχος προγραμματισμένων σε resume/online + ασφαλείς διάλογοι αποτυχημένων, `ScheduledCheckPolicy`· analyze 0/0/0, **1053/1053**· `oldsessions/118-aud046-scheduled-resume-online.md`) · **E144** ✅ FIXED (χωρίς bump, `2.4.16+56`: 26 αρχεία `lib/presentation` + `ui_tokens.dart` — semantic tokens/contrast, νέες palettes `graf2/3/5`, εξαιρέσεις branding/PDF/neutral/shadows/disabled/Excel· analyze 0/0/0, **1030/1030**· `oldsessions/115-presentation-color-tokens.md`) · **E145** ✅ FIXED (χωρίς bump, `2.4.16+56`: back arrow στο `stats2_averages_page.dart` → `getOnPrimary`/`iconTheme`· analyze 0/0/0, **1030/1030**· `oldsessions/116-stats2-back-arrow-color.md`) · **E146** ✅ FIXED (χωρίς bump, `2.4.16+56`: επαναχρήση του global `ConnectivityService` στις διαδρομές Στατιστικών από Tags/Στόχος Εξοικονόμησης αντί νέου μη αρχικοποιημένου instance· analyze 0/0/0, **1030/1030**· `oldsessions/117-stats-tag-offline-flash.md`) · **Έλεγχος ευθυγράμμισης docs 17/12/2026** ✅ (χωρίς bump, `2.4.16+56` — stale line refs/φραστικές διορθώσεις, βλ. πίνακα «Νέο εύρημα επανελέγχου (17/12/2026)») · **AUD-046-R1–R4** ✅ FIXED (χωρίς bump, `2.4.16+56`: follow-up ελέγχου κώδικα — pending κατά τη ροή + re-entry, `routeIsCurrent` πριν το πρώτο `showDialog`, pending gate σε listeners, throttle 30″ στο resume check· analyze 0/0/0, **1057/1057**· `oldsessions/119-aud046-followup-dialog-safety.md`).

> **Νέα ευρήματα 18/12/2026:** **E147** ✅ FIXED (χωρίς bump, `2.4.16+56`: ενοποίηση contrast/χρωμάτων εκτός `presentation` — `offline_appbar_chip.dart`, `tag_selector_widget.dart`, `message_policy.dart`, `startup_error_view.dart`, `main.dart`· analyze 0/0/0, **1057/1057 → 1065/1065** (+8 tests)· `oldsessions/120-e147-contrast-spot-unification.md`) · **E148** ✅ FIXED (`2.4.17+57`: εξαιρέσεις λογαριασμών/κατηγοριών/υποκατηγοριών στον «Στόχο Εξοικονόμησης» + κοινό `ReportSelection`· analyze 0/0/0, **1065/1065 → 1091/1091** (+26 tests)· `oldsessions/121-e148-stats4-exclusions.md`).

> **Ομάδα «Προϋπολογισμοί» — E135–E143 (16/12/2026):** τα ευρήματα αφορούν την ίδια λειτουργία (stats4 → Προϋπολογισμοί → αποθήκευση/επεξεργασία/εμφάνιση) και αντιμετωπίστηκαν **μαζί σε ένα κεφάλαιο** `oldsessions/113-budgets-total-preserved-totals.md` (`2.4.15+55`)· προτεινόμενη σειρά: **E137** (ασφάλεια δεδομένων) → **E139** (ειλικρινής έκβαση εγγραφών) → **E135** → **E140** (DST, κοινός κώδικας) → **E136** → **E138** → **E141** → **E142** → **E143**, με κοινά tests ομαδοποίησης/αθροίσματος/εγγραφών. Το E140 δεν είναι αποκλειστικά budgets (κοινός κώδικας ημερομηνιών).

> **Αποσύρθηκε (01/12/2026):** **SEC-008** (allow-list εγγραφής) — η αναμονή του ως εκκρεμότητα δεν κρίθηκε αποδεκτή· βγήκε από τη σειρά ενεργειών. Το **SEC-007** (validation πεδίων) ολοκληρώθηκε 29/11/2026.

## Security Audit 01/12/2026 (εξωτερικό report)

> **Πηγή:** `family_economy_audits/SECURITY_AUDIT.md` (V1, 01/12/2026, read-only).
> **Σύνολο:** 33 ευρήματα — 0 Critical · 3 High · 8 Medium · 14 Low · 8 Info.
> **Κατάσταση (19/12/2026, μετά τα AUD-039/040/041/042/043/044/045/046/048, AUD-046-R1–R4, τα AUD-047/049/058/059/061, το AUD-026, τα E118/E119/E120 με ενσωματωμένο το AUD-060, τα E123/E124/E127, τα E129–E149 και τα follow-up E135/E139/E140 — `2.4.20+60`):** **13 ανοιχτά** (8 από τα 33 του audit + **AUD-006-R4** + **E111** + **E125/E126** + **E128**) · **1 future** (AUD-010/SEC-010) · **22 διορθωμένα + 1 mitigated + 2 info** από τα 33 (+AUD-006-R1/R2/R3 + AUD-049 + AUD-058 + AUD-059 + AUD-061) · **1 αποδεκτός** κίνδυνος. Από τα 24 ευρήματα της 05/12 (AUD-034…AUD-057): **23 διορθωμένα**, **1 WON'T FIX** (AUD-051).
> **IDs:** `AUD-###` = 1:1 με το `SEC-###` του audit· δεν συγκρούονται με τα υπάρχοντα `SEC-005…SEC-010`/`E###`.
> **Σειρά:** κατά σοβαρότητα (High → Medium → Low → Info), ένα βήμα τη φορά.

| ID | Audit | Εύρημα | Σοβαρότητα | Κατάσταση | Ημ/νία |
|---|---|---|---|---|---|
| AUD-001 | SEC-001 | Firebase client API keys χωρίς App Check | ⚪ Info | ⏳ OPEN | 2026-12-01 |
| AUD-002 | SEC-002 | Hardcoded credentials ζωντανού demo λογαριασμού σε scripts/docs | 🟠 High | ✅ FIXED | 2026-12-01 |
| AUD-003 | SEC-003 | Email και οικονομικά δεδομένα σε device-test logs/screenshots | 🔵 Low | ✅ FIXED | 2026-12-04 |
| AUD-004 | SEC-004 | `.gitignore` χωρίς `.env`/`.env.*` | ⚪ Info | ✅ FIXED | 2026-12-01 |
| AUD-005 | SEC-005 | Διαγραφή λογαριασμού αφήνει δεδομένα στο Firestore | 🟠 High | ✅ FIXED (E86) | 2026-11-27 |
| AUD-006 | SEC-006 | Firestore rules χωρίς validation πεδίων/ορίων (residual) | 🟡 Medium | ✅ FIXED (006a–006e) | 2026-12-02 |
| AUD-006-R1 | — | Πρώτη σύνδεση 2 συσκευών ταυτόχρονα: η 2η γράφει διαφορετικό `created_at` → `createDenied` + αποσύνδεση με λάθος μήνυμα | 🔵 Low | ✅ FIXED (006f) | 2026-12-02 |
| AUD-006-R2 | — | Test scripts γράφουν root marker χωρίς `updateMask` / κάνουν σκέτο root delete → `PERMISSION_DENIED` μετά το 006c | 🔵 Low | ✅ FIXED | 2026-12-01 |
| AUD-006-R3 | — | `Delete-DocumentTree` δεν σβήνει υποσυλλογές: `:listCollectionIds` = 403 με user token (IAM-gated) → ορφανά δεδομένα σε test users | 🔵 Low | ✅ FIXED | 2026-12-02 |
| AUD-006-R4 | — | Ταυτόχρονο onboarding 2 συσκευών: το 2ο `set()` σε ήδη δημιουργημένο deterministic category/subcategory γίνεται update με `created_at` → `PERMISSION_DENIED` (δεν μπλοκάρει την είσοδο) | 🔵 Low | ⏳ OPEN | 2026-12-02 |
| AUD-007 | SEC-007 | Ανοιχτή εγγραφή χρηστών χωρίς App Check/allow-list | 🟠 High | 🚫 ACCEPTED (29/11) | 2026-12-01 |
| AUD-008 | SEC-008 | Βιομετρικό μόνο στην εκκίνηση, όχι στην επιστροφή | 🟡 Medium | ✅ FIXED (E109) | 2026-11-30 |
| AUD-009 | SEC-009 | `on_demand` δεν κλειδώνει ποτέ (ούτε χειροκίνητα) | 🔵 Low | ✅ FIXED | 2026-12-05 |
| AUD-010 | SEC-010 | Καμία επαλήθευση email στην εγγραφή | 🔵 Low | 🔮 FUTURE (SEC-010) | 2026-12-01 |
| AUD-011 | SEC-011 | Διακριτά σφάλματα login/επαναφοράς → email enumeration | 🔵 Low | ✅ MITIGATED | 2026-12-02 |
| AUD-012 | SEC-012 | Ελάχιστο μήκος κωδικού 6 χωρίς έλεγχο ισχύος | 🔵 Low | ℹ️ INFO | 2026-12-02 |
| AUD-013 | SEC-013 | Καμία αντίδραση σε αλλαγή auth state μετά την εκκίνηση | ⚪ Info | ⏳ OPEN | 2026-12-01 |
| AUD-014 | SEC-014 | Firestore cache με όλα τα οικονομικά χωρίς κρυπτογράφηση | 🟡 Medium | ✅ FIXED | 2026-12-03 |
| AUD-015 | SEC-015 | Android backup ενεργό χωρίς εξαιρέσεις | 🟡 Medium | ✅ FIXED | 2026-12-02 |
| AUD-016 | SEC-016 | Καμία εκκαθάριση cache/prefs σε αποσύνδεση ή διαγραφή | 🟡 Medium | ✅ FIXED | 2026-12-03 |
| AUD-017 | SEC-017 | Καμία προστασία screenshot/task switcher | 🔵 Low | ✅ FIXED | 2026-12-05 |
| AUD-018 | SEC-018 | `debugPrint` εκτός `DebugConfig` με ποσά/IDs/userId | 🔵 Low | ✅ FIXED | 2026-12-02 |
| AUD-019 | SEC-019 | Ειδοποιήσεις με ποσά χωρίς πολιτική οθόνης κλειδώματος | 🔵 Low | ✅ FIXED | 2026-12-02 |
| AUD-020 | SEC-020 | Εξαγωγές PDF/Excel μη κρυπτογραφημένες χωρίς προειδοποίηση | ⚪ Info | ℹ️ INFO | 2026-12-02 |
| AUD-021 | SEC-021 | Ψευδής «Η κίνηση αποθηκεύτηκε» πριν την επιβεβαίωση | 🟡 Medium | ✅ FIXED | 2026-12-03 |
| AUD-022 | SEC-022 | Μη ατομική εκτέλεση προγραμματισμένων κινήσεων | 🟡 Medium | ✅ FIXED | 2026-12-04 |
| AUD-023 | SEC-023 | Έλεγχος υπολοίπου μόνο από τοπική cache | 🔵 Low | ✅ FIXED | 2026-12-05 |
| AUD-024 | SEC-024 | Διαγραφή λογαριασμού χωρίς re-auth | 🔵 Low | ✅ FIXED (E86) | 2026-11-27 |
| AUD-025 | SEC-025 | Release APK υπογράφεται με debug keystore | 🟡 Medium | ✅ FIXED | 2026-12-04 |
| AUD-026 | SEC-026 | Χωρίς minify/shrink/obfuscation στο release | 🔵 Low | ✅ FIXED (2.4.12+52) | 2026-12-10 |
| AUD-027 | SEC-027 | Placeholder `applicationId` `com.example.*` | ⚪ Info | ⏳ OPEN | 2026-12-01 |
| AUD-028 | SEC-028 | Ανυπόγραφος Windows installer/EXE | 🔵 Low | ⏳ OPEN | 2026-12-01 |
| AUD-029 | SEC-029 | Bundled VC_redist χωρίς έλεγχο ακεραιότητας, εκτός `.gitignore` | 🔵 Low | ✅ FIXED | 2026-12-02 |
| AUD-030 | SEC-030 | Καμία πολιτική απορρήτου/ενημέρωση συγκατάθεσης | ⚪ Info | ⏳ OPEN | 2026-12-01 |
| AUD-031 | SEC-031 | Αλλαγή νομίσματος χωρίς μετατροπή/προειδοποίηση | 🔵 Low | ⏳ OPEN | 2026-12-01 |
| AUD-032 | SEC-032 | Admin script με service account πλήρους πρόσβασης | ⚪ Info | ⏳ OPEN | 2026-12-01 |
| AUD-033 | SEC-033 | Soft-deleted δεδομένα χωρίς αυτόματη εκκαθάριση | ⚪ Info | ⏳ OPEN | 2026-12-01 |

> **AUD-026 ✅ FIXED (10/12/2026, 2.4.12+52):** R8 minify/shrink + `proguard-android-optimize.txt`/`proguard-rules.pro` στο release· Dart **obfuscation** + `--split-debug-info=symbols/<ver>+<build>`· `mapping.txt` στο ίδιο folder· `/symbols/` gitignored· `build_and_setup_final.bat` ενημερώθηκε. Το πρώτο release build (52) **έσπασε τις προγραμματισμένες ειδοποιήσεις**: `TypeToken must be created with a type argument` — ο R8 9.3.16, όταν μετονομάζει τη superclass `TypeToken`, γράφει το generic signature ως raw και χάνεται το `<NotificationDetails>`. Fix: `-keep class com.google.gson.reflect.TypeToken { *; }` — επιβεβαιώθηκε στο APK (`TypeToken<...NotificationDetails;>;` με `dexdump`) και σε device test (υπενθύμιση → alarm στο `dumpsys alarm`). Analyze 0/0/0, **882/882** tests. Device test POCO X3 ✅ (build 2.4.12+52). Λεπτομέρειες: `oldsessions/108-aud026-release-obfuscation.md`.
> **AUD-023 ✅ FIXED (05/12/2026, 2.3.27+34):** νέο `checkBalanceBeforeWrite` στο `TransactionsActionsService` — φρέσκια ανάγνωση `Source.serverAndCache` με όριο 5″ πριν το create/edit· income → `ok` χωρίς ανάγνωση· expense/transfer → έλεγχος source· edit → «νέο υπόλοιπο ≥ 0» σε κάθε λογαριασμό που χρεώνεται (ίδιος, νέος, παλιός για μετακίνηση εσόδου, peer μεταφοράς)· cache/timeout/σφάλμα/διαγραμμένος λογαριασμός → `unavailable` → επιτρέπεται (απόφαση 1Α). Νέοι καθαροί κανόνες `AccountBalanceRules.blocksNewDebit`/`blocksEdit` (cents). Αφαιρέθηκαν οι δύο έλεγχοι που διάβαζαν το cache του `AccountsProvider`. **Απόφαση 4Α:** κανένας κανόνας `current_balance >= 0` στη Firestore τώρα — residual ως **L41** (`DESIGN.md` §11). Λεπτομέρειες: `oldsessions/87-aud023-fresh-balance-check.md`.
> **AUD-017 ✅ FIXED (05/12/2026, 2.3.26+33):** πάντα ενεργό κάλυμμα ιδιωτικότητας, χωρίς ρύθμιση και σε debug/release. Android `FLAG_SECURE` στο `MainActivity.onCreate` → screenshots, screen recording και στιγμιότυπο «Πρόσφατων» χωρίς περιεχόμενο. Windows `SetWindowDisplayAffinity` μετά το `window.Create` (`WDA_EXCLUDEFROMCAPTURE`, fallback `WDA_MONITOR`, αλλιώς μόνο `OutputDebugStringW`) — καμία αλλαγή CMake. Dart: `SessionLockService.obscured` + `PrivacyShieldPolicy` (`hidden`/`paused` → κάλυμμα, `resumed` → αφαίρεση, `inactive`/`detached` αμετάβλητο) και `PrivacyShield` (`IgnorePointer`/`ExcludeSemantics`, κανένα κουμπί) ως εξωτερικό του `builder`. Δεν αποτρέπεται φωτογράφιση με 2η συσκευή ούτε OS screenshot στο Web. Λεπτομέρειες: `oldsessions/86-aud017-privacy-shield.md`.
> **AUD-009 ✅ FIXED (05/12/2026, 2.3.25+32):** η ρύθμιση `on_demand` αφαιρέθηκε εντελώς (κώδικας, tests, UI, docs) — με ενεργό βιομετρικό ο έλεγχος γίνεται πάντα. Νέα σημασιολογία `isAvailable()`: `canCheckBiometrics` **και** enrolled `getAvailableBiometrics()` (Windows: Windows Hello) ώστε συσκευή με hardware χωρίς enrollment να μη κολλάει στο prompt. Όπου δεν υπάρχει βιομετρικό, ο χρήστης δίνει τον κωδικό **μία φορά ανά συσκευή** (reauth μέσω γενικευμένου `AccountPasswordDialog`) και η συσκευή θυμάται με `trusted_device_{uid}` (prefs, χωρίς λήξη, καθαρίζεται σε αλλαγή κωδικού/διαγραφή). Χωρίς σημάδι ή offline → fail-closed με «Ξανά»/«Αποσύνδεση». Η απενεργοποίηση από τις Ρυθμίσεις ζητά κωδικό όπου δεν υπάρχει βιομετρικό (ίδιο reauth). Το legacy `biometric_mode` δεν γράφεται πλέον· καμία αλλαγή/deploy rules. Λεπτομέρειες: `oldsessions/85-aud009-biometric-device-memory.md`.
> **AUD-003 ✅ FIXED (04/12/2026):** διαγράφηκαν όλα τα device-test artifacts (logs/screenshots/backups/APK/docs) και άδειασε ο Κάδος Ανακύκλωσης (24→0)· ο φάκελος `device test/` έμεινε κενός (0 αρχεία)· νέα πολιτική: device tests μόνο 1 γραμμή `Device test: <device> ✅ (build X)` μετά από επιτυχή ολοκλήρωση, χωρίς logs/screenshots/ιστορικό· παλιές αναφορές μένουν ως έχουν. Λεπτομέρειες: `oldsessions/84-aud003-device-test-pii.md`.
> **AUD-025 ✅ FIXED (04/12/2026):** release APK με ιδιωτικό release key (PKCS12, RSA 4096, εκτός repo)· `android/key.properties` ignored· conditional `signingConfigs.release` + fail-fast σε release build χωρίς κλειδιά· STEP 0.5 pre-flight και `apksigner verify --print-certs` με pinned SHA-256 `e29943…d194` (απόρριψη `CN=Android Debug`/mismatch) στο `build_and_setup_final.bat`· version **2.3.24+31**· analyze 0/0/0, **575/575** tests· full build ✅ APK 85.3 MB + Windows EXE + installer 2.3.24.31· device test POCO X3 ✅. Λεπτομέρειες: `oldsessions/83-aud025-release-signing.md`.
> **AUD-022 ✅ FIXED (04/12/2026):** ατομική εκτέλεση ανά κίνηση/ζεύγος μεταφοράς με `runTransaction` (reads πριν τα writes, guard `is_executed`) και typed `ScheduledExecutionResult`· ακύρωση σε transaction με typed `ScheduledCancelOutcome` (cancel race)· νέο pure `scheduled_execution_policy.dart` (due/skip/cancel)· offline δεν εκτελείται/ακυρώνεται τίποτα (αναβολή, χωρίς ουρά)· `firestore.rules` με `request.time` guard και απαγόρευση οπισθοχώρησης/ανάποδων μεταβάσεων· deploy rules `family-economy-d1b4d` ✅· 36 νέα unit tests + 5 νέα rules checks → **575/575**, **119/119**, analyze 0/0/0· Λεπτομέρειες: `oldsessions/82-aud022-atomic-scheduled.md`.
> **AUD-021 ✅ FIXED (03/12/2026):** νέο pure `WriteOutcome`/`awaitWriteOutcome` (`lib/core/utils/write_outcome.dart`) με 4 καταστάσεις (confirmed/queued/denied/failed), 3s όριο και late-error callback. Οι 4 ροές (create, scheduled, edit, delete) περιμένουν την έκβαση πριν το μήνυμα/reset· νέο `MessagePolicy.writeQueued`· `_SaveButton` με spinner/guard. Services/schema/rules αμετάβλητα· 11 νέα tests → **539/539**, analyze 0/0/0. Λεπτομέρειες: `oldsessions/81-aud021-write-outcome.md`.
> **AUD-002 ✅ FIXED (01/12/2026):** demo credentials βγήκαν από 8 scripts + 2 docs· `device test/` και `.env*` στο `.gitignore`· rotation κωδικού (χειροκίνητο). Λεπτομέρειες: `oldsessions/70-sec002-credentials.md`.
> **AUD-004 ✅ FIXED (01/12/2026):** `.env`/`.env.*` στο `.gitignore` (ίδια αλλαγή με το AUD-002).
> **AUD-011 ✅ MITIGATED (02/12/2026):** το Firebase project έχει `emailPrivacyConfig.enableImprovedEmailPrivacy: true`. Επαλήθευση: login με τυχαίο ανύπαρκτο email → `INVALID_LOGIN_CREDENTIALS` (όχι `EMAIL_NOT_FOUND`)· password reset για ανύπαρκτο email → `200 OK`· η εφαρμογή εμφανίζει «Λάθος email ή κωδικός». Άρα δεν γίνεται enumeration από login/επαναφορά. **Προϋπόθεση:** το setting πρέπει να μείνει ενεργό· τα branches `user-not-found`/`wrong-password` μένουν ως dead code (defense-in-depth, όχι ενεργό κενό). Το signup (`email-already-in-use`) είναι ξεχωριστό vector εκτός scope του AUD-011.
> **AUD-012 / AUD-020 ℹ️ INFO (02/12/2026):** απόφαση χρήστη — δεν θα διορθωθούν· παραμένουν καταγεγραμμένα ως πληροφοριακά. Το AUD-012 **δεν** έχει δεύτερη εγγραφή στα «Μελλοντικά Features»· το E93 (trim κωδικού, FIXED) είναι διαφορετικό θέμα. Έλεγχος διπλών: καμία δεύτερη εγγραφή για AUD-012/AUD-020· οι συγκρούσεις ID P3/P4 αφορούν άλλα θέματα (βλ. `oldsessions/78-aud012-020-info.md`).
> **AUD-006-R1 ✅ FIXED (02/12/2026, 006f):** το `ensureUserDocument` σε `permission-denied` κατά τη δημιουργία ξαναδιαβάζει το doc από τον server (8s). Αν υπάρχει → `exists`/`deletionPending` με τα δεδομένα της επανάγνωσης· αν λείπει ή η επανάγνωση αποτύχει → `createDenied` (fail closed). Νέο pure `CreateDeniedKind`/`classifyCreateDenied` + 4 tests· καμία αλλαγή σε `firestore.rules`/UI. Λεπτομέρειες: `oldsessions/75-aud006f-race-reread.md`.
> **AUD-006-R2 ✅ FIXED (01/12/2026):** βρέθηκε στο device test μετά το deploy του 006c. Το `cleanup_firebase.ps1` έγραφε τον marker με `PATCH` **χωρίς `updateMask`** → πλήρης αντικατάσταση doc → `affectedKeys().hasOnly(15)` απορρίπτει → `PERMISSION_DENIED` και το root delete αποτύγχανε σιωπηλά. Το `sec005b_verify.ps1` (`Remove-Sec005bUser`) έκανε σκέτο root `DELETE` χωρίς marker. Διόρθωση: `updateMask.fieldPaths=deleted&deleted_at` και marker πριν το delete· επιβεβαιώθηκε σε production με 2 disposable χρήστες (marker OK → root 404 → auth deleted). **Η εφαρμογή δεν επηρεάστηκε** (`SetOptions(merge: true)` = updateMask).
> **AUD-006-R3 ✅ FIXED (02/12/2026):** το `:listCollectionIds` είναι IAM-gated (με user token `403`), άρα το `Delete-DocumentTree` άφηνε τις υποσυλλογές. Το `cleanup_firebase.ps1` χρησιμοποιεί πλέον `firebase firestore:delete --recursive --force` (admin credentials) για όλο το `users/{uid}` tree. Επαλήθευση σε disposable χρήστη: root 404, `categories`/`accounts`/`transactions`/`settings` με 0 docs, Auth account 0. Το script είναι gitignored· καμία αλλαγή στην εφαρμογή.
> **AUD-006-R4 ⏳ OPEN (02/12/2026):** βρέθηκε στο device test του 006f με δύο συσκευές. Και οι δύο τρέχουν onboarding ταυτόχρονα· η 2η διαβάζει κενό state, γράφει τα ίδια deterministic categories/subcategories με `set()` (χωρίς merge) και όταν το doc υπάρχει πλέον, το write γίνεται update με `created_at` → `PERMISSION_DENIED` (`categories/cat-expense-3`, `subcategories/sub-12`). Η είσοδος συνεχίζει και τα δεδομένα είναι πλήρη (14/95, χωρίς διπλά)· το σφάλμα μένει μόνο στο logcat. Πιθανή διόρθωση: `created_at` μόνο σε create ή merge/update χωρίς immutable πεδία. Δεν διορθώθηκε στο 006f (εκτός scope).
> **AUD-015 ✅ FIXED (02/12/2026):** `android:allowBackup="false"` + `android:dataExtractionRules="@xml/data_extraction_rules"`· νέο `android/app/src/main/res/xml/data_extraction_rules.xml` που εξαιρεί όλα τα domains από cloud backup και device-to-device transfer (API 31+). Επιβεβαιώθηκε στο παραγόμενο APK με `aapt2` (`allowBackup=false`, rules resource δεσμευμένο).
> **AUD-018 ✅ FIXED (02/12/2026):** 10 `debugPrint` → `DebugConfig.print` (`view_option_page.dart` 2, `budgets_provider.dart` 3, `budget_page.dart` 5)· μένουν μόνο τα 2 εσωτερικά του `DebugConfig`. Με `_debug = false` σταματούν τα logs με ποσά/IDs/userId.
> **AUD-019 ✅ FIXED (02/12/2026):** `visibility: NotificationVisibility.private` και στις 2 `AndroidNotificationDetails` (`notifications_service.dart`) → τα ποσά κρύβονται στην οθόνη κλειδώματος.
> **AUD-029 ✅ FIXED (02/12/2026):** νέο STEP 4.5 στο `build_and_setup_final.bat` ελέγχει SHA-256 του `Dependencies/VC_redist.x64.exe` πριν τον installer και σταματά το build σε mismatch. Το binary μένει tracked επειδή το απαιτεί ο installer· hash επιβεβαιωμένο τοπικά.
> **P3 ✅ FIXED (02/12/2026):** αφαιρέθηκε η γραμμή «Τελευταίος συγχρονισμός» από τις «Πληροφορίες Λογαριασμού» (`options_page.dart`) μαζί με τη μεταβλητή `lastSync`· το `last_sync_at` δεν ενημερωνόταν ποτέ. Επιβεβαιώθηκε σε device test POCO X3.
> **AUD-006d ✅ DEPLOYED + DEVICE TEST (01/12/2026):** Tier B validation/allow-list στις 6 live συλλογές (tags, notifications, settings/oil_tank, oil_purchases, categories, subcategories) + transfer exception στο `created_at` + `dimensions_by_type` + αφαίρεση wildcard `categories/{id}/{allSubcollections=**}`. Compatibility audit: όλες οι εκδόσεις app από το initial commit γράφουν ίδια payloads → deploy χωρίς migration. Emulator **114/114**· deployed στο `family-economy-d1b4d`· device test POCO X3 ✅ (create/update/delete σε tags, categories, subcategories, notifications, oil_tank persistence, oil_purchases, transfer) με **0 `PERMISSION_DENIED`**. Rollback: `backups/2026-12-01-aud006d/` + deploy. Λεπτομέρειες: `oldsessions/71-aud006d.md`.
> **AUD-006e ✅ FIXED (02/12/2026, χωρίς version bump):** τα audit timestamps γράφονται πλέον με `FieldValue.serverTimestamp()` σε root/onboarding/biometric/accounts/transactions/scheduled/tags/notifications/categories/subcategories· τα budgets στέλνουν `created_at` μόνο σε νέα docs (`toMap(forCreate:)` + `createUuids`) και το oil χρησιμοποιεί `Timestamp` για `created_at`/`updated_at` (το `TankSettings.toMap` απέκτησε `updated_at`). Οι domain ημερομηνίες (`date`, `purchase_date`, `scheduled_for_date`, `archived_at`, markers υπενθυμίσεων) μένουν client. **Καμία αλλαγή σε `firestore.rules`/`pubspec.yaml`.** `flutter analyze` 0/0/0, `flutter test` **464/464** (3 νέα assertions στο `budget_model_test.dart`). Λεπτομέρειες: `oldsessions/72-aud006e-server-timestamps.md`.

### Νέο εύρημα επανελέγχου (02/12/2026)

| Ημερομηνία | Περιοχή | Εύρημα | Επίπτωση | Πρόταση διόρθωσης | Προτεραιότητα | Κατάσταση |
|---|---|---|---|---|---|---|
| 2026-12-02 | Root user doc | Το «Τελευταίος συγχρονισμός» (`options_page.dart:1461`) δείχνει την ημερομηνία δημιουργίας· το `last_sync_at` γράφεται μόνο στο `auth_service.dart:229` και δεν ενημερώνεται ποτέ | Παραπλανητική πληροφορία στον χρήστη | Ενημέρωση `last_sync_at` σε κάθε επιτυχημένο sync ή αλλαγή ετικέτας | P3 | ✅ FIXED 2026-12-02 |
| 2026-12-02 | Oil — αγορά καυσίμου | Το `purchase_card.dart:127` ξαναχτίζει το `TankSettings` χωρίς `dimensionsByType` (default `{}`) και το `save()` με merge γράφει κενό `dimensions_by_type` | Κάθε αγορά καυσίμου σβήνει τις αποθηκευμένες διαστάσεις των άλλων τύπων δεξαμενής (σιωπηλή απώλεια δεδομένων· βρέθηκε στο device test του 006e) | `dimensionsByType: widget.settings.dimensionsByType` στον constructor του `updatedSettings` | P2 | ✅ FIXED 2026-12-02 |
| 2026-12-02 | Docs — rules mirror | Το `docs/rules/firestore.rules.md:42` ανέφερε ακόμη `categories/{categoryId}/{allSubcollections=**}` ενώ οι κανόνες έχουν explicit `subcategories/{subcategoryId}` (κεφ. 71) | Παλιά τεκμηρίωση κανόνων ασφαλείας | Αντικατάσταση με explicit διαδρομές | P4 | ✅ FIXED 2026-12-02 |

### Νέο εύρημα επανελέγχου (03/12/2026)

| Ημερομηνία | Περιοχή | Εύρημα | Επίπτωση | Πρόταση διόρθωσης | Προτεραιότητα | Κατάσταση |
|---|---|---|---|---|---|---|
| 2026-12-03 | Docs — `DESIGN.md` §2.2 (AndroidManifest) | Το `allowBackup` αναφερόταν ως «Δεν δηλώνεται → ισχύει το default (`true`)» και δεν μνημονευόταν το `dataExtractionRules`, ενώ από το **AUD-015** (02/12/2026) το manifest έχει `android:allowBackup="false"` + `android:dataExtractionRules="@xml/data_extraction_rules"` (`AndroidManifest.xml:12-13`) | Παραπλανητική τεκμηρίωση ασφάλειας — το DESIGN εμφάνιζε ενεργό το Android backup ενώ είναι κλειστό | Ενημέρωση §2.2 με την πραγματική τιμή + την εξαίρεση όλων των domains (`res/xml/data_extraction_rules.xml`, API 31+) | P4 | ✅ FIXED 2026-12-03 |
| 2026-12-03 | Docs — `DESIGN.md` §3.1/§3.2/§4.1/§5.1/§8.5/§11 | Σταθερά **124** Dart αρχεία στο `lib/` (πραγματικό **127**), **69** άμεσες κλήσεις Firestore σε **30** αρχεία (πραγματικό **71** σε **31**), έλειπε το `firestore_cache_policy.dart` από το δέντρο του §3.2 και αρκετά line refs του `main.dart` ήταν μετατοπισμένα μετά τα AUD-014/AUD-016 | Παραπλανητικές μετρήσεις και αναφορές γραμμών στην τεκμηρίωση | Ενημέρωση μετρήσεων και line refs (**124→127**, **69/30→71/31**, §4.1/`main.dart`) | P4 | ✅ FIXED 2026-12-03 |
| 2026-12-03 | Account deletion / scheduled execution | Το preflight της διαγραφής λογαριασμού (`accounts_page.dart:1473-1508`) και η εκτέλεση προγραμματισμένης μεταφοράς μπορούν να διασταυρωθούν μετά το preflight· αν η εκτέλεση commitάρει πρώτη, το πλάνο έχει υπολογιστεί ως pending (0 deltas) και το peer υπόλοιπο δεν αντιστρέφεται | Λανθασμένο υπόλοιπο peer λογαριασμού μετά τη διαγραφή | **Καμία ενέργεια (αποδεκτό residual).** Ο μηχανισμός «pending πλάνο → apply» δεν είναι εφικτός: το `decide` επιστρέφει `blockPending` (`account_delete_guard.dart:143-153`) και το `applyAccountDeletePlan` εκτελείται μόνο για καθαρό λογαριασμό (`accounts_page.dart:1481-1508`). Το πραγματικό κατάλοιπο είναι στενό TOCTOU μεταξύ fresh preflight και apply και πρακτικά μη αναπαραγώγιμο. | P4 | 🚫 WON'T FIX 2026-12-03 |

### Νέο εύρημα επανελέγχου (05/12/2026)

| ID | Περιοχή | Εύρημα | Επίπτωση | Πρόταση διόρθωσης | Προτεραιότητα | Κατάσταση |
|---|---|---|---|---|---|---|
| AUD-034 | Amount parsing | Ασυνεπής ανάγνωση αριθμών: άλλοτε το `.` είναι δεκαδικό και άλλοτε χιλιάδες (`1.500` → 1,5 ή 1500), το `,`/`.` ανακατεύονται, και μη αναγνώσιμη τιμή γίνεται σιωπηλά `0.0` | Λάθος ποσά σε αποθήκευση/επαναφορά/διπλότυπο· απώλεια δεδομένων | Νέος ενιαίος αυστηρός parser (`amount_parser.dart`): ελληνική γραμματική με κόμμα δεκαδικών, machine-first για αποθηκευμένα, `null` για μη αναγνώσιμα | P1 | ✅ FIXED 2026-12-05 |
| AUD-035 | Amount inputs | Τα πεδία ποσού δέχονται μη ελληνικές μορφές/υπερβολικά δεκαδικά και δεν εξηγούν το σφάλμα | Μπερδεμένος χρήστης, αποτυχημένη αποθήκευση χωρίς αιτία | Κεντρικό `CustomCurrencyField` με `AmountFieldPolicy`, hint «Χρησιμοποιήστε κόμμα» και ενιαία μηνύματα | P1 | ✅ FIXED 2026-12-05 |
| AUD-036 | Save gates | Ροές αποθήκευσης δεν ελέγχουν ενιαία μη έγκυρο/κενό ποσό· κρυφά πεδία προϋπολογισμού και `?? 0.0` σε restore/duplicate | Αποθήκευση λάθους ποσού ή σιωπηλή μηδένιση | Κεντρική πύλη ελέγχου πριν από κάθε αποθήκευση· expand/scroll στο πρώτο μη έγκυρο πεδίο· abort σε μη αναγνώσιμα αποθηκευμένα ποσά | P1 | ✅ FIXED 2026-12-05 |
| AUD-037 | Amount display | Εμφάνιση ποσών με `toStringAsFixed` (τελεία δεκαδικών, χωρίς ομαδοποίηση) και εκθετική μορφή στον μετατροπέα | Ασυνεπής ελληνική εμφάνιση | Ενιαίοι helpers `number_display.dart` και χρήση τους στις οθόνες ποσών/ποσοστών | P2 | ✅ FIXED 2026-12-05 |
| AUD-038 | Oil settings | Στη Δεξαμενή Πετρελαίου, μη έγκυρη διάσταση (`1.5`) δείχνει inline σφάλμα αλλά το «Αποθήκευση ρυθμίσεων» αποθηκεύει τις τελευταίες έγκυρες τιμές και εμφανίζει «Οι ρυθμίσεις της δεξαμενής αποθηκεύτηκαν» | Παραπλανητικό μήνυμα επιτυχίας· καμία απώλεια/αλλοίωση δεδομένων | Έλεγχος εγκυρότητας πριν την αποθήκευση (όπως στις υπόλοιπες ροές) ή αποτροπή του success message | P3 | ✅ FIXED 2026-12-05 |
| AUD-039 | Κινήσεις — διαγραφή/επεξεργασία | Η λίστα κινήσεων φορτώνεται μία φορά με `get()`· delete/edit χρησιμοποιούν το stale `amount`/`account_id`/`is_executed` από αυτό το αντίγραφο. Δύο συσκευές (ή stale λίστα) μπορούν να διαγράψουν την ίδια κίνηση → διπλή αντιστροφή υπολοίπου· αν άλλαξε/εκτελέστηκε στο μεταξύ → λάθος ή καμία αντιστροφή. Το κουμπί επεξεργασίας μένει ενεργό όσο τρέχει ο έλεγχος υπολοίπου (έως 5″). | Λανθασμένο υπόλοιπο λογαριασμού (ακεραιότητα δεδομένων)· μη ατομικές/μη idempotent εγγραφές | Ατομικό `runTransaction` με φρέσκια ανάγνωση κίνησης + λογαριασμών, guard σε `deleted`/`is_executed`/ποσό/λογαριασμό, idempotent marker και UI busy guard (disable edit/delete όσο τρέχει έλεγχος/write) | P1 | ✅ FIXED 2026-12-06 (2.3.30+37) |
| AUD-040 | Κινήσεις — διαγραφή εκκρεμούς scheduled | Με ενεργή την εμφάνιση προγραμματισμένων, ο κάδος στη λίστα κινήσεων (και στη λίστα λογαριασμού, `accounts_page.dart:1098`) καλεί την απλή `delete`, όχι την `cancelScheduledTransaction` (online-only `runTransaction` με guards). Αν στο μεταξύ εκτελέστηκε από άλλη συσκευή, η stale λίστα δίνει `skipBalanceUpdate=true` → soft delete χωρίς αντιστροφή υπολοίπου· offline η διαγραφή μπαίνει σε ουρά, παρακάμπτοντας το L40. | Λανθασμένο υπόλοιπο· ακύρωση offline εκτός κανόνα | Η λίστα να καλεί `cancelScheduledTransaction` για pending scheduled (typed outcomes) και να μπλοκάρει offline· ενιαίος guard με AUD-022 | P2 | ✅ FIXED 2026-12-06 |
| AUD-041 | Επεξεργασία μεταφοράς offline | Η `saveTransactionEdit` διαβάζει πρώτα το peer leg (`transactions_actions_service.dart:656`). Offline χωρίς cache → `unavailable` → `awaitWriteOutcome` το ταξινομεί `queued` και εμφανίζει «καταχωρήθηκε τοπικά», ενώ δεν έχει γραφτεί τίποτα. | Ψευδής επιβεβαίωση· χαμένη επεξεργασία | Ο έλεγχος/peer read να μη μεταφράζεται σε queued· μήνυμα «απαιτείται σύνδεση» ή πραγματική τοπική ουρά | P2 | ✅ FIXED 2026-12-06 |
| AUD-042 | Πρώτη μεταφορά offline | Το onboarding δεν δημιουργεί την κατηγορία «Μεταφορά»· δημιουργείται στην πρώτη μεταφορά με `await set()` (`transactions_actions_service.dart:1176-1218`). Offline η `query.get()` πετά `unavailable` ή το `await set()` δεν ολοκληρώνεται → το batch της μεταφοράς δεν μπαίνει στην ουρά· αν κλείσει η εφαρμογή, η μεταφορά χάνεται ενώ ο χρήστης είδε «καταχωρήθηκε». Ισχύει και για προγραμματισμένη (`scheduled_transactions_service.dart:165`). | Απώλεια κίνησης· ψευδής επιβεβαίωση | Cache-only εύρεση κατηγορίας (`Source.cache`)· αν λείπει, δημιουργία στο ίδιο batch με τα 2 σκέλη και τις 2 ενημερώσεις υπολοίπων (άμεσες + scheduled) | P2 | ✅ FIXED 2026-12-06 |
| AUD-043 | Προγραμματισμένες — tags | Τα tags δεν περνούν στην `_saveScheduledTransaction` (`transaction_entry_details_step.dart:739`) και το service γράφει πάντα `tags: []` (`scheduled_transactions_service.dart:123,189,222`). | Απώλεια tags στις scheduled | Πέρασμα `tagIds` και εγγραφή τους | P3 | ✅ FIXED 2026-12-06 |
| AUD-044 | Επεξεργασία — σημειώσεις | Κενό πεδίο σημειώσεων → `result.notes = null` (`transaction_edit_sheet.dart:397-399`)· το service γράφει notes μόνο αν `newNotes != null` (`transactions_actions_service.dart:858-860`), άρα η παλιά σημείωση μένει. Η λίστα δείχνει κενό μέχρι το reload. | Αδυναμία διαγραφής σημείωσης· παραπλανητική προσωρινή εμφάνιση | Κενό → `FieldValue.delete()` ή `''` με ρητή σημασιολογία | P3 | ✅ FIXED 2026-12-06 |
| AUD-045 | Επαναπρογραμματισμός offline | Η `rescheduleFailedTransaction` κάνει `await batch.commit()` χωρίς timeout/μήνυμα (`scheduled_transactions_service.dart:1043`)· offline το Future περιμένει τον server και ο διάλογος μένει ανοιχτός χωρίς επόμενο βήμα. Το μήνυμα offline προτείνει αυτή την ενέργεια (`home_page.dart:291`). | Κολλημένη ροή χωρίς ενημέρωση | Online-only `runTransaction` + typed outcome, offline guard πριν το date picker, `awaitOnlineOutcome` timeout, μηνύματα `MessagePolicy`, rules hardening | P3 | ✅ FIXED 2026-12-18 (2.4.18+58) |
| AUD-046 | Έλεγχος προγραμματισμένων | Ο έλεγχος γίνεται μόνο στην εκκίνηση (`app_start.dart:380`, `home_page.dart:141`) και ανά ώρα (`home_page.dart:78-81`)· δεν τρέχει σε επιστροφή από background ή επανασύνδεση. Ο διάλογος αποτυχημένων εμφανίζεται μόνο στην εκκίνηση (`home_page.dart:114`). | Καθυστερημένη εκτέλεση/ειδοποίηση έως 1 ώρα | `WidgetsBindingObserver` + connectivity listener → έλεγχος σε resume/online· ασφαλής ροή διαλόγων αποτυχημένων (`ScheduledCheckPolicy`, εκκρεμότητα/re-entry, «Κλείσιμο» reference μία φορά/session) | P3 | ✅ FIXED 2026-12-17 |
| AUD-047 | Καθυστερημένη απόρριψη | Αν ο server απορρίψει αργότερα μια queued εγγραφή, το `awaitWriteOutcome` γράφει μόνο log (`write_outcome.dart:56-64`). Στο Web η ουρά χάνεται με reload (memory-only cache, DESIGN §2) ενώ το μήνυμα υπόσχεται συγχρονισμό. | Σιωπηλή απώλεια εγγραφής | Χειρισμός late error (μήνυμα/κατάσταση) + σαφής προειδοποίηση Web | P3 | ✅ FIXED 2026-12-16 (2.4.14+54) |
| AUD-048 | ConnectivityService | Το `isConfirmedOffline` είναι true για ~2″ μετά την εκκίνηση ακόμη και με δίκτυο (`connectivity_service.dart:33,70-78`)· αν ο startup έλεγχος προγραμματισμένων πέσει σε αυτό το παράθυρο, παραλείπεται. | Πιθανή παράλειψη startup ελέγχου | Device debug· αρχική κατάσταση «unknown» αντί «offline» ή αναμονή του πρώτου check | P4 | ✅ FIXED 2026-12-19 (2.4.20+60) |
| AUD-049 | Επεξεργασία — διαγραμμένη κατηγορία | Αν η κατηγορία έχει διαγραφεί, το edit sheet τη μηδενίζει (`transaction_edit_sheet.dart:135-140`) και η αποθήκευση γράφει `category_id: null` (`transactions_actions_service.dart:851`) ακόμη και αν άλλαξε μόνο η ημερομηνία. | Απώλεια κατηγορίας | Διατήρηση του raw id με synthetic dropdown item «(Διαγραμμένη κατηγορία)» — καμία σιωπηλή απώλεια | P3 | ✅ FIXED 2026-12-07 (2.4.1+41) |
| AUD-050 | Amount parsing — αρχικά μηδενικά | Το `_greekPattern` (`amount_parser.dart`) δέχεται αρχικά μηδενικά: `0.500` → 500, `0.001` → 1, `01.500` → 1500, `007` → 7 | Σιωπηλά λάθος ποσό (έως ×1000) | Ακέραιο μέρος: `0` ή αριθμός/ομάδα χιλιάδων που αρχίζει από 1–9· νέα tests | P1 | ✅ FIXED 2026-12-05 |
| AUD-051 | Αρχικό υπόλοιπο — αρνητικό | Η πολιτική `initialBalance` (`amount_parser.dart`) έχει `minValue: 0` χωρίς `allowNegative`· το `-` δεν γράφεται και σε επικόλληση το `-250` γίνεται `250` | Δεν δημιουργείται λογαριασμός με αρνητικό υπόλοιπο· κίνδυνος λάθος πρόσημου | `allowNegative: true`, `minValue: -maxStoredAmount` (όριο rules)· νέο test | P1 | 🚫 WON'T FIX 2026-12-05 — ο χρήστης δεν εισάγει αρνητικά ποσά· αναιρέθηκε |
| AUD-052 | Πεδίο ποσού — σιωπηλή αφαίρεση χαρακτήρων | Το `FilteringTextInputFormatter` του `CustomCurrencyField` αφαιρεί χαρακτήρες σε επικόλληση: `-250` → `250`, `1 500` → `1500`, `1e3` → `13` | Αποθηκεύεται άλλο ποσό από αυτό που δόθηκε | Αφαίρεση του φίλτρου· το κείμενο μένει ως έχει και το απορρίπτει ο parser με μήνυμα· νέα widget tests | P1 | ✅ FIXED 2026-12-05 |
| AUD-053 | Πεδίο ποσού — εμφάνιση σφάλματος | Το μήνυμα μπαίνει στο `helperText` χωρίς `helperMaxLines` (κόβεται σε μία γραμμή) και το `enabledBorder` δεν γίνεται κόκκινο | Ο χρήστης δεν καταλαβαίνει τι φταίει, ειδικά στα στενά πεδία προϋπολογισμού | `helperMaxLines` και κόκκινο `enabledBorder` σε σφάλμα· νέα widget tests light/dark | P3 | ✅ FIXED 2026-12-05 |
| AUD-054 | Εμφάνιση ποσών — υπόλοιπα του AUD-037 | `toStringAsFixed` σε προγραμματισμένες (σελίδα και ειδοποιήσεις) και στην πίτα προϋπολογισμού· διπλό `€` στο `budget_page.dart` | `€1500.50` αντί `1.500,50 €`· `… € €` | Χρήση `CurrencyFormatter.format` | P3 | ✅ FIXED 2026-12-05 |
| AUD-055 | Εμφάνιση ποσοστών — υπόλοιπα του AUD-037 | `toStringAsFixed` σε ποσοστά (`graf_2/3/5/7`) και σταθμισμένους μήνες (`stats2_averages_page.dart`) | `45.3%` αντί `45,3%` | Χρήση `NumberDisplay` | P3 | ✅ FIXED 2026-12-05 |
| AUD-056 | Πετρέλαιο — δεκαδικά τιμής/λίτρο | Η πολιτική `pricePerLiter` δέχεται 3 δεκαδικά και τα prefill στρογγυλεύουν στα 3 | Παλιά τιμή με 4 δεκαδικά αλλοιώνεται σε νέα αποθήκευση | 4 δεκαδικά σε πολιτική και prefill· νέο test | P3 | ✅ FIXED 2026-12-05 |
| AUD-057 | Μετατροπέας — σιωπηλό φίλτρο και κανένα μήνυμα | Τα 3 πεδία εισαγωγής (`_UnitField`, ποσό νομίσματος, ποσό crypto) έχουν `FilteringTextInputFormatter` που σβήνει χαρακτήρες (`1e3` → `13`) και σε άκυρη τιμή δείχνουν μόνο «—» | Αλλοιώνεται η είσοδος και ο χρήστης δεν μαθαίνει τι φταίει | Αφαίρεση φίλτρου· `_BlurErrorField` με μήνυμα και κόκκινο πλαίσιο στο blur | P3 | ✅ FIXED 2026-12-06 |
| AUD-058 | Διαγραφή λογαριασμού — μερική αποτυχία | Σε δύο διαδοχικές διαγραφές disposable χρηστών (Pixel 9 emulator, `2.3.31+38`) η πρώτη προσπάθεια ολοκλήρωσε τα Firestore δεδομένα αλλά όχι το Auth user· εμφανίστηκε «Η διαγραφή δεν ολοκληρώθηκε» και χρειάστηκε «Συνέχισε τη διαγραφή» για να κλείσει. | Επιπλέον βήμα για τον χρήστη· ο λογαριασμός σύνδεσης μένει ενεργός αν δεν συνεχίσει | Να διαγράφεται το root doc μόνο αν υπάρχει (server read) πριν το Auth delete· το root έχει ήδη διαγραφεί από το cascade | P3 | ✅ FIXED 2026-12-07 |
| AUD-059 | Αναφορές/γράφημα — κινήσεις χωρίς υποκατηγορία | Οι κινήσεις με «Παράλειψη» (`subcategory_id == null` ή κενό) έλειπαν σιωπηλά από την αναφορά/Excel/PDF του `stats_page`, από την πίτα του `graf_5` και έμεναν με κενή υποκατηγορία στο `tag_stats`. | Σιωπηλή παράλειψη ποσών από αναφορές/exports/γράφημα· λάθος σύνολα | Χειροκίνητο «Χωρίς υποκατηγορία» ανά κατηγορία + κοινό `SubcategoryPolicy` + label σε όλες τις εξόδους + bucket `__none__` | P2 | ✅ FIXED 2026-12-07 (2.4.0+40) |
| AUD-060 | Αναφορές/γράφημα — διαγραμμένη/κρυφή υποκατηγορία | Κινήσεις με διαγραμμένη/κρυφή υποκατηγορία χάνονται από το `graf_5` (δέχεται μόνο null/κενό ή ενεργό id) και από τις αναφορές `stats_page` (η λίστα υποκατηγοριών είναι active-only). Το `tag_stats` δείχνει το όνομα επειδή διαβάζει την πλήρη λίστα. | Σιωπηλή απώλεια από γράφημα/exports· ασυνεπής εικόνα μεταξύ οθονών | **Ενσωμάτωση στο E120:** καμία εμφάνιση διαγραμμένης/κρυφής αναφοράς· αν βρεθεί ενεργή κίνηση, διορθώνεται χωρίς απώλεια ποσού από τα σύνολα | P2 | ✅ FIXED 2026-12-09 (E120) |
| AUD-061 | Υποκατηγορίες κίνησης — «Παράλειψη» | Το βήμα 4 της εισαγωγής επιτρέπει «Παράλειψη» → `subcategory_id = null`· το ίδιο κενό περνά και από την επεξεργασία. Η «Χωρίς Κατηγορία» υπάρχει ως πραγματική default μόνο στις 8 κατηγορίες εξόδων· τα έσοδα και custom κατηγορίες χωρίς υποκατηγορίες δεν έχουν πραγματικό fallback. | Κινήσεις χωρίς πραγματικό `subcategory_id` δεν μετράνε σε budgets υποκατηγορίας και χρειάζονται ειδικό sentinel σε αναφορές/γραφήματα (AUD-059)· σύγχυση «Παράλειψη» vs «Χωρίς Κατηγορία». | Κατάργηση «Παράλειψης» σε εισαγωγή/επεξεργασία· υποχρεωτική πραγματική υποκατηγορία· δυναμική default «Χωρίς Υποκατηγορία»/«Χωρίς Κατηγορία» με per-category loaded gate· legacy null μένει μέσω AUD-059· synthetic items για διαγραμμένα | P2 | ✅ FIXED 2026-12-07 (2.4.1+41) |

> **AUD-034 ✅ FIXED (05/12/2026, 2.3.28+35):** νέο `core/utils/amount_parser.dart` — sealed `AmountParseResult` (`AmountValid`/`AmountEmpty`/`AmountInvalid`), `AmountFieldPolicy` για κίνηση, budget, αρχικό υπόλοιπο, πετρέλαιο, ποσοστό και μετατροπέα· αυστηρή ελληνική γραμματική εισόδου (κόμμα δεκαδικών, τελεία χιλιάδων· `1.5` μη έγκυρο, `1.500` = 1500) και machine-first ανάγνωση αποθηκευμένων (`1.500` = 1,5)· όριο Firestore 1 δισ.· μη αναγνώσιμη τιμή → `null`, ποτέ `0.0`. Λεπτομέρειες: `oldsessions/88-amount-policy.md`.
> **AUD-035 ✅ FIXED (05/12/2026, 2.3.28+35):** `CustomCurrencyField` policy-driven με tri-state `onResult`/`externalErrorText`, blur formatting μόνο σε έγκυρη τιμή και ενιαία μηνύματα `MessagePolicy` («Μη έγκυρη μορφή αριθμού. Χρησιμοποιήστε κόμμα για δεκαδικά (π.χ. 12,50).»). Λεπτομέρειες: `oldsessions/88-amount-policy.md`.
> **AUD-036 ✅ FIXED (05/12/2026, 2.3.28+35):** save gates σε κίνηση, προϋπολογισμό (σάρωση όλων των controllers, expand/scroll στην πρώτη κατηγορία) και αρχικό υπόλοιπο λογαριασμού· restore/duplicate abort με `AccountRestoreFailure.unreadableAmount` πριν από κάθε γραφή· κενό budget = σκόπιμη αφαίρεση με επιβεβαίωση. Λεπτομέρειες: `oldsessions/88-amount-policy.md`.
> **AUD-037 ✅ FIXED (05/12/2026, 2.3.28+35):** νέο `core/utils/number_display.dart` (`decimal`/`percent`/`quantity`/`rate`/`compact`, el_GR, χωρίς εκθετική μορφή) + `CurrencyFormatter.formatForInput`· αντικατάσταση `toStringAsFixed` σε home/stats3/stats4/oil/converter/κινήσεις. Λεπτομέρειες: `oldsessions/88-amount-policy.md`.
> **AUD-038 ✅ FIXED (05/12/2026, 2.3.29+36):** `DimensionsCardState.commitPendingValues()` δεσμεύει όλες τις ορατές διαστάσεις πριν τη γραφή (κενό = 0)· μη έγκυρη τιμή → inline σφάλμα σε κάθε μη έγκυρο πεδίο, `AppMessenger.error` με το μήνυμα του πρώτου και scroll στη κάρτα, **καμία εγγραφή και κανένα success**. Νέο tri-state `validateOilDimension`/`oilDimensionError` στο `oil/utils.dart`· ο `_syncControllers` δεν αντικαθιστά έγκυρο μη δεσμευμένο κείμενο σε άσχετο rebuild. Λεπτομέρειες: `oldsessions/89-aud038-oil-save-gate.md`.
> **AUD-039 ✅ FIXED (06/12/2026, 2.3.30+37):** νέο `core/utils/transaction_write_policy.dart` — καθαρές αποφάσεις delete/edit (`TransactionPeerState`/`TransactionDeleteDecision`/`TransactionEditDecision`) και `onlineTimeout` 12″. Η online διαγραφή/επεξεργασία γίνεται σε `runTransaction` με φρέσκια ανάγνωση self + peer και typed outcomes (`deleted`/`saved`, `alreadyDeleted`, `notFound`, `scheduledPending`, `inconsistentPair`)· η offline διαδρομή (`deleteTransactionOffline`/`saveTransactionEditOffline`) επιλέγεται **πριν** την κλήση· αμφίσημη online αποτυχία → «δεν επιβεβαιώθηκε» + reload, χωρίς offline batch. `awaitOnlineOutcome` + `_isBusy` φραγή στη λίστα. `deletedUpdateOk()` στα rules (un-delete ή marker cleanup μόνο)· `buildPlan`/`previewAccountDelete` διαβάζουν φρέσκα κάθε `transfer_peer_uuid`. 11 νέα emulator cases (130 checks). `flutter test` 701/701 (+17 service tests με `FakeFirebaseFirestore`)· end-to-end stale-delete στον Firestore emulator ✅ (`tools/emulator_test/`). Device test POCO X3 ✅ (2.3.30+37)· two-device test (Pixel 9 + Pixel 10 Pro): expense & transfer stale-delete ✅ χωρίς διπλή αντιστροφή· rules deployed ✅ (06/12/2026). Λεπτομέρειες: `oldsessions/91-aud039-transaction-writes.md`.
> **AUD-040 ✅ FIXED (06/12/2026):** επιβεβαιώθηκε 05/12/2026. Το `transactions_show_page.dart:362-370` υπολογίζει `isPendingScheduled` από το stale `tx` και καλεί `TransactionsActionsService().delete(... skipBalanceUpdate: isPendingScheduled)` (`:366-372`)· η `delete` είναι απλή (`transactions_actions_service.dart:192-202`) και δεν περνά από την `cancelScheduledTransaction` (`scheduled_transactions_service.dart:919-1008`). Η λίστα ανοίγει και από τη λίστα λογαριασμού (`accounts_page.dart:1098`). Αν η κίνηση εκτελέστηκε στο μεταξύ, το stale `is_executed=false` κρατά `skipBalanceUpdate=true` → καμία αντιστροφή. Offline το batch μπαίνει στην ουρά (αντίθετο με L40/AUD-022). **Διόρθωση (06/12/2026):** η λίστα ελέγχει `is_scheduled && !is_executed` και καλεί `cancelScheduledTransaction` με typed `ScheduledCancelOutcome`· offline εμφανίζει «Η ακύρωση απαιτεί σύνδεση» χωρίς εγγραφή· reload μετά την ακύρωση· μηνύματα στο `MessagePolicy`· το κουμπί επεξεργασίας είναι disabled με tooltip/μήνυμα για pending scheduled. Commits `0d4da65`, `e44001d`, `0280cef`.
> **AUD-041 ✅ FIXED (06/12/2026):** επιβεβαιώθηκε 05/12/2026. `transactions_actions_service.dart:656` `_getDocWithCacheFallback(peerRef)` = σκέτο `ref.get()` (`:1442-1445`)· offline χωρίς cache → `unavailable` (Firestore docs: «When fetching a specific document, an error is returned instead») → `awaitWriteOutcome` (`write_outcome.dart:84-92`) → `queued` → `MessagePolicy.writeQueued` (`transactions_show_page.dart:1049-1052`). Δεν έχει ξεκινήσει κανένα batch. **Διόρθωση (06/12/2026):** όταν το tx έχει `transfer_peer_account_id` (σύγχρονες μεταφορές), η επεξεργασία δεν διαβάζει πλέον το peer leg — τα legs είναι αντίθετα με ίδιο abs· legacy μεταφορές χωρίς peer account συνεχίζουν με ανάγνωση. Commit `9269ece`.
> **AUD-042 ✅ FIXED (06/12/2026):** το device debug σε Pixel 9 (release 2.3.30+37) επιβεβαίωσε την απώλεια: με ανοιχτή εφαρμογή η μεταφορά συγχρονιζόταν, αλλά με force-stop μετά το «καταχωρήθηκε τοπικά» χανόταν (υπόλοιπα 100/0). Αιτία: η `_getOrCreateTransferCategory` έκανε `query.get()` + `await set()` πριν χτιστεί το batch· offline το continuation χανόταν και το batch δεν έφτανε ποτέ σε `commit()`. **Διόρθωση:** νέα `_readTransferCategoryFromCache` (`Source.cache`, χωρίς δίκτυο) και `_addTransferCategoryToBatch`· η κατηγορία `cat-transfer` μπαίνει στο ίδιο batch (5 writes) με τα 2 σκέλη και τα 2 balances, τόσο στις άμεσες (`transactions_actions_service.dart`) όσο και στις προγραμματισμένες μεταφορές (`scheduled_transactions_service.dart`). Νέο unit test (3 cases) + integration test σε Firestore emulator (`disableNetwork` → ολόκληρο το batch στην τοπική ουρά → `enableNetwork` → sync). Λεπτομέρειες: `oldsessions/92-aud042-offline-transfer.md`.
> **AUD-043 ✅ FIXED (06/12/2026):** επιβεβαιώθηκε 05/12/2026. `transaction_entry_details_step.dart:738-753` καλεί `_saveScheduledTransaction` χωρίς `tagIds`· η συνάρτηση (`:1238-1251`) δεν έχει παράμετρο tags· `scheduled_transactions_service.dart:123,189,222` γράφει πάντα `tags: <String>[]`. Το immediate `service.create` περνά `tagIds` (`:801-814`). **Διόρθωση (06/12/2026):** `tagIds` περνούν από τη φόρμα στην `_saveScheduledTransaction` και στο `ScheduledTransactionsService` (δημιουργία/επεξεργασία/μεταφορά)· το `tags` γράφεται πλέον από την κίνηση. Commits `9dfbd60`, `eccdb40`.
> **AUD-044 ✅ FIXED (06/12/2026):** επιβεβαιώθηκε 05/12/2026. `transaction_edit_sheet.dart:397-399` επιστρέφει `notes: null` για κενό· `transactions_actions_service.dart:858-860` (non-transfer) και `:690-695` (transfer) γράφουν notes μόνο αν `newNotes != null`. Η λίστα κάνει optimistic `notes: ''` (`transactions_show_page.dart:1014-1020`) αλλά μετά το reload επανέρχονται. **Διόρθωση (06/12/2026):** η λίστα περνά `newNotes: result.notes ?? ''` στην `saveTransactionEdit`· το κενό σβήνει πλέον την παλιά σημείωση. Commit `7770062`.
> **AUD-045 ✅ FIXED (18/12/2026, P3, `2.4.18+58`):** επιβεβαιώθηκε 05/12/2026. Η `rescheduleFailedTransaction` έκανε `get` + `batch.commit()` χωρίς timeout/μήνυμα και χωρίς server truth. **Διόρθωση:** online-only `runTransaction` με typed `ScheduledRescheduleOutcome` και `ScheduledExecutionPolicy.rescheduleDecision` (notFound/referenceFailure/alreadyExecuted/alreadyCancelled/notFailed/inconsistentPair/notFuture/rescheduled), φρέσκια ανάγνωση self + peer (pre-read hint για legacy ζεύγη), έλεγχος ακέραιου/ομοιόμορφα αποτυχημένου ζεύγους, καθαρισμός `execution_failed`/`execution_failed_reason`/`execution_failed_at` (και στα 2 legs για μεταφορές)· αποτυχία αναφοράς (E120) παραμένει `ScheduledReferenceFailureException`. `home_page.dart`: offline guard πριν το `showDatePicker` (`ConnectivityService.isConfirmedOffline` → `MessagePolicy.scheduledRescheduleNeedsConnection`), `awaitOnlineOutcome` με `TransactionWritePolicy.onlineTimeout`, timeout → `MessagePolicy.writeUnconfirmed` χωρίς ψευδή επιτυχία, typed μηνύματα· `scheduled_transactions_page.dart` hardcoded offline μήνυμα ακύρωσης → `MessagePolicy.scheduledCancelNeedsConnection`. `firestore.rules`: `isRescheduleFailureClear()` επιτρέπει `execution_failed` true→false μόνο με αύξηση `scheduled_for_date` σε μελλοντική ημερομηνία και όχι executed/deleted, με null reason/at· validation reason/at. Tests: νέο `scheduled_transactions_service_reschedule_test.dart` (13 tests) + policy/message tests, σύνολο **1091/1091 → 1115/1115** (+24)· rules emulator **141 → 147 checks** (+6). analyze 0/0/0, **1115/1115**· λεπτομέρειες `oldsessions/122-aud045-reschedule-online.md`.
> **AUD-046 ✅ FIXED (17/12/2026, χωρίς bump, `2.4.16+56`):** επιβεβαιώθηκε 05/12/2026. Μοναδικά call sites `app_start.dart:380` και `home_page.dart:141`· timer `home_page.dart:78-81` ανά ώρα· κανένα `WidgetsBindingObserver`/connectivity listener για scheduled (μόνο `budget_page.dart`/`session_lock_service.dart` έχουν lifecycle). `_showFailedScheduledDialogs` μόνο από `_checkStartupExecutions` (`home_page.dart:114`). **Διόρθωση:** νέο `core/utils/scheduled_check_policy.dart` (`canShowDialogs`/`canContinueDialogs`/`shouldStartFlow`/`isOnlineRisingEdge`/`shouldShowFailure`, 23 tests)· `home_page.dart`: `WidgetsBindingObserver` (resume → έλεγχος + ροή διαλόγων), listener rising edge στο `ConnectivityService` (χωρίς αντικατάσταση του `onConfirmedOnline`), listeners `SessionLockService.locked/obscured`, re-entry σε `_onPageChanged`/`build` (post-frame, gated)`· μία εκκρεμής ροή (`_pendingFailedDialogs`/`_failedDialogRunning`/`_failedDialogsReentryScheduled`), ασφαλής στιγμή = resumed, ξεκλείδωτο, όχι obscured, Home route current, tab «Αρχική»· `_showFailedScheduledDialog` → `Future<bool>` (`false` = αναβολή, η εκκρεμότητα μένει)· διάλογοι μετά από κάθε online έλεγχο (timer/resume/online)· «Κλείσιμο» reference failure → `_dismissedReferenceFailures` (όχι ξανά στο ίδιο session). Καμία αλλαγή Firestore/rules/index/providers/service. analyze 0/0/0, **1053/1053**. Λεπτομέρειες: `oldsessions/118-aud046-scheduled-resume-online.md`.
> **AUD-047 ✅ FIXED (16/12/2026, `2.4.14+54`):** `write_outcome.dart:56-64` late error → μόνο log· `MessagePolicy.writeQueued` υπόσχεται συγχρονισμό· Web memory-only cache → reload χάνει την ουρά. **Διόρθωση:** επέκταση E120 — journal kind `delete` (soft delete `deleted:true` ή απών doc → clear, αλλιώς rejected), `_trim` με προτεραιότητα pending, `_publishRejected` dedupe, `_notifyRejected` ουδέτερο κείμενο + timeout 3s, μόνιμο `OfflineRejectedBanner` (Αρχική + Κινήσεις, «Κατάλαβα» = όλα), `MessagePolicy.queuedMessage` με ειλικρινή Web προειδοποίηση (warning 8″ χωρίς persist), `onLateError` → reconcile, auth reset στο `main.dart`. Residuals: DESIGN §11 L43/L46–L48 (UI χωρίς widget tests, reconcile race, «Κατάλαβα» = όλα, μεταφορές χωρίς journal). Λεπτομέρειες: `oldsessions/111-aud047-late-reject-web.md`.
> **AUD-048 ✅ FIXED (19/12/2026, P4, `2.4.20+60`):** επιβεβαιώθηκε 05/12/2026. `connectivity_service.dart:33` `isConfirmedOffline = _isInitialized && !_isOnline`· `:70-78` online → 2s debounce πριν `_isOnline=true`· `_initConnectivity` θέτει `_isInitialized=true` αμέσως (`:43-47`). Άρα ~2″ μετά την εκκίνηση δηλώνει confirmed offline· αν ο startup έλεγχος (`app_start.dart:366`) πέσει εκεί, παραλείπεται. **Διόρθωση:** `_isConfirmingOnline` (true όσο εκκρεμεί το 2s debounce) + `isConfirmedOffline = _isInitialized && !_isOnline && !_isConfirmingOnline`· generation guard `_statusRevision` για απόρριψη stale confirm· `_isDisposed` guard· `notifyListeners` στις αλλαγές αναμονής· προαιρετική ένεση `Connectivity`. Tests: νέο `connectivity_service_aud048_test.dart` (8 tests)· analyze 0/0/0, **1134/1134 → 1142/1142**. Λεπτομέρειες: `oldsessions/124-aud048-connectivity-confirm.md`. Device test: POCO X3 ✅ (build 2.4.20+60).
> **AUD-049 ✅ FIXED (07/12/2026, `2.4.1+41`, μαζί με AUD-061):** το edit sheet δεν μηδενίζει πλέον κατηγορία/υποκατηγορία που δεν βρίσκεται στην active λίστα· προσθέτει synthetic dropdown item με το raw id («(Διαγραμμένη κατηγορία)»/«(Διαγραμμένη υποκατηγορία)») και το save διατηρεί το id. Αν αλλάξει κατηγορία, η υποκατηγορία καθαρίζεται όπως πριν.
> **AUD-058 ✅ FIXED (07/12/2026, `2.3.32+39`):** παρατηρήθηκε στον καθαρισμό των disposable χρηστών του AUD-042 (Pixel 9 emulator, `2.3.31+38`): και στις δύο διαγραφές τα Firestore δεδομένα σβήστηκαν, αλλά το Auth delete δεν έτρεχε στην πρώτη προσπάθεια. **Αιτία:** η `finalizeDeletion()` ξαναδιαγραφούσε το root doc, ενώ το `deleteAccountData()` το είχε ήδη διαγράψει· οι κανόνες επιτρέπουν root delete μόνο με `deleted:true`, άρα η δεύτερη διαγραφή σε ανύπαρκτο doc απορριπτόταν (`resource` = null), ο marker ξαναγραφόταν και η ροή ζητούσε «Συνέχισε τη διαγραφή» — που πετύχαινε γιατί ο marker υπήρχε ξανά. **Διόρθωση:** server read του root και διαγραφή **μόνο αν υπάρχει** (χρειάζεται στο retry μετά από αποτυχημένο Auth delete), μετά `user.delete()`. Νέο integration test σε Firestore + Auth emulator με τα πραγματικά rules (περνά μετά τη διόρθωση, αποτυγχάνει πριν) + rules case «root delete δεύτερη φορά → deny» (131 checks). Λεπτομέρειες: `oldsessions/93-aud058-delete-finalize.md`.
> **AUD-059 ✅ FIXED (07/12/2026, `2.4.0+40`):** νέο `core/utils/subcategory_policy.dart` — `withoutSubcategoryKey` (`__none__`), `withoutSubcategoryLabel` («Χωρίς υποκατηγορία»), `isWithoutSubcategory` (null/κενό/whitespace) και `matchesSelection` (κενά σύνολα → καμία αλλαγή· πραγματική υποκατηγορία μόνο αν επιλεγμένη· χωρίς υποκατηγορία μόνο αν η κατηγορία είναι στο without-set). Το `getFilteredTransactionsForPeriod` δέχεται `withoutSubcategoryCategoryIds`· το `stats_page` έχει «Χωρίς υποκατηγορία» ανά κατηγορία με default ON όταν τσεκάρεται η κατηγορία και OFF όταν ξετσεκάρεται, ορατό μόνο σε τσεκαρισμένη κατηγορία· το without-set χτίζεται μόνο από τσεκαρισμένες ορατές κατηγορίες· label σε οθόνη/Excel/PDF/grouping· label στο `tag_stats`· bucket `__none__` στο `graf_5`. Tests: 11 policy + 5 provider cases· σύνολο **720/720**. Λεπτομέρειες: `oldsessions/94-aud059-null-subcategory-reports.md`.
> **AUD-060 ✅ FIXED (09/12/2026, μέσω E120):** κινήσεις με **διαγραμμένη/κρυφή** υποκατηγορία εξακολουθούσαν να χάνονται από το `graf_5` (το bucket δεχόταν μόνο null/κενό· ό,τι id δεν υπήρχε στον χάρτη προσπερνιόταν) και από τις αναφορές `stats_page` (η λίστα υποκατηγοριών είναι active-only, άρα το id δεν μπορούσε να επιλεγεί). **Διόρθωση στο E120:** νέο orphan set στο `SubcategoryPolicy`, το `stats_page` συμπεριλαμβάνει τις ορφανές υποκατηγορίες όταν η κατηγορία είναι πλήρως επιλεγμένη και τις εμφανίζει με ετικέτα, το `graf_5` τις βάζει σε ειδικό bucket αντί να τις πετά, και ο τύπος ορφανής κατηγορίας προκύπτει από το πρόσημο του ποσού. Καμία αλλαγή/διόρθωση δεδομένων. Λεπτομέρειες: `oldsessions/106-e120-offline-reference-journal.md`.
> **AUD-061 ✅ FIXED (07/12/2026, `2.4.1+41`):** αφαιρέθηκε η «Παράλειψη»· `selectSubcategory` δέχεται μόνο πραγματικό id και `canEnterDetails`/save απαιτούν υποκατηγορία. Νέο `SubcategoryPolicy` (default id `sub-default`, όνομα ανά τύπο, `planDefaultSubcategory`) + `CategoriesProvider.ensureDefaultSubcategory` (per-category loaded gate· active → return· deleted → μόνο un-delete· hidden/κατειλημμένο id → auto id· create χωρίς merge) και typed `DefaultSubcategoryResult`. Το edit sheet κρατά διαγραμμένα ids με synthetic items, ζητά υποκατηγορία για legacy null και προσφέρει δημιουργία default όταν δεν υπάρχει καμία. Καμία αλλαγή rules/schema/migration· τα legacy null και οι μεταφορές μένουν στο AUD-059. Tests: 19 policy + σύνολο **728/728**. Λεπτομέρειες: `oldsessions/95-aud061-required-subcategory.md`.

### Νέο εύρημα επανελέγχου (07/12/2026)

| Ημερομηνία | Περιοχή | Εύρημα | Επίπτωση | Πρόταση διόρθωσης | Προτεραιότητα | Κατάσταση |
|---|---|---|---|---|---|---|
| 2026-12-07 | Docs — `README.md` / `DESIGN.md` / `error_list.md` | Παλιές μετρήσεις και παραδείγματα έκδοσης, μετατοπισμένα line refs και ελλιπές σύνολο ανοιχτών: 47/26→**48/27**, 71/24→**72/25**, 8→**12** call sites, 20→**23** `current_balance`, §1.5.2 `2.3.29+36`→`2.4.3+43`, §3.2 χωρίς 3 utils, `main.dart`/provider/service refs, 16 ανοιχτά χωρίς **E111** | Παραπλανητική τεκμηρίωση | Ενημέρωση docs (χωρίς κώδικα/version bump) | P4 | ✅ FIXED 2026-12-07 |

### Νέο εύρημα επανελέγχου (09/12/2026)

| Ημερομηνία | Περιοχή | Εύρημα | Επίπτωση | Πρόταση διόρθωσης | Προτεραιότητα | Κατάσταση |
|---|---|---|---|---|---|---|
| 2026-12-09 | scheduled create / offline | Το `createScheduledTransaction` (`scheduled_transactions_service.dart:89-103`) παράγει id εσωτερικά (`_uuid.v4()`, γρ. 103) και γράφει (`:138-143`)· offline queued create με κατηγορία που διαγράφεται πριν το sync απορρίπτεται χωρίς journal | Σιωπηλή απώλεια προγραμματισμένης κίνησης | Ίδια προαιρετική παράμετρος `transactionUuid` + journal kind=`scheduledCreate` | P2 | ✅ FIXED 2026-12-09 |
| 2026-12-09 | Docs — `DESIGN.md` / `oldsessions/106` | Παλιά έκδοση/παραδείγματα (`2.4.10+50`, `2.4.9`/build `49`), **136** Dart αρχεία αντί **143**, §3.2 χωρίς `period_lease_policy.dart`/`stats3_policy.dart`/`stats4_policy.dart`, μετατοπισμένα line refs (§4.1, `main.dart`, providers/services, connectivity), **72** κλήσεις σε **31** αρχεία αντί **32** (presentation **33**→**32**, core **9/9**→**10/10**) και typo «Τests» στο κεφ. 106 | Παραπλανητική τεκμηρίωση | Ενημέρωση docs (χωρίς κώδικα/version bump) | P4 | ✅ FIXED 2026-12-09 |

### Νέο εύρημα επανελέγχου (14/12/2026)

| Ημερομηνία | Περιοχή | Εύρημα | Επίπτωση | Πρόταση διόρθωσης | Προτεραιότητα | Κατάσταση |
|---|---|---|---|---|---|---|
| 2026-12-14 | Docs — `DESIGN.md` §5.5 (`AppMessenger`) | Το DESIGN δήλωνε «`liveRegion: true` για screen readers», αλλά ο κώδικας (`app_messenger.dart:196-220`) εμφανίζει `SnackBar` με `Text` χωρίς `Semantics`/`liveRegion`/`announce`· 0 εμφανίσεις `liveRegion` στο `app_messenger.dart` (65 `liveRegion: true` σε 36 άλλα αρχεία του `lib/`, 17/12/2026) | Παραπλανητική τεκμηρίωση: εμφάνιζε λυμένο το ανοιχτό **E111** (accessibility) | Διόρθωση της γραμμής του DESIGN ώστε να δηλώνει ότι δεν υπάρχει `Semantics`/`liveRegion`/`announce` (ανοιχτό E111) — έγινε 17/12/2026 χωρίς υλοποίηση E111 | P4 | ✅ FIXED 2026-12-17 |
| 2026-12-14 | Docs — `oldsessions.md` «Έλεγχος συνέπειας» | Το πλήθος κεφαλαίων/γραμμών είχε μείνει στα **107** (01–107) και **6604** γρ., ενώ ο φάκελος έχει **108** αρχεία (01–108) και **6672** γρ. — ο κανόνας του ίδιου αρχείου απαιτεί ισότητα με τις γραμμές του πίνακα «Κεφάλαια» | Παραπλανητικός έλεγχος συνέπειας | Ενημέρωση των δύο τιμών (χωρίς κώδικα/version bump) | P4 | ✅ FIXED 2026-12-14 |

### Νέο εύρημα επανελέγχου (16/12/2026)

| Ημερομηνία | Περιοχή | Εύρημα | Επίπτωση | Πρόταση διόρθωσης | Προτεραιότητα | Κατάσταση |
|---|---|---|---|---|---|---|
| 2026-12-16 | Docs — `DESIGN.md` / `oldsessions.md` / `error_list.md` / `oldsessions/112` | Ασυμφωνίες μετά τα AUD-047/E132/E133/E134: έκδοση `2.4.13+53`→`2.4.14+54` (6 σημεία), 144→**146** Dart αρχεία, §3.2 χωρίς `offline_rejected_banner.dart`, `AccessibilityService` 59→**57**, §5.1 72/32→**71/31** (UI 31/11), μετατοπισμένα line refs (§4.1/§4.4/§6.2/§6.3/§8.5/§11, `transactions_show_page.dart`), §8.3 offline writes Web + journal kind `delete`, §5.5 Web queued warning 8″, §5.17 τίτλος/E134, «Τελευταίο κεφάλαιο 111→112», quality gates device `2.4.14+54`/Chrome smoke, 17→**16** ανοιχτά (AUD-045/046/048), E111 φραστική/`accessibility_service.dart:36`/E134 `L135-141` | Παραπλανητική τεκμηρίωση | Ενημέρωση docs (χωρίς κώδικα/version bump) | P4 | ✅ FIXED 2026-12-16 |
| 2026-12-16 | Docs — `DESIGN.md` / `oldsessions.md` / `README.md` / `error_list.md` | Ασυμφωνίες μετά τα E135–E143: έκδοση `2.4.14+54`→`2.4.15+55` (§1.1/§1.5.2/footer), 146→**148** Dart αρχεία, §3.2 χωρίς `budget_batch_policy.dart`/`calendar_date_policy.dart` & E135–E143 περιγραφές, §5.5/§8.5/§8.9 χωρίς E135–E143, μετατοπισμένα line refs (§5.6/§6.3), §11 L49 budget offline, README «ανά σύνολο», `oldsessions.md` τρέχουσα κατάσταση/device test/6904 γρ., `oldsessions/113` διαδρομή `core/messaging/app_messenger.dart` | Παραπλανητική τεκμηρίωση | Ενημέρωση docs (χωρίς κώδικα/version bump) | P4 | ✅ FIXED 2026-12-16 |

### Νέο εύρημα επανελέγχου (17/12/2026)

| Ημερομηνία | Περιοχή | Εύρημα | Επίπτωση | Πρόταση διόρθωσης | Προτεραιότητα | Κατάσταση |
|---|---|---|---|---|---|---|
| 2026-12-17 | `budgets_provider.dart` (E139 follow-up) | Saves και deletes γράφονταν σε ξεχωριστές σειρές chunks (πρώτα όλα τα save batches, μετά delete batches) → με σύνολο ops ≤499 δεν ήταν ένα atomic batch· σχόλια «all-or-nothing» ανακριβή | Μερική εφαρμογή σε αποτυχία/partial έκβαση | Ενιαία σειρά ops (saves→deletes) chunked ≤499, ένα `WriteBatch`/chunk, mixed save+delete test | P3 | ✅ FIXED 2026-12-17 (2.4.16+56) |
| 2026-12-17 | `stats4_budget_page.dart` `_getBudgetDateRange` (E140 follow-up) | `add(Duration(days: 6/29/364))` σε ημέρα DST μετατοπίζει ώρα/ημέρα | Λάθος εύρος ημερομηνιών νέου budget | `CalendarDatePolicy.addDays` + `dateOnly` για custom εύρος, tests | P3 | ✅ FIXED 2026-12-17 (2.4.16+56) |
| 2026-12-17 | `budget_edit_policy.dart` (E135 follow-up) | Legacy `total` παρέμενε στα `preserved`/carried ενώ το E135 ορίζει «άθικτο» | Ανεπιθύμητη μεταφορά legacy total | Εξαίρεση `isTotalBudget` από `buildPlan`/`carryPreservedToGroup`, tests | P3 | ✅ FIXED 2026-12-17 (2.4.16+56) |
| 2026-12-17 | Docs — `error_list.md` / `DESIGN.md` / `oldsessions.md` | Ξεπερασμένες σημειώσεις/σειρά/έκδοση μετά τα follow-up· έλλειψη περιγραφών unified batch, `addDays`, write-path tests | Παραπλανητική τεκμηρίωση | Ενημέρωση docs (μαζί με `2.4.16+56`) | P4 | ✅ FIXED 2026-12-17 |
| 2026-12-17 | Docs — `oldsessions.md` «Έλεγχος συνέπειας» / `error_list.md` κεφαλίδα | Το «Σύνολο γραμμών κεφαλαίων» είχε μείνει **6933** ενώ ο φάκελος `oldsessions/` έχει **6937** γρ. (κεφ. 114 = 33 γρ.)· η κεφαλίδα κατάστασης audit ανέφερε ακόμη 16/12/2026 χωρίς το follow-up E135/E139/E140 | Παραπλανητική τεκμηρίωση / παρωχημένη σύνοψη κατάστασης | Ενημέρωση τιμής σε **6937** και κεφαλίδας σε 17/12/2026 με το follow-up | P4 | ✅ FIXED 2026-12-17 |
| 2026-12-17 | `lib/presentation` (26 αρχεία) + `ui_tokens.dart` | Hardcoded χρώματα (313 hits `Colors.*`/`Color(0x…)`) με ασυνεπές contrast/light-dark σε semantic accents, labels, gradients/avatars, foregrounds, error/warning/danger mappings, row tints | Ασυνεπής εμφάνιση/contrast μεταξύ θεμάτων και σημείων | Νέες palettes `graf2/3/5` στο `ui_tokens.dart`· semantic getters/helpers (`getOnPrimary`/`getOnError`/`getOnSecondary` σε token surfaces· `getAccessibleTextColor` μόνο σε δυναμικά τελικά αδιαφανή backgrounds)· διατήρηση εξαιρέσεων branding/PDF/grid-skeleton/shadows/disabled/Excel/transparent | P3 | ✅ FIXED 2026-12-17 (2.4.16+56) |
| 2026-12-17 | `stats2_averages_page.dart` `_buildAppBar` (E145) | Το `leading` back arrow δεν είχε χρώμα και το `AppBar` δεν όριζε `foregroundColor`/`iconTheme`: κληρονομούσε `textPrimary` του `appBarTheme` (`#1C1B1F` light / `#E6E1E5` dark) πάνω σε `primary` (`#6750A4` / `#D0BCFF`) αντί `onPrimary` (λευκό/μαύρο) | Λάθος contrast/χρώμα βέλους «Πίσω» στη σελίδα «Μέσοι Όροι Κατανάλωσης» | `foregroundColor: ColorsUI.getOnPrimary(brightness)` + `iconTheme: IconThemeData(color: ColorsUI.getOnPrimary(brightness))` στο `AppBar` | P3 | ✅ FIXED 2026-12-17 (2.4.16+56) |
| 2026-12-17 | `options_page.dart` (E146) | Οι διαδρομές «Στατιστικά από Tags» και «Στόχος Εξοικονόμησης» παρείχαν νέο `ConnectivityService()` αντί του global που έχει αρχικοποιηθεί στο startup· το νέο ξεκινά με `_isOnline=false` και χρειάζεται async check + 2s debounce για να επιβεβαιώσει online | Ψευδές banner/μήνυμα «Εκτός σύνδεσης» για ~2s κατά την είσοδο στα «Στατιστικά από Tags» ενώ υπάρχει δίκτυο | `ChangeNotifierProvider<ConnectivityService>.value(value: context.read<ConnectivityService>())` και στις δύο διαδρομές | P3 | ✅ FIXED 2026-12-17 (2.4.16+56) |
| 2026-12-17 | Docs — `error_list.md` / `DESIGN.md` / `oldsessions.md` | Έλεγχος ευθυγράμμισης docs μετά τα E144–E146: ξεπερασμένα line refs (AUD-045/046/048, E111, εύρημα 14/12)· φραστική E111 (0 `liveRegion` μόνο στο `app_messenger.dart`· κεφ. 113/E139 άγγιξε το αρχείο)· `DESIGN.md` §5.5 δήλωνε `liveRegion: true` ενώ είναι ανοιχτό το E111· έλειπαν οι κανόνες E145 (AppBar foreground/iconTheme = `getOnPrimary`) και E146 (reuse global `ConnectivityService` μέσω `.value`) και σημείωση για το κενό §10.2· `oldsessions.md` quality gates = τελευταία επιτυχής εκτέλεση ανά gate | Παραπλανητική τεκμηρίωση | Ενημέρωση docs (χωρίς κώδικα/version bump)· analyze 0/0/0, test 1030/1030 επιβεβαιωμένα 17/12/2026 | P4 | ✅ FIXED 2026-12-17 |
| 2026-12-17 | `home_page.dart` `_runFailedScheduledDialogs` (AUD-046-R1) | Το `_pendingFailedDialogs = false` γράφεται μόνο μετά το loop· νέο request όσο τρέχει η ροή (π.χ. ωριαίος έλεγχος με ανοιχτό διάλογο) χάνεται μόλις τελειώσει η ροή | Χαμένη εμφάνιση νέας αποτυχίας έως τον επόμενο trigger (έως 1 ώρα) | Μηδενισμός στην αρχή της ροής· `!completed`/exception → pending true· νέα είσοδος μετά την ολοκλήρωση αν pending true | P3 | ✅ FIXED 2026-12-17 (2.4.16+56) |
| 2026-12-17 | `home_page.dart` `_showFailedScheduledDialog` (AUD-046-R2) | Οι έλεγχοι πριν το πρώτο `showDialog` (μετά από query + `getAccountName`) χρησιμοποιούν `_canContinueDialogs()` χωρίς `routeIsCurrent`· αλλαγή διαδρομής στο μεσοδιάστημα ανοίγει διάλογο πάνω σε υποσελίδα | Διάλογος αποτυχίας πάνω από άλλη διαδρομή (παραβίαση 1Α) | Πλήρες `_isSafeDialogMoment()` για την πρώτη εμφάνιση· `_canContinueDialogs()` μόνο μετά από δικό μας διάλογο | P3 | ✅ FIXED 2026-12-17 (2.4.16+56) |
| 2026-12-17 | `home_page.dart` `_onLockStateChanged`/`_onObscuredChanged` (AUD-046-R3) | Οι listeners καλούν πάντα `_requestFailedDialogs()` χωρίς έλεγχο pending· κάθε unlock/obscured αλλαγή κάνει Firestore query ακόμη και χωρίς εκκρεμή ροή | Περιττά queries/είσοδοι σε resume (αποκόπτονται από running αλλά το κόστος μένει) | Re-entry μόνο όταν `_pendingFailedDialogs == true`· `resumed` και τέλη online ελέγχων ως έχουν | P3 | ✅ FIXED 2026-12-17 (2.4.16+56) |
| 2026-12-17 | `home_page.dart` `didChangeAppLifecycleState` (AUD-046-R4) | Κάθε `resumed` (βιομετρικό prompt, system dialogs, focus Windows) ξεκινά νέο `_checkScheduledTransactions()` χωρίς throttle | Περιττά Firestore queries σε συχνά inactive→resumed | Throttle 30″ στο resume check (`ScheduledCheckPolicy.shouldRunResumeCheck`)· το `_requestFailedDialogs()` μένει πάντα | P3 | ✅ FIXED 2026-12-17 (2.4.16+56) |

### Νέο εύρημα επανελέγχου (18/12/2026)

| Ημερομηνία | Περιοχή | Εύρημα | Επίπτωση | Πρόταση διόρθωσης | Προτεραιότητα | Κατάσταση |
|---|---|---|---|---|---|---|
| 2026-12-18 | `core/widgets/offline_appbar_chip.dart`, `core/widgets/tag_selector_widget.dart`, `core/utils/message_policy.dart`, `core/widgets/startup_error_view.dart`, `main.dart` (E147, follow-up E144) | Το SPoT των χρωμάτων/contrast του E144 κάλυψε μόνο το `lib/presentation`· εκτός έμειναν hardcoded χρώματα και τοπικοί υπολογισμοί αντίθεσης: `offline_appbar_chip.dart:21,23,31,37` (`Colors.black`/`Colors.white`/`Colors.orangeAccent`), `tag_selector_widget.dart:272-279` (`_contrastColor` με απλοποιημένο luminance 0.299/0.587/0.114 → `black87`/`white`), `message_policy.dart:273-278` (`foregroundFor` με δικό του `computeLuminance`/contrast → `Colors.black`/`Colors.white`) και `main.dart:431` (`Colors.redAccent.shade100` στο startup fallback). Προς απόφαση αν το startup fallback (`startup_error_view.dart`) μένει σκόπιμη εξαίρεση | Διπλή πηγή αλήθειας στο contrast (κίνδυνος απόκλισης/μη εγγυημένης αντίθεσης, π.χ. selected tags) και hardcoded χρώματα εκτός θεμάτων (offline chip/startup fallback) | Ενοποίηση με τον υπολογισμό contrast του `ColorsUI` (`getAccessibleTextColor` ή κοινό pure helper για black/white): απόφαση αν το `MessagePolicy.foregroundFor` επιστρέφει tokens (αλλάζουν τα tests `message_policy_test.dart:97-110` που περιμένουν `Colors.black`/`Colors.white`) ή κρατά black/white μέσω κοινού helper· αντικατάσταση `_contrastColor` στο `tag_selector_widget` (προσοχή στο πραγματικό/composited background)· semantic tokens/contrast για το `OfflineAppBarChip` σε light/dark· απόφαση/εξαίρεση για `main.dart:431` (και `startup_error_view.dart`). Tests + οπτικός έλεγχος | P3 | ✅ FIXED 2026-12-18 (2.4.16+56, χωρίς bump) |
| 2026-12-18 | Docs — `DESIGN.md` §6.2, `README.md`, `error_list.md` | Έλεγχος ευθυγράμμισης docs μετά το AUD-045 / `2.4.18+58`: έλειπαν τα πεδία `execution_failed`, `execution_failed_reason`, `execution_failed_at` από το schema των `transactions` στο §6.2 (αναφέρονταν ήδη σε §5.11/§7.1)· έλειπε από το `README.md` η αναφορά στις αποτυχημένες προγραμματισμένες κινήσεις (ειδοποίηση + διαγραφή/επαναπρογραμματισμός)· το E111 ανέφερε ακόμη «μετά τα AUD-045/AUD-048» ενώ το AUD-045 είναι FIXED | Παραπλανητική τεκμηρίωση / ελλιπής περιγραφή λειτουργίας | Ενημέρωση docs (χωρίς κώδικα/version bump) — backup: `backups/2026-12-18-aud045-docs-audit/` | P4 | ✅ FIXED 2026-12-18 (χωρίς bump) |

### Νέο εύρημα επανελέγχου (19/12/2026)

| Ημερομηνία | Περιοχή | Εύρημα | Επίπτωση | Πρόταση διόρθωσης | Προτεραιότητα | Κατάσταση |
|---|---|---|---|---|---|---|
| 2026-12-19 | `stats4_budget_page.dart` `_saveBudgets`, `budget_model.dart` `matchesTransaction` (E149, follow-up E148) | Τα budgets από το stats4 αποθηκεύονται με `accountId: null` και χωρίς scope, ενώ το προτεινόμενο όριο υπολογίστηκε με φιλτραρισμένη επιλογή (`_calcInput.selection`): category budget μετρά εξαιρούμενη υποκατηγορία και εξαιρούμενο λογαριασμό· subcategory budget μετρά εξαιρούμενο λογαριασμό (`budget_model.dart:240-243`) — τα subcategory budgets είναι σωστά μόνο για εξαίρεση υποκατηγορίας. Ο διάλογος δεν προειδοποιεί για την ασυνέπεια | Λάθος «Spent»/άμεση υπέρβαση μετά την αποθήκευση όταν υπάρχουν εξαιρέσεις | Αποθήκευση scope (`included_account_ids`, `included_subcategory_ids` προαιρετικά) από snapshot επιλογής, σεβασμός στο `matchesTransaction`, διατήρηση στην επεξεργασία (`input_budget_page`/`BudgetEditPolicy`), validation rules, tests, docs | P3 | ✅ FIXED 2026-12-19 (2.4.19+59) |
| 2026-12-19 | Docs — `DESIGN.md`, `error_list.md`, `oldsessions.md`, `oldsessions/124` | Ασυμφωνίες μετά το AUD-048 / `2.4.20+60`: παλιός τύπος `isConfirmedOffline` και line ref στο `DESIGN.md` (`connectivity_service.dart:122-126` αντί `:167-173`)· το E111 ανέφερε ακόμη «μετά το AUD-048»· λάθος label P3 στο E111 (δεν έχει προτεραιότητα) | Παραπλανητική τεκμηρίωση | Ενημέρωση docs (χωρίς κώδικα/version bump) — backup: `backups/2026-12-19-aud048-docs-sync/` | P4 | ✅ FIXED 2026-12-19 (χωρίς bump) |

## Μελλοντικά Features

> **Κανόνας:** εδώ καταγράφονται **όλα** τα μελλοντικά features/ιδέες/βελτιώσεις που δεν είναι ενεργή εκκρεμότητα, ώστε να μη ξεχαστούν. Δεν είναι ουρά υλοποίησης· όταν αποφασιστεί να γίνει κάτι, η γραμμή του μεταφέρεται στη «Σειρά εκκρεμοτήτων» με ID. Τίποτα δεν διαγράφεται — αλλάζει μόνο κατάσταση/ημερομηνία.

| ID | Feature | Λεπτομέρεια | Κατάσταση | Ημ/νία |
|---|---|---|---|---|
| P4 | Κρύψιμο ποσών στα «Πρόσφατα» (recents) | `FLAG_SECURE` στο `MainActivity` (native) + iOS snapshot masking· εναλλακτική: ενεργοποίηση μόνο σε `onPause`/`onResume` για να μη κόβονται τα screenshots όσο χρησιμοποιείται η εφαρμογή· προσοχή στο recents screenshot των νεότερων Android (προς επαλήθευση) | 🔮 FUTURE | 2026-12-01 |
| SEC-010 | Επαλήθευση email στην εγγραφή | Προέλευση **E105** (`auth_service.dart`): αποστολή verification + guards πριν την είσοδο· ροή/κείμενα/όρια προς σχεδιασμό | 🔮 FUTURE | 2026-12-01 |


> Τα **SEC-005c**, **SEC-006a**, **SEC-006b**, **E90**, **E91**, **E92** διορθώθηκαν 28/11/2026 (`2.3.19+26`). Τα **E93–E101** διορθώθηκαν επίσης (E93–E100 στις 28/11/2026, **E101 στις 29/11/2026** — χωρίς version bump). Τα **E102–E104** διορθώθηκαν 29/11/2026· το **E105** μεταφέρθηκε στο **SEC-010** (🔮 «Μελλοντικά Features»). Το **P3** (dead code) έκλεισε επίσης 29/11/2026. Τα **E106–E108** διορθώθηκαν 30/11/2026 (χωρίς version bump)· το **E109** διορθώθηκε 30/11/2026 στην `2.3.21+28`. Το **P5** διορθώθηκε 01/12/2026 (`2.3.22+29`). Το **E110** διορθώθηκε 01/12/2026 (χωρίς version bump).

> **L11** ✅ **FIXED** 27/11/2026 (`2.3.14+21`): ο κεντρικός presenter `AppMessenger` + `MessagePolicy` ολοκληρώθηκε και τα 89 sites μεταφέρθηκαν (0 άμεσα `SnackBar(`). Ο post-commit έλεγχος βρήκε **E77–E83**· **όλα διορθώθηκαν** και το νέο device test πέρασε. Λεπτομέρειες παρακάτω.

> **E5** ✅ διορθώθηκε 26/11/2026 (`2.3.11+18`): σταθερά ids onboarding + server-truth gate + καμία εγγραφή offline (λεπτομέρειες παρακάτω). **E63** ✅ διορθώθηκε μαζί του (σταθερό `cat-transfer`). **E64** ✅ διορθώθηκε 26/11/2026 (`2.3.12+19`): server-truth `ensureUserDocument`, καμία εγγραφή offline, χωρίς poll. **E65** ✅ διορθώθηκε 26/11/2026 (`2.3.13+20`): βιομετρικό από το ίδιο doc, fail-closed χωρίς δεύτερο read.

> **L18** ✅ διορθώθηκε 25/11/2026 (`2.3.8+15`) — το «Δοκιμή ξανά» ξανατρέχει την αρχικοποίηση (λεπτομέρειες: `DESIGN.md` §4.4, §11 L18). **Hardening `2.3.9+16`:** timeout 20s, disabled κουμπί όσο τρέχει, debug log σε αποτυχία/λήξη.
> **E58/E59** ✅ διορθώθηκαν 25/11/2026 (`2.3.10+17`): όλη η εκκίνηση (theme/notifications/connectivity) μπήκε σε δοχείο σφάλματος με per-step timeouts και η άδεια ειδοποιήσεων ζητείται μετά το πρώτο frame· το `Phoenix` + `flutter_phoenix` αφαιρέθηκαν.
> **E15/L6** ✅ διορθώθηκαν 25/11/2026 (χωρίς version bump, κεφ. 40): νεκρός κώδικας + no-op sync hook αφαιρέθηκαν· το χρέος των άμεσων `SnackBar` (**L11**) μεταφέρθηκε στον `AppMessenger` 27/11/2026 (`2.3.14+21`)· όλα τα σχετικά ευρήματα **E77–E84** έκλεισαν.

> **E67/L37** ✅ διορθώθηκε 27/11/2026 (`2.3.15+22`): το `ColorsUI.getAccessibleTextColor` εγγυάται πλέον αντίθεση ≥ 4.5:1 (tokens του theme → fallback black/white) + sweep test 256 γκρι· αφαιρέθηκε νεκρή έκφραση στο `stats_page`. Τα follow-ups **E85** (αδρανές `fg`, ημιδιαφανές `bg`) έκλεισαν ως 🚫 **WON'T FIX** (καμία ορατή επίπτωση).

> **E86** ✅ διορθώθηκε 27/11/2026 (`2.3.16+23`): πλήρης διαγραφή λογαριασμού με client cascade **12 συλλογών** (+ υποκατηγορίες), marker `deleted:true`/`deleted_at`, reauth-first με κωδικό, root delete μόνο μετά από πλήρη cascade και resume guard («Συνέχισε τη διαγραφή») σε `AppStart`/`LoginPage`. Device tests POCO X3 ✅ (πλήρης διαγραφή, λάθος κωδικός, offline guard, resume, demo integrity).

> Τα E6 και E8 είναι κλειστά (σκόπιμη συμπεριφορά / εγγενής περιορισμός) — δεν περιμένουν ενέργεια.
> Τα **E11**, **E13**, **E24** διορθώθηκαν μαζί (έκδοση `2.2.0+6`, 21/11/2026)· τα **E18/E21/E23/E25** είναι ℹ️ INFO.
> Τα **E12**, **E16**, **E26** διορθώθηκαν με την **αρχειοθέτηση λογαριασμών** (έκδοση `2.3.0+7`, 21/11/2026).
> Το **E28** διορθώθηκε με την **ίδια λογική στις αναφορές** — φίλτρο `stats_page`/`tag_stats_page` (έκδοση `2.3.1+8`, 22/11/2026).
> Το **E27** διορθώθηκε με **μία πηγή αλήθειας για τις εξαιρέσεις** (`AccountsProvider`) — γράφημα και Λογαριασμοί δείχνουν το ίδιο σύνολο (έκδοση `2.3.3+10`, 22/11/2026).
> Τα **E14, E19, E29–E33** διορθώθηκαν μαζί με την **επαναφορά λογαριασμού** (έκδοση `2.3.4+11`, 23/11/2026).
> Τα **E34, E37–E47** διορθώθηκαν με τον **καθαρισμό βάσης** (έκδοση `2.3.5+12`, 23/11/2026)· τα **E48/E49** είναι ℹ️ INFO.
> Το **E17** διορθώθηκε με **mirror των 7 indexes** + guard test (23/11/2026)· καμία αλλαγή cloud.
> Τα **L26/E50** διορθώθηκαν με το **gate budgets στη διαγραφή λογαριασμού** (έκδοση `2.3.6+13`, 23/11/2026)· τα **E51–E54** είναι ℹ️ INFO/LOW.
> Τα **E22/E54** διορθώθηκαν ως **καθαρισμός νεκρού κώδικα + κείμενο διαλόγου** (έκδοση `2.3.7+14`, 23/11/2026).
> Το **E56** διορθώθηκε με τη **migration σε `material_ui` 1.11.1** (70 imports + `GlobalMaterialLocalizations.delegates`, χωρίς version bump — 25/11/2026)· `flutter analyze` πλέον **0/0/0**.
> Το **E57** διορθώθηκε με **self-healing ανάγνωση της περιόδου γραφημάτων** (`PeriodPrefs`: επιδιόρθωση CP437/CP1252 + επανεγγραφή, 13 tests — 25/11/2026).
> **Εκτός σειράς (τεχνικό χρέος, χωρίς ορισμένη προτεραιότητα):** **E60** — 🚫 WON'T FIX (27/11/2026, μένει ως έχει) · **E61** — 🚫 WON'T FIX (26/11/2026) · **L23** — 🚫 WON'T FIX / κλειστό (26/11/2026 — read-only έλεγχος: 0 ευρήματα).
> Το **E10** έκλεισε ως **μη εφαρμόσιμο** (η λειτουργία `MessageBubble`/`ChatMessagesList` αφαιρέθηκε από την εφαρμογή — 23/11/2026).
> Τα **E58/E59** προέκυψαν από την ανάλυση του **L18** (25/11/2026) και ✅ διορθώθηκαν στην `2.3.10+17` (λεπτομέρειες παρακάτω· νέο **E60** από τον ίδιο έλεγχο → 🚫 WON'T FIX 27/11/2026).
> **L23** ✅ έκλεισε 26/11/2026 (🚫 WON'T FIX — κρίθηκε υπερβολή): read-only έλεγχος σε **όλα** τα δεδομένα (6 χρήστες, 2.312 κινήσεις, 146 transfer legs, 73 groups — μόνο GET) → **0** σπασμένα/ημιτελή ζεύγη μεταφοράς. Δεν χρειάζεται επισκευή δεδομένων ούτε fail-closed guard. Ισχύει: (α) ✅ deployed rules = repo rules (23/11/2026 — semantic diff 57=57).

## Ευρήματα

| ID | Πρόβλημα | Κωδικός | Κατάσταση | Ημ/νία |
|---|---|---|---|---|
| E1 | Το onboarding ξανατρέχει σε υπάρχοντα λογαριασμό (διπλότυπα) και γράφει λάθος `display_order` | F1 | ✅ FIXED | 2026-11-20 |
| E2 | Αν λείπει το user doc, schema/onboarding διαβάζουν κενό → μπλοκάρει η ροή | F2 | ✅ FIXED | 2026-11-20 |
| E3 | Σφάλμα στο onboarding μπλοκάρει το login | F3 | ✅ FIXED | 2026-11-20 |
| E4 | Resume μετά από kill αφήνει μισοτελειωμένη κατηγορία (92/95 subcategories) | F8 | ✅ FIXED | 2026-11-20 |
| E5 | Offline onboarding σε 2 συσκευές → διπλότυπα (τυχαία doc IDs) | F5 | ✅ FIXED | 2026-11-26 |
| E6 | Soft-deleted λογαριασμός «μπλοκάρει» τον default | F4 | 🚫 WON'T FIX | 2026-11-20 |
| E7 | Διαγραφή όλων των λογαριασμών → 0 ενεργοί λογαριασμοί | — | ✅ FIXED | 2026-11-20 |
| E8 | Restore app data δεν επαναφέρει session (Keystore) | — | ℹ️ INFO | 2026-11-20 |
| E9 | `users.created_at`/`updated_at` ως ISO string στο onboarding fallback (ασυμφωνία με `auth_service` & docs) | F6 | ✅ FIXED | 2026-11-20 |
| E10 | MessageBubble layout παγώνει σε λάθος κατάσταση μετά από cold restart (η θεωρία περί bubble cache καταρρίφθηκε) | — | 🚫 WON'T FIX | 2026-11-23 |
| E11 | Διαγραφή λογαριασμού που μετέχει σε μεταφορά: το άλλο σκέλος μένει ενεργό και τα υπόλοιπα δεν αναιρούνται | — | ✅ FIXED | 2026-11-21 |
| E12 | Budget που δείχνει διαγραμμένο λογαριασμό εμφανίζεται ως «Όλοι» και με `spent=0` | — | ✅ FIXED | 2026-11-21 |
| E13 | `restoreAccountWithBalance` γράφει όλες τις κινήσεις σε **ένα** batch (όριο 500) | — | ✅ FIXED | 2026-11-21 |
| E14 | Επαναφορά μετά τον cleanup 30 ημερών: επιστρέφει ο λογαριασμός χωρίς ιστορικό | — | ✅ FIXED | 2026-11-23 |
| E15 | `MessageService` πρακτικά ανενεργό (1 no-op call site, μετρητής ποτέ τροφοδοτημένος) + νεκρός κώδικας L6 | — | ✅ FIXED | 2026-11-25 |
| E16 | `transaction_edit_sheet` με λογαριασμό που διαγράφηκε → orphan επιλογή στο dropdown | — | ✅ FIXED | 2026-11-21 |
| E17 | `firestore.indexes.json` δεν είναι πλήρες σε σχέση με το deployed (π.χ. `deleted` + `date` range) | — | ✅ FIXED | 2026-11-23 |
| E18 | `deleteTransaction` peer path δεν ελέγχει `deleted` του peer → μη idempotent (μόνο με αλλοιωμένο δεδομένο) | — | ℹ️ INFO | 2026-11-20 |
| E19 | Επαναφορά λογαριασμού ανασταίνει και κινήσεις που διέγραψε ο χρήστης | — | ✅ FIXED | 2026-11-23 |
| E20 | Επαναϋπολογισμός υπολοίπου: λάθος άθροισμα (φίλτρο ημερομηνίας, εκκρεμείς, offline cache) | — | ✅ FIXED | 2026-11-22 |
| E21 | `_getQueryWithCacheFallback` / `_getDocWithCacheFallback` δεν κάνουν fallback | — | ℹ️ INFO | 2026-11-20 |
| E22 | `applyLocalBalanceDelta` + `updateAccountBalance` νεκρές· DESIGN §3.3 ελλιπές | — | ✅ FIXED | 2026-11-23 |
| E23 | `getScheduledTransactions` επιστρέφει 2 γραμμές ανά εκκρεμή μεταφορά | — | ℹ️ INFO | 2026-11-20 |
| E24 | Offline διαγραφή λογαριασμού με ατελή cache αφήνει ενεργές κινήσεις (και peer leg με E11) | — | ✅ FIXED | 2026-11-21 |
| E25 | Επαναφορά εκκρεμούς ζεύγους με παρελθούσα ημερομηνία → εκτελείται αμέσως | — | ℹ️ INFO | 2026-11-20 |
| E26 | Διαγραφή λογαριασμού με κινήσεις μηδενίζει το σύνολο (εξαφανίζει ιστορικό και peer ποσά) | — | ✅ FIXED | 2026-11-21 |
| E27 | Το γράφημα υπολοίπων (`graf_4`) αγνοεί τις εξαιρέσεις λογαριασμών (`excluded_accounts_{uid}`) | — | ✅ FIXED | 2026-11-22 |
| E28 | Οι αναφορές περιόδου (`stats_page`) και tags (`tag_stats_page`) δεν προσφέρουν αρχειοθετημένους λογαριασμούς στο φίλτρο → οι κινήσεις τους αποκλείονται από τις αναφορές | — | ✅ FIXED | 2026-11-22 |
| E29 | Επαναφορά λογαριασμού: το `archived_at` δεν καθαρίζεται → εμφανίζεται και ως ενεργός και ως αρχειοθετημένος | — | ✅ FIXED | 2026-11-23 |
| E30 | Επαναφορά: τα markers `annulled_by_account_deleted` μένουν στα legs → λάθος έλεγχος ακεραιότητας σε επόμενη διαγραφή | — | ✅ FIXED | 2026-11-23 |
| E31 | Ανάγνωση διαγραμμένου λογαριασμού με αυστηρά casts (`as String`, `as num`) → εξαίρεση σε legacy docs | — | ✅ FIXED | 2026-11-23 |
| E32 | Φραγή «τελευταίος ενεργός» μετράει και τον **αρχειοθετημένο** στόχο → αδικαιολόγητη φραγή | — | ✅ FIXED | 2026-11-23 |
| E33 | Ακύρωση/αποτυχία του διαλόγου επαναφοράς έκλεινε και τον διάλογο δημιουργίας λογαριασμού | — | ✅ FIXED | 2026-11-23 |
| E34 | `DatabaseCleanupService`: batch reused μετά το `commit()` → σε >500 εγγραφές καθαρίζονται μόνο οι πρώτες 500 | — | ✅ FIXED | 2026-11-23 |
| E35 | Chunked διαγραφή λογαριασμού (>499 writes) δεν εφαρμόζει το delta του ίδιου λογαριασμού | — | ℹ️ INFO | 2026-11-23 |
| E36 | Offline: `findDeletedAccountByName` μπορεί να επιστρέψει κενό cache → παράκαμψη του διαλόγου επαναφοράς | — | ℹ️ INFO | 2026-11-23 |
| E37 | Καθαρισμός υποκατηγοριών: διάβαζε **top-level** `subcategories` (δεν υπάρχει) αντί `categories/{id}/subcategories` → 0 διαγραφές | — | ✅ FIXED | 2026-11-23 |
| E38 | Hard delete κατηγορίας χωρίς cascade → ορφανές υποκατηγορίες στο Firestore | — | ✅ FIXED | 2026-11-23 |
| E39 | Soft-deleted υπενθυμίσεις/budgets δεν καθαρίζονταν ποτέ (`where deleted == false`) | — | ✅ FIXED | 2026-11-23 |
| E40 | Δεξαμενή Πετρελαίου: `commit()` μέσα στον βρόχο + δεύτερο `commit()` → `StateError`, το `settings/oil_tank` δεν διαγραφόταν | — | ✅ FIXED | 2026-11-23 |
| E41 | Προεπισκόπηση: positional indexing σε conditional `Future.wait` → λάθος πλήθη όταν έλειπε μεσαία επιλογή | — | ✅ FIXED | 2026-11-23 |
| E42 | Ο διάλογος επιβεβαίωσης έδειχνε **παλιά** πλήθη αν ο χρήστης άλλαζε slider μετά την προεπισκόπηση | — | ✅ FIXED | 2026-11-23 |
| E43 | Χωρίς offline gate: `Source.server` offline → catch → «επιτυχία» με 0 διαγραφές | — | ✅ FIXED | 2026-11-23 |
| E44 | Σφάλματα ανά εργασία καταπίνονταν → `success: true` ακόμη και με μερική/μηδενική διαγραφή | — | ✅ FIXED | 2026-11-23 |
| E45 | Χωρίς `PopScope`/κλείδωμα επιλογών κατά την εκτέλεση → αλλαγή slider ή έξοδος ενώ τρέχει | — | ✅ FIXED | 2026-11-23 |
| E46 | `_parseTimestamp` καθαρισμού δεν χειριζόταν `int` (millis) / `DateTime` σε αντίθεση με τα models | — | ✅ FIXED | 2026-11-23 |
| E47 | Δύο sliders «Παλαιότητα» (κατηγορίες/υποκατηγορίες) έγραφαν την **ίδια** μεταβλητή → σύγχυση | — | ✅ FIXED | 2026-11-23 |
| E48 | Hard delete κατηγορίας: το `ScheduledTransactionsService` δείχνει «Άγνωστη Κατηγορία/Υποκατηγορία» | — | ℹ️ INFO | 2026-11-23 |
| E49 | Καθαρισμός mid-run χωρίς σύνδεση: με persistence ON τα writes μπαίνουν σε **ουρά** (όχι σφάλμα) | — | ℹ️ INFO | 2026-11-23 |
| E50 | Καμία επαναξιολόγηση μετά το φρέσκο preflight → σιωπηλή διαγραφή με νέα δεδομένα | — | ✅ FIXED | 2026-11-23 |
| E51 | Ανενεργά budgets αόρατα σε όλη την εφαρμογή (query `is_active=true`) | — | ℹ️ INFO | 2026-11-23 |
| E52 | Legacy budgets χωρίς `is_active`/`deleted` αόρατα (ίδια ρίζα με E51) | — | ℹ️ INFO | 2026-11-23 |
| E53 | `BudgetModel.fromFirestore`: `amount as num` / `user_id as String` → legacy doc ρίχνει **όλο** τον listener | — | ℹ️ LOW | 2026-11-23 |
| E54 | Διάλογος αρχειοθέτησης: «Οι **0** κινήσεις … διατηρούνται» όταν δεν υπάρχουν κινήσεις | — | ✅ FIXED | 2026-11-23 |
| E55 | Windows artifact `assets/icons/subcategories/expense/desktop.ini` είναι **tracked** στο git (δεν ανήκει στο repo) | — | ✅ FIXED | 2026-11-26 |
| E56 | 72 `info` deprecations: `package:flutter/material.dart` → Material ως ξεχωριστό πακέτο (`material_ui`) | — | ✅ FIXED | 2026-11-25 |
| E57 | Χαλασμένη τιμή περιόδου γραφήματος στο SharedPreferences (`╬£╬«╬╜╬▒╧é` αντί `Μήνας` — UTF-8 bytes ως CP437) | — | ✅ FIXED | 2026-11-25 |
| E58 | `ThemeProvider.initialize()` / `NotificationsService().initialize()` τρέχουν **έξω** από το `try` της εκκίνησης → αποτυχία = uncaught exception χωρίς οθόνη σφάλματος | — | ✅ FIXED | 2026-11-25 |
| E59 | Μετά τη διόρθωση του L18 το `Phoenix` (`main.dart`, πριν την αφαίρεση) και η εξάρτηση `flutter_phoenix` δεν είχαν καμία χρήση (νεκρός κώδικας) | — | ✅ FIXED | 2026-11-25 |
| E60 | `DebugConfig._debug = false` σταθερό → `DebugConfig.print/startup` δεν τυπώνουν τίποτα, σε κανένα build (και τα logs του L18 hardening) | — | 🚫 WON'T FIX | 2026-11-27 |
| E61 | Αφαιρέθηκε το `MessageService` χωρίς αντικαταστάτη· η αρχική ιδέα «offline → θα συγχρονιστεί» και το κεντρικό μήνυμα συγχρονισμού δεν υλοποιήθηκαν ποτέ | — | 🚫 WON'T FIX | 2026-11-26 |
| E62 | `DESIGN.md` §5.5: «186 άμεσα SnackBar σε 28 αρχεία» έναντι μέτρησης 25/11/2026 | — | ✅ FIXED | 2026-11-25 |
| E63 | Διπλή κατηγορία «Μεταφορά» από 2 συσκευές: `_getOrCreateTransferCategory` έγραφε τυχαίο uuid | F5 | ✅ FIXED | 2026-11-26 |
| E64 | `createUserDocumentIfNeeded` τρέχει πριν το E5 gate: offline `set` + poll ~7.5s πριν την είσοδο | F5 | ✅ FIXED | 2026-11-26 |
| E65 | AppStart offline + κενό Firestore cache: το `BiometricSettingsService.load` πετάει `unavailable` → `StartupErrorView` (fail-closed) | — | ✅ FIXED | 2026-11-26 |
| E66 | L11: 89 άμεσα `SnackBar(` σε 28 αρχεία + raw τεχνικά σφάλματα σε UI + διπλές ανακοινώσεις + ασυνεπής inline validation | — | ✅ FIXED | 2026-11-27 |
| E67 | L37: `ColorsUI.getAccessibleTextColor` επιλέγει text token με threshold 0.5 χωρίς εγγύηση 4.5:1 (2 call sites στα stats) | — | ✅ FIXED | 2026-11-27 |
| E68 | `accounts_page._buildErrorState`: εμφανίζει αυτούσιο το `AccountsProvider.error` σε `Semantics.label` και `Text` | — | ✅ FIXED | 2026-11-27 |
| E69 | `change_password_page`: το γενικό `catch` εμφανίζει `'Σφάλμα: $e'` αυτούσιο σε page-level error | — | ✅ FIXED | 2026-11-27 |
| E70 | `options_page`: 4 σημεία γράφουν raw `e`/`stackTrace` σε `_errorMessage`/`_error` που εμφανίζονται αυτούσια στην οθόνη | — | ✅ FIXED | 2026-11-27 |
| E71 | `oil_page`: 2 σημεία γράφουν raw `e` σε `_errorMessage` που εμφανίζεται αυτούσιο στην οθόνη | — | ✅ FIXED | 2026-11-27 |
| E72 | `database_cleanup_page`: 3 κλήσεις `_showError('... $e')` περνούν raw `e` σε snackbar | — | ✅ FIXED | 2026-11-27 |
| E73 | `user_details_option`: 2 σημεία γράφουν raw `e` σε `_errorMessage` που εμφανίζεται αυτούσιο στην οθόνη | — | ✅ FIXED | 2026-11-27 |
| E74 | `app_start.dart`: το γενικό `catch` θέτει raw `e.toString()` ως `_error` → εμφανίζεται ως `message` και ανακοινώνεται | — | ✅ FIXED | 2026-11-27 |
| E75 | `delete_account_page`: raw `$e`/`e.code` σε `Text` και announcements του διαλόγου αποτυχίας | — | ✅ FIXED | 2026-11-27 |
| E76 | `change_password_page._mapAuthError`: το default επιστρέφει το τεχνικό `e.code` στον χρήστη | — | ✅ FIXED | 2026-11-27 |
| E77 | L11 regression: `UserMessageException` δεν πετιέται πουθενά → τα ειδικά μηνύματα E65/αλλαγής κωδικού γίνονται generic | — | ✅ FIXED | 2026-11-27 |
| E78 | `home_page`: `AppMessenger.info(..., actionLabel: 'ΟΚ')` → `persist` από `hasAction`· μένει μόνιμα και μπλοκάρει τα επόμενα | — | ✅ FIXED | 2026-11-27 |
| E79 | Providers αποθηκεύουν raw `e.toString()` στο `error` → σταθερό ελληνικό μήνυμα | — | ✅ FIXED | 2026-11-27 |
| E80 | Raw σφάλματα σε UI sinks: unit_converter, transactions_show, scheduled, stats4, transaction_entry, categories, tags_management, tag_selector, login_page, auth_service | — | ✅ FIXED | 2026-11-27 |
| E81 | Inline validation ελλιπής: edit_category, current_level (snackbar πίσω από dialog), tags (μόνο announce), notification_edit (καμία αλλαγή) | — | ✅ FIXED | 2026-11-27 |
| E82 | Guard D10 ανά γραμμή → δεν πιάνει raw μέσω μεταβλητής (`_error = e.toString(); Text(_error)`) | — | ✅ FIXED | 2026-11-27 |
| E83 | Device test L11 άκυρο: η συσκευή είχε `2.3.13+20` (πριν το L11)· δεν υπάρχει build `2.3.14+21` | — | ✅ FIXED | 2026-11-27 |
| E84 | Docs overstate: E66 FIXED/«καμία εκκρεμότητα», «raw μόνο σε logs», κεφ. 47 «Χωρίς commit» + άκυρο device test | — | ✅ FIXED | 2026-11-27 |
| E85 | E67 follow-ups: (α) το `fg` των καρτών «Περίληψη Επιλογών» δεν φτάνει σε ορατό στοιχείο (όλα τα παιδιά ορίζουν χρώμα), (β) ημιδιαφανές `bg` αξιολογείται ως αδιαφανές | — | 🚫 WON'T FIX | 2026-11-27 |
| E86 | SEC-005: η διαγραφή λογαριασμού άφηνε **όλα** τα δεδομένα κάτω από `users/{uid}` (12 συλλογές) και κάθε μερική αποτυχία απαιτούσε νέο login | — | ✅ FIXED | 2026-11-27 |
| E87 | Μετά το βιομετρικό η Αρχική ζωγραφίζει για ένα καρέ κενή διάταξη γραφημάτων (μόνο το κουμπί «Επεξεργασία Διάταξης») και μετά ξαναχτίζεται | — | ✅ FIXED | 2026-11-28 |
| E88 | Κατά την προσθήκη του `graf_7` η σειρά το βάζει πριν από το `graf_6`, αλλά η ορατότητα συμπληρώνεται στο τέλος → μετατοπισμένα κρυφά/ορατά γραφήματα, μόνιμα | — | ✅ FIXED | 2026-11-28 |
| E89 | Στον editor, αν η αποθηκευμένη ορατότητα είναι μικρότερη από τη σειρά → πιθανό `RangeError`· λείπον γράφημα εμφανίζεται πρώτο λόγω `indexOf` = -1 | — | ✅ FIXED | 2026-11-28 |
| SEC-005b | Αν αποτύχει το `user.delete()` μετά το root delete, δεν μένει marker → νέο login δημιουργεί άδειο user doc (χωρίς resume) | — | ✅ FIXED | 2026-11-28 |
| SEC-005c | Marker με timeout που δεν ακυρώνει το write → «Αποτυχία» που μπορεί να κλειδώσει αργότερα | — | ✅ FIXED | 2026-11-28 |
| SEC-006a | Δεύτερη συσκευή γράφει μετά τη διαγραφή (cache-first, κανένας listener) | — | ✅ FIXED | 2026-11-28 |
| SEC-006b | Rules χωρίς parent/marker guard → orphan writes δεκτά | — | ✅ FIXED | 2026-11-28 |
| E90 | Κενός κωδικός κλείνει τον διάλογο· `trim()` αλλοιώνει κωδικούς | — | ✅ FIXED | 2026-11-28 |
| E91 | Σφάλμα εκτός ορατού χώρου· νεκρός κλάδος `mo < 1` | — | ✅ FIXED | 2026-11-28 |
| E92 | Καμία behavior test για τους δύο διαλόγους | — | ✅ FIXED | 2026-11-28 |
| E93 | `trim()` στον κωδικό σε login/change — έσπαγε κωδικούς με κενά | `password_change_policy.dart` (νέο) | ✅ FIXED | 2026-11-28 |
| E94 | Η Αρχική δείχνει παλιά διάταξη γραφημάτων μετά από αλλαγή καρτέλας — το `PageView` καταστρέφει τη σελίδα και το `!_layoutReady` μπλοκάρει νέα ανάγνωση | — | ✅ FIXED | 2026-11-28 |
| E95 | Ο guard απενεργοποιείται μετά από αποσύνδεση — δεν καλείται `detach()`, ο listener πεθαίνει με permission-denied αλλά το `_subscription` μένει γεμάτο | — | ✅ FIXED | 2026-11-28 |
| E96 | Ψευδές «διαγράφηκε σε άλλη συσκευή» — `attach()` ακόμα και όταν το user doc δεν επιβεβαιώθηκε (`skippedOffline`/`skippedError`) | — | ✅ FIXED | 2026-11-28 |
| E97 | Το μήνυμα «Εκτελέστηκαν N προγραμματισμένες κινήσεις» κλείνει σε 3″ αντί για 5″ — `AppMessenger.info` χωρίς `duration` | — | ✅ FIXED | 2026-11-28 |
| E98 | Στο πρώτο 429 του μετατροπέα χάνεται το μήνυμα ορίου API — το `catch` αντικαθιστά το ειδικό μήνυμα με το γενικό | — | ✅ FIXED | 2026-11-28 |
| E99 | Στο 2ο πάτημα ανανέωσης crypto μέσα στο cooldown 30″ δεν γίνεται τίποτα και δεν εμφανίζεται μήνυμα (σιωπηλό `return`) | — | ✅ FIXED | 2026-11-28 |
| E100 | Ο editor διάταξης μπορεί να αποθηκεύσει προεπιλογές πάνω από την πραγματική διάταξη (πριν/μετά το timeout 2″ ή σε drag/toggle) | — | ✅ FIXED | 2026-11-28 |
| E101 | Η σελίδα Προϋπολογισμών δεν ενημερώνει τα «Spent» όταν αλλάζει μόνο η κατηγορία/υποκατηγορία μιας κίνησης — απαιτείται cold start | `budget_spent_sync_policy.dart` (νέο) | ✅ FIXED | 2026-11-29 |
| P3 | `getBudgetsByPeriodAndAccount` (`budgets_provider.dart:641` στην έκδοση πριν το E101) — 0 σημεία κλήσης | — | ✅ FIXED | 2026-11-29 |
| SEC-007 | Κανόνες χωρίς έλεγχο πεδίων (`firestore.rules`): κάθε συνδεδεμένος γράφει ό,τι θέλει στο δικό του doc | — | ✅ FIXED | 2026-11-29 |
| SEC-008 | Ανοιχτή εγγραφή (`firestore.rules`): κανένας περιορισμός για το ποιος δημιουργεί λογαριασμό | `firestore.rules` — `emailAllowed()` → `true` | 🚫 WITHDRAWN | 2026-12-01 |
| E102 | `updated_at` ως ISO string στο προφίλ (`options_page.dart:1122`) — ασυμφωνία με `auth_service` | — | ✅ FIXED | 2026-11-29 |
| E103 | Σιωπηλή άρνηση: budgets `saveBudgetBatch`/`deleteBudgetBatch` (`budgets_provider.dart:310-312,399-401`) + stats4 «αποθηκεύτηκαν τοπικά» (`stats4_budget_page.dart:650-652,775`) | — | ✅ FIXED | 2026-11-29 |
| E104 | Νεκρός κώδικας: `deleteBudget` (`budgets_provider.dart:322`), `deleteBudgetGroup` (:411), `UserDetailsPage` (`user_details_option.dart:10`) — 0 κλήσεις | — | ✅ FIXED | 2026-11-29 |
| E105 | Καμία επαλήθευση email στην εγγραφή (`auth_service.dart:56-67`) | — | ↪ SEC-010 | 2026-11-29 |
| E106 | Επεξεργασία προϋπολογισμού: το «Ποσό» δεν προ-συμπληρώνεται (κενό) και η αποθήκευση στέλνει **0 budgets + soft-delete** → ο προϋπολογισμός διαγράφεται· η λίστα κατηγοριών εμφανίζεται μόνο με επιλεγμένο φίλτρο (`input_budget_page.dart:1087`) που δεν αρχικοποιείται σε edit mode | `budget_edit_policy.dart` (νέο) | ✅ FIXED | 2026-11-30 |
| E107 | Regression SEC-007: το `update` στο `settings` έχασε το `parentActive()` (`firestore.rules`) — δεύτερη συσκευή μπορεί να γράψει όσο τρέχει διαγραφή λογαριασμού | `firestore.rules` | ✅ FIXED | 2026-11-30 |
| E108 | Regression SEC-007: tombstone `{deleted, updated_at}` σε σκέλος μεταφοράς που λείπει απορρίπτεται (το create απαιτεί `amount`) → αποτυγχάνει όλο το batch διαγραφής μεταφοράς/λογαριασμού | `firestore.rules` | ✅ FIXED | 2026-11-30 |
| E109 | Καμία επαν-ταυτοποίηση στην επιστροφή από background — το βιομετρικό gate τρέχει μόνο στην εκκίνηση | `app_lock_policy.dart`, `session_lock_service.dart`, `lock_gate.dart` (νέα) | ✅ FIXED | 2026-11-30 |
| E110 | Τα γραφήματα/αναλύσεις μετρούν **εκκρεμείς προγραμματισμένες** (`is_scheduled && !is_executed`) που δεν έχουν εκτελεστεί — ο κανόνας ίσχυε μόνο στο υπόλοιπο (E20) | `AccountBalanceRules.isPending`, `TransactionModel`, `getTransactionsForPeriod` | ✅ FIXED | 2026-12-01 |
| P5 | `biometric_remember`: διαβάζεται/αποθηκεύεται αλλά δεν χρησιμοποιείται πουθενά | — | ✅ FIXED | 2026-12-01 |
| E111 | Τα transient μηνύματα του `AppMessenger` (SnackBar) δεν καταγράφονται στο accessibility tree / `uiautomator dump` — σε 12 διαδοχικά dumps του two-device test (AUD-039) δεν εμφανίστηκε ούτε «Η κίνηση διαγράφηκε» ούτε «Η κίνηση έχει ήδη διαγραφεί», ενώ τα δεδομένα/υπόλοιπα ήταν σωστά | — | 🔵 OPEN | 2026-12-06 |
| E112 | Στο `transaction_edit_sheet` το μήνυμα ελέγχου «Παρακαλώ επιλέξτε κατηγορία/υποκατηγορία» εμφανίζεται σε SnackBar του root Scaffold, **πίσω** από το full-height modal sheet → δεν είναι ορατό· το «Αποθήκευση» φαίνεται να μην κάνει τίποτα (Pixel 9 emulator, 2.4.1+41) | `transaction_edit_sheet.dart` | ✅ FIXED | 2026-12-07 |
| E113 | Στην «Ανάλυση Εσόδων Εξόδων» τα checkboxes εμφανίζουν «Χωρίς υποκατηγορία» (φίλτρο AUD-059 για παλιές null κινήσεις) — απόφαση χρήστη: κρύψιμο του checkbox και της γραμμής περίληψης, διατήρηση των παλιών null κινήσεων στις αναφορές | `stats_page.dart` | ✅ FIXED | 2026-12-07 |
| E114 | Στην «Ανάλυση Εσόδων Εξόδων» κατηγορία χωρίς ενεργές υποκατηγορίες (custom ή όλες διαγραμμένες/κρυφές) έχανε σιωπηλά τις παλιές κινήσεις με `subcategory_id = null` — το without-set απαιτούσε τουλάχιστον μία ενεργή υποκατηγορία και το report gate πραγματική επιλεγμένη υποκατηγορία | `subcategory_policy.dart`, `stats_page.dart` | ✅ FIXED | 2026-12-08 |
| E115 | Στην «Σύνολα ανά Μήνα» (stats3) οι σημερινές κινήσεις με ώρα > 00:00 δεν εμφανίζονταν (σύγκριση με τα μεσάνυχτα) και το ΣΥΝΟΛΟ αθροίζει και τον τρέχοντα, μη κλεισμένο μήνα | `stats3_page.dart`, `stats3_policy.dart` (νέο) | ✅ FIXED | 2026-12-08 |
| E116 | «Άμεση Εκτέλεση» με επιλεγμένη μελλοντική ημερομηνία αποθήκευε την κίνηση με τη μελλοντική ημερομηνία, ενώ τα υπόλοιπα ενημερώνονταν αμέσως → διαφορά υπολοίπου και στατιστικών/ημερολογίου | `transaction_entry_details_step.dart` | ✅ FIXED | 2026-12-08 |
| E117 | Στην επεξεργασία κίνησης ο επιλογέας ημερομηνίας φτάνει έως το 2100 → μια εκτελεσμένη κίνηση μπορεί να μετακινηθεί στο μέλλον (Βήμα 2 του E116) | `transaction_edit_sheet.dart` | ✅ FIXED | 2026-12-08 |
| E118 | Οι listeners περιόδων δεν σταματούν ποτέ από τις σελίδες: το `loadPeriod` ανοίγει Firestore listener ανά period key και καμία σελίδα δεν καλεί `stopListeningToPeriod`/`clearPeriodCache` σε dispose/αλλαγή περιόδου· stats3 → ένας ανά έτος, Ημερολόγιο → ένας ανά μήνα (μέχρι logout) | `transactions_provider.dart`, `stats3_page.dart`, `calendar_page.dart` | ✅ FIXED | 2026-12-08 |
| E119 | Μετά το E118, το `isPeriodReady` επιστρέφει true όταν υπάρχει listener + cache + ίδιο range, ακόμη και πριν έρθει το πρώτο snapshot μετά το άνοιγμα περιόδου ή όταν ο listener είναι σε σφάλμα → το Spent του Προϋπολογισμού μπορεί να υπολογιστεί στιγμιαία από παλιό cache | `transactions_provider.dart` | ✅ FIXED | 2026-12-09 |
| E120 | Offline εγγραφές κινήσεων — δεν ελέγχεται η ύπαρξη/ενεργότητα της κατηγορίας/υποκατηγορίας πριν ή κατά τον συγχρονισμό· το Firestore δέχεται την κίνηση ακόμη κι αν η αναφορά έχει διαγραφεί από άλλη συσκευή, χωρίς ενημέρωση του χρήστη. **Ενσωματώνει το AUD-060:** αν βρεθεί ενεργή κίνηση με διαγραμμένη/κρυφή αναφορά, διορθώνεται και δεν χάνεται από τα συνολικά ποσά | `firestore.rules`, νέο offline journal/reconciler, `write_outcome.dart`, έλεγχος/διόρθωση υπαρχουσών αναφορών | ✅ FIXED | 2026-12-09 |
| E121 | stats4 «Στόχος Εξοικονόμησης»: ανάγνωση όλων των κινήσεων απευθείας από Firestore σε κάθε υπολογισμό (χωρίς live ενημέρωση), διπλό φίλτρο εξόδων έναντι budgets, σταθερό ιστορικό χωρίς επιλογή περιόδου, παρονομαστής ημερών χωρίς +1/DST, νέα budgets σε κάθε αποθήκευση χωρίς αντικατάσταση, «τοπικά» με βάση timeout | `stats4_policy.dart` (νέο), `stats4_budget_page.dart`, `transactions_provider.dart`, `budgets_provider.dart` | ✅ FIXED | 2026-12-09 |
| E122 | Ασυμφωνία ονόματος default υποκατηγορίας — το `SubcategoryPolicy.defaultNameForType('expense')` επέστρεφε «Χωρίς Κατηγορία», ενώ τα default του onboarding χρησιμοποιούν «Χωρίς Υποκατηγορία» σε έσοδα και έξοδα | `subcategory_policy.dart`, `categories_provider.dart`, `transaction_edit_sheet.dart`, `transaction_entry_details_step.dart`, `subcategory_policy_test.dart` | ✅ FIXED | 2026-12-09 |
| E123 | «Ανάλυση Εσόδων Εξόδων»: η «Δημιουργία αναφοράς» εκτελούνταν πριν έρθει το πρώτο snapshot της περιόδου ή όσο ο listener ήταν σε σφάλμα → κενή/ελλιπής αναφορά χωρίς ενημέρωση | `stats_page.dart`, `message_policy.dart` | ✅ FIXED | 2026-12-10 |
| E124 | «Ανάλυση Εσόδων Εξόδων»: οι επιλογές δεν καθαρίζονταν live (διαγραμμένη κατηγορία/υποκατηγορία από άλλη συσκευή έμενε επιλεγμένη) και νέα υποκατηγορία σε πλήρως επιλεγμένη κατηγορία έμπαινε ξετσεκαρισμένη | `stats_page.dart` | ✅ FIXED | 2026-12-10 |
| E125 | Η ταξινόμηση της αναφοράς (`StatsReportPolicy.sortRows`) χρησιμοποιεί `String.compareTo` — δεν είναι locale-aware για ελληνικά (τόνοι/τελικό ς) | `stats_report_policy.dart` | ⏳ OPEN | 2026-12-10 |
| E126 | Η ομαδοποίηση της αναφοράς (`StatsReportPolicy.groupRows`) κλειδώνει με το εμφανιζόμενο όνομα → ομώνυμες κατηγορίες ενώνονται σε μία ομάδα | `stats_report_policy.dart` | ⏳ OPEN | 2026-12-10 |
| E127 | Διαφορετικοί ορισμοί «έξοδο» και αθροίσματος: `stats_page`/`tag_stats_page`/`stats3`/γραφήματα/`getTotalExpense` = τύπος κατηγορίας (fallback προσήμου για ορφανές) με net signed sum → `abs()`, ενώ budgets/stats4 = `transactionType` + `abs()` ανά κίνηση και stats2 = κατηγορία εξόδου **και** `amount < 0`. Σε κίνηση με ασυνεπές πρόσημο/τύπο (legacy/REST) τα σύνολα αποκλίνουν (π.χ. −100 €/+20 € → 80 / 100 / 120 €) | `stats_page.dart`, `stats_report_policy.dart`, `stats2_averages_page.dart`, `stats3_page.dart`, `stats4_budget_page.dart`, `budgets_provider.dart`, `transactions_provider.dart`, `firestore.rules` (προαιρετικό guard) | ✅ FIXED (E127 → `MovementSumPolicy`) | 2026-12-14 |
| E128 | Κινήσεις με κατηγορία εκτός ορατού καταλόγου (διαγραμμένη/κρυφή): το SPoT τις αποκλείει από τις `catalogRestricted` επιφάνειες (γραφήματα, stats2/3/4, ημερολόγιο) αντί να τις εμφανίζει σε «ορφανό» στοιχείο — στο demo 2/77 ενεργές. Δεν διορθώθηκε στο E127 (ίδια συμπεριφορά με πριν· δεν χάνονται από τα reports/report totals) | `movement_sum_policy.dart`, `graf_1/2/3`, `stats2/3/4` | ⏳ OPEN (P3) | 2026-12-14 |
| E129 | Επεξεργασία προϋπολογισμού: πληκτρολόγηση ποσού σε υποκατηγορία κατηγορίας με υποκατηγορίες και μηδενικό άθροισμα («Οικιακά», «Έκτακτα»/«Γενικά») έχανε focus/κείμενο με το πρώτο ψηφίο. Το πεδίο της κατηγορίας γινόταν `enabled: false` → αλλαγή `canRequestFocus` → το `FocusNode` ειδοποιούσε → το `_onFocusChange` το εκλάμβανε ως blur → `_commit()` → `onResult` κατηγορίας → `_categoryManual = true` → καθαρισμός/απενεργοποίηση υποκατηγοριών | `custom_currency_field.dart` | ✅ FIXED | 2026-12-16 |
| E130 | Επεξεργασία προϋπολογισμού: το βελάκι σύμπτυξης δεν έκλεινε κατηγορίες με ποσά — η `_seedPrefillAmounts()` (καλείται μέσα στο `build()`) ξανάκανε `_expandedCategories.add(catId)` σε κάθε rebuild όταν υπήρχε ποσό > 0 | `input_budget_page.dart` | ✅ FIXED | 2026-12-16 |
| E131 | Επεξεργασία προϋπολογισμού: η σελίδα άνοιγε με τις κατηγορίες που είχαν ποσά **αναπτυγμένες** (αυτόματο `_expandedCategories.add`) αντί όλες συμπτυγμένες | `input_budget_page.dart` | ✅ FIXED | 2026-12-16 |
| E132 | Web — σύνδεση: το `AccessibilityService.announce` ελέγχει `Platform.isWindows` χωρίς guard `kIsWeb` → στο Web πετά `UnsupportedError` (`Platform._operatingSystem`). Το `login_page._submit` καλεί `announceSuccess` μετά το επιτυχές `signIn` μέσα στο try → το catch δείχνει «Αποτυχία σύνδεσης. Δοκιμάστε ξανά.» και το `announceError` ξαναπετά unhandled | `core/accessibility/accessibility_service.dart` (L36), `presentation/auth/login_page.dart` (L357) | ✅ FIXED | 2026-12-16 |
| E133 | Web — σύνδεση/AppStart: το `FirebaseFirestore.setLoggingEnabled(DebugConfig.isDebug)` στο `main.dart` καλεί το singleton platform χωρίς settings → δημιουργεί default Firestore instance (`getFirestore()`). Μετά το πρώτο `collection()` του `ensureUserDocument` καλεί `initializeFirestore` με τα settings του AUD-014 → `failed-precondition: initializeFirestore() has already been called with different options` → «Αποτυχία σύνδεσης» / «Αποτυχία φόρτωσης στοιχείων» | `main.dart` (L278–280) | ✅ FIXED | 2026-12-16 |
| E134 | AUD-047: το «Κατάλαβα» στο banner αδειάζει το `rejected` notifier και ο listener της σελίδας Κινήσεων καλεί άσκοπα `_loadTransactions()` (spinner), παρόλο που το clear δεν αλλάζει δεδομένα server | `transactions_show_page.dart` (L135-141) | ✅ FIXED | 2026-12-16 |
| E135 | stats4 → Προϋπολογισμοί: το stats4 γράφει επιπλέον budget `budget_type: 'total'` με ίδιο όνομα/ημερομηνίες/λογαριασμό με τις κατηγορίες (`stats4_budget_page.dart:946`), ενώ ο διάλογος υπόσχεται μόνο κατηγορίες/υποκατηγορίες (`:784-800`). Η `budget_page.dart:750` φιλτράρει μόνο τα `subcategory` και η ομαδοποίηση (`:100-113`) βάζει το `total` στην ίδια ομάδα → γραμμή με κενό όνομα κατηγορίας (τελευταία, `categoryId == null` → σειρά `999999`, `:844-851`), ενώ «Πορεία/Σύνολο» (`:853-857`, `:1545-1600`) αθροίζουν και το `total`: Σύνολο ≈ διπλό, Πορεία = spent κατηγοριών + όλα τα έξοδα περιόδου (`budget_model.dart:195-207`, `budgets_provider.dart:258-266`). Το `total` διατηρείται και στην επεξεργασία ομάδας (`budget_edit_policy.dart:77`, `:1063` DESIGN) και μετράει στο `AccountBudgetUsage`. Διόρθωση αρχικής διαπίστωσης: το `AccountBudgetUsage.count` μετρά μόνο docs με `account_id == λογαριασμό`, ενώ το `total` του stats4 έχει `accountId: null` → δεν επηρεάζεται. Follow-up 17/12/2026: εξαίρεση legacy `total` και από `BudgetEditPolicy.buildPlan`/`carryPreservedToGroup` (άθικτο) | `stats4_budget_page.dart`, `budget_page.dart`, `budget_model.dart`, `budget_edit_policy.dart` | ✅ FIXED | 2026-12-16 |
| E136 | Επεξεργασία προϋπολογισμού — preserved budgets με παλιά πεδία: το `BudgetEditPolicy.buildPlan` βάζει σε `preservedUuids` (χωρίς rows/χωρίς update) `total`, ανενεργές και κατηγορίες/υποκατηγορίες εκτός λίστας (`budget_edit_policy.dart:151-180`, `:226-242`), ενώ το `_saveBudget` γράφει μόνο τα `plan.rows` με το νέο όνομα/λογαριασμό/ημερομηνίες (`input_budget_page.dart:678-747`, πεδία επεξεργάσιμα `:975-1098`). Αν αλλάξει όνομα/λογαριασμός/ημερομηνίες: το `total` μένει σε ξεχωριστή ομάδα με κενό όνομα κατηγορίας (ή με παλιό ποσό αν αλλάξουν μόνο ποσά), off-list κατηγορίες/υποκατηγορίες μένουν σε άλλη ομάδα και μια preserved υποκατηγορία χάνει τον γονέα της → E137 cleanup. Η μετακίνηση (`_moveGroupedBudget`, `updateBudgetDates` σε όλη την ομάδα, `budget_page.dart:529-556`) δεν έχει το πρόβλημα | `budget_edit_policy.dart`, `input_budget_page.dart`, `budget_page.dart` | ✅ FIXED | 2026-12-16 |
| E137 | Αυτόματος καθαρισμός «ορφανών» υποκατηγοριών: `_cleanupOrphanedSubcategoryBudgets` (`budgets_provider.dart:137-145`, `:167-201`) τρέχει ένα microtask στο πρώτο snapshot που έχει υποκατηγορίες, χωρίς έλεγχο `metadata.isFromCache == false`/πληρότητας και χωρίς επιβεβαίωση χρήστη, και κάνει soft delete (`deleteBudgetBatch`, `deleted: true`, `:483-505`) σε όποια υποκατηγορία δεν βρει ενεργό γονέα με ίδιο όνομα/λογαριασμό/`categoryId`/ημερομηνίες. Με μερική cache (ή μετά από E136) σβήνει σιωπηλά έγκυρη υποκατηγορία· offline το write μπαίνει στην ουρά και συγχρονίζεται. Παραβιάζει τον κανόνα «καμία διαγραφή χωρίς ρητή εντολή». Τα `total` δεν αγγίζονται (φίλτρο μόνο `isSubcategoryBudget`) | `budgets_provider.dart` | ✅ FIXED | 2026-12-16 |
| E138 | «Χρησιμοποιημένο» ποσό στο `input_budget_page`: το `_getTotalUsed()` (`:401-410`) αθροίζει και `_categoryAmounts` και `_subcategoryAmounts`, ενώ ο handler υποκατηγορίας γράφει στο `_categoryAmounts[catId]` το άθροισμα των υποκατηγοριών (`:1497-1506`) → διπλομέτρηση κάθε κατηγορίας με ποσά υποκατηγοριών (και σε prefill υπαρχόντων budgets). Ίδιο λάθος στο `totalBudget` του pie (`:456-463`) → `remaining = totalIncome - totalBudget` (`:504`) μικραίνει ή εξαφανίζεται. Ψευδές «Υπέρβαση Συνολικού Ποσού Εσόδων Περιόδου» (`:418-421`, `:1233-1247`), ενώ το `_saveBudget` δεν ελέγχει `_errorMessage` (`:653-747`) — warning μόνο ενημερωτικό. Υπάρχει από το αρχικό commit `cd4f722` | `input_budget_page.dart` | ✅ FIXED | 2026-12-16 |
| E139 | Μη ειλικρινής έκβαση εγγραφών budget: στο `_commitBudgetBatch` (`budgets_provider.dart:282-316`) το timeout 3″ επιστρέφει κανονικά → η φόρμα κάνει `Navigator.pop(true)` χωρίς μήνυμα (`input_budget_page.dart:743-750`, caller `budget_page.dart:246-248`), ενώ το stats4 δείχνει «τοπικά» μόνο αν ήταν ήδη `isConfirmedOffline` πριν την αποθήκευση (`stats4_budget_page.dart:892,984-988`) — σε αργό online timeout λέει ψευδώς «δημιουργήθηκαν». Late `permission-denied` μετά το timeout δείχνει μόνο banner (`budgets_provider.dart:290-296`, `:319-327`). Το `updateBudgetDates` (`:538-551`) πιάνει **κάθε** σφάλμα μαζί και με `permission-denied`, χωρίς `_reportWriteDenied`/rethrow → UI λέει «μετακινήθηκε» (`budget_page.dart:559-562`) ενώ η εγγραφή μπορεί να απορριφθεί (το E103 δεν το κάλυψε). Στο Web το cache είναι memory-only (`main.dart:248-256`, `firestore_cache_policy.dart:31`) και δεν υπάρχει budget journal/προειδοποίηση σαν AUD-047 (`write_outcome.dart`, `transaction_entry_details_step.dart:1102-1115`) → queued budget χάνεται σιωπηλά με reload. Νέα tests write path στο `budgets_provider_test.dart` (E139 follow-up: mixed save+delete batch) | `budgets_provider.dart`, `input_budget_page.dart`, `stats4_budget_page.dart`, `budget_page.dart` | ✅ FIXED | 2026-12-16 |
| E140 | DST — μη αριθμητική ημερολογίου: `endDate.add(const Duration(days: 1))` στο `budget_model.dart:198` (`matchesTransaction`) και `transactions_provider.dart:316` (Firestore query `date < endExclusive`). Σε ημέρα αλλαγής ώρας (π.χ. Κυρ. 25/10/2026, 25 ώρες) το `+24h` δίνει 23:00 της ίδιας ημέρας → αποκόπτονται κινήσεις 23:00–24:00 (και σε 23ωρη ημέρα συμπεριλαμβάνει 1 ώρα της επόμενης). Ίδιο μοτίβο και στο `transactions_show_page.dart:174-178` (`endExclusive`). Follow-up 17/12/2026: `CalendarDatePolicy.addDays` και στο stats4 `_getBudgetDateRange` (6/29/364 ημέρες· custom `dateOnly`). Αφορά κοινό κώδικα ημερομηνιών, όχι μόνο budgets | `budget_model.dart`, `transactions_provider.dart`, `transactions_show_page.dart`, `stats4_budget_page.dart` | ✅ FIXED | 2026-12-16 |
| E141 | «Εβδομάδα» στη φόρμα προϋπολογισμού: `input_budget_page.dart:1019-1023` υπολογίζει `monday = now.subtract(Duration(days: now.weekday - 1))` → κρατά την τρέχουσα **ώρα**, και `_endDate = monday.add(Duration(days: 6))` κρατά επίσης ώρα. Το query/φίλτρο περιόδου ξεκινά από τη Δευτέρα στην τρέχουσα ώρα → το «Έσοδα περιόδου» (`:1118`, `_calculateIncomeForPeriodFromProvider` `:377-395`) χάνει κινήσεις της Δευτέρας πριν την τρέχουσα ώρα. Στη βάση γράφεται μόνο η ημερομηνία (`budget_model.dart:130-131`) → μετά το reload το budget πιάνει όλη τη Δευτέρα, ενώ η φόρμα έδειχνε λάθος έσοδα. Το `add(days: 6)` έχει και θέμα DST (E140) | `input_budget_page.dart` | ✅ FIXED | 2026-12-16 |
| E142 | Dark mode — hardcoded χρώματα στη φόρμα budget: το κείμενο του legend `Colors.black.withValues(alpha: 0.85)` (`input_budget_page.dart:557`) κάθεται σε κάρτα `context.cSurface` (`:1152`) που στο dark είναι `surfaceDark = 0xFF2B2930` (`ui_tokens.dart:63,186-187`) → σκούρο σε σκούρο (μη αναγνώσιμο). Το «Άκυρο» έχει `backgroundColor: Colors.white`, `foregroundColor: Colors.black` (`:1562-1563`) → λευκό κουμπί στο dark. Το βελάκι `Colors.grey[700]` (`:1338`) σε σκοτεινή επιφάνεια → χαμηλή αντίθεση. Ο κώδικας επιβεβαιώνει σκοτεινό φόντο· χρειάζεται οπτικός έλεγχος μετά τη διόρθωση (και έλεγχος γειτονικών `green[700]`/`blue[800]`/`black` overlays) | `input_budget_page.dart` | ✅ FIXED | 2026-12-16 |
| E143 | Απομεινάρι debug prints «ΑΦΑΙΡΕΣΕ ΜΕΤΑ» στη μετακίνηση (`budget_page.dart:538-550`): τυπώνει `uuid`, `categoryId`, `subcategoryId`, `amount` για `visible` και `all` budgets. Είναι πίσω από `DebugConfig.print` με `_debug = false` (`debug_config.dart:6,13-16`), όχι `kDebugMode` — προς το παρόν αδρανές, αλλά με ενεργοποίηση του flag βγαίνουν ποσά/UUID και σε release | `budget_page.dart` | ✅ FIXED | 2026-12-16 |
| E144 | Hardcoded χρώματα στο `lib/presentation` (313 εμφανίσεις `Colors.*`/`Color(0x…)`): ασυνεπές contrast/light-dark και σημασιολογία εκτός tokens (semantic accents, pie/chip/calendar labels, gradients/avatars/foregrounds, error/warning/danger mappings, row tints) | `ui_tokens.dart`, `lib/presentation/**` (26 αρχεία) | ✅ FIXED | 2026-12-17 |
| E145 | Back arrow «Μέσοι Όροι Κατανάλωσης» (stats2): το `AppBar` του `_buildAppBar` είχε φόντο `getPrimary` χωρίς `foregroundColor`/`iconTheme`, άρα το `leading` κληρονομούσε `textPrimary` αντί `onPrimary` (λάθος contrast light/dark) | `stats2_averages_page.dart` (`_buildAppBar`) | ✅ FIXED | 2026-12-17 |
| E146 | Ψευδές προσωρινό offline banner (~2s) στα «Στατιστικά από Tags» και «Στόχος Εξοικονόμησης»: οι διαδρομές δημιουργούσαν νέο `ConnectivityService()` (ξεκινά `_isOnline=false`) αντί του global instance του startup | `options_page.dart` (`.value(context.read<ConnectivityService>())`) | ✅ FIXED | 2026-12-17 |
| E147 | Hardcoded χρώματα/τοπικοί υπολογισμοί contrast εκτός `presentation` (follow-up E144): `OfflineAppBarChip`, `TagSelectorWidget._contrastColor`, `MessagePolicy.foregroundFor`, startup fallback `ErrorApp`/`StartupErrorView` | `offline_appbar_chip.dart`, `tag_selector_widget.dart`, `message_policy.dart`, `startup_error_view.dart`, `main.dart` | ✅ FIXED | 2026-12-18 |
| E148 | Στατιστικά → «Στόχος Εξοικονόμησης» (stats4): αίτημα χρήστη να επιλέγει λογαριασμούς, κατηγορίες και υποκατηγορίες που θα εξαιρούνται και από τον μέσο όρο και από την πρόταση εξοικονόμησης (π.χ. μη ελαστικά κόστη όπως ενοίκιο), με checkboxes όπως στη `stats_page` πριν από τους υπολογισμούς. Συμφωνημένο: τσεκαρισμένο = συμμετέχει στον υπολογισμό· αρχικά όλα επιλεγμένα· υποχρεωτικά ≥1 λογαριασμός και ≥1 κατηγορία/υποκατηγορία. Το φιλτράρισμα γίνεται πριν από `firstExpense`/`resolveWindow` (`MovementSumPolicy.optionsFor(MovementSurface.stats4, ...)`, `AccountsProvider` με ενεργούς + αρχειοθετημένους) και επηρεάζει Μ.Ο., πρόταση, εμφάνιση, αποθήκευση και εξαγωγές· snapshot επιλογών στο `_CalcInput.signature`, ακύρωση ορατών/εκκρεμών αποτελεσμάτων σε αλλαγή επιλογής, live επανυπολογισμός. Υλοποιήθηκε (18/12/2026, `2.4.17+57`) — βλ. `oldsessions/121-e148-stats4-exclusions.md` | `report_selection.dart`, `stats4_budget_page.dart`, `stats4_policy.dart`, `stats_page.dart`, `options_page.dart`, `report_selection_test.dart`, `stats4_budget_page_test.dart`, `stats4_policy_test.dart` | ✅ FIXED | 2026-12-18 |

> **E135 ✅ FIXED (16/12/2026, P2):** επιβεβαιώθηκε read-only. Το stats4 (`stats4_budget_page.dart:920-968`) δημιουργεί `total` + `category` + `subcategory` budgets με ίδιο `name: Stats4Policy.budgetName` («Εξοικονόμηση Περιόδου»), `accountId: null` και ίδιες ημερομηνίες. Στη σελίδα Προϋπολογισμών το `total` δεν έχει ειδική μεταχείριση: μπαίνει στην ίδια ομάδα με τις κατηγορίες ως γραμμή με `categoryName: ''` (και `categoryId == null` → `order` 999999, τελευταία) και αθροίζεται στο «Πορεία/Σύνολο» της ομάδας — `Σύνολο = Σ(ποσά κατηγοριών) + totalSuggested` (≈2×) και `Πορεία = Σ(spent κατηγοριών) + spent(total)` (το `total` ταιριάζει με κάθε έξοδο περιόδου, `budget_model.dart:203`). Διόρθωση αρχικής διαπίστωσης: το `AccountBudgetUsage.count` μετρά μόνο docs με `account_id == λογαριασμό`, ενώ το `total` του stats4 έχει `accountId: null` → δεν επηρεάζεται. Το `total` επιβιώνει και από την επεξεργασία της ομάδας (`BudgetEditPolicy` το αγνοεί, `budget_edit_policy_test.dart:238-254`, `DESIGN.md` §8.9). Δεν υπάρχει test ομαδοποίησης/άθροισης. **Επιλογές:** Α) να μη δημιουργείται `total` (αφαίρεση `:946`) · Β) φιλτράρισμα `isTotalBudget` από ομάδα/άθροισμα/usage (+ καθαρισμός ήδη υπαρχόντων με OK χρήστη) · Γ) σωστή ξεχωριστή κάρτα total. Πρόταση: **Α+Β** (ή **Γ** αν το total είναι επιθυμητό προϊοντικά) — υλοποιήθηκε στα `2.4.15+55`/`2.4.16+56` (καμία δημιουργία total, απόκρυψη/φιλτράρισμα, ρητός καθαρισμός· **follow-up 17/12/2026:** το legacy `total` εξαιρείται και από `BudgetEditPolicy.buildPlan`/`carryPreservedToGroup` — δεν μπαίνει σε preserved/carried/deletes).

> **E136 ✅ FIXED (16/12/2026, P2):** επιβεβαιώθηκε read-only. Το edit αφορά την ομάδα (`budget_page.dart:205-217`), αλλά το `buildPlan` διατηρεί τα μη αναπαραστάσιμα μέλη χωρίς να τα γράφει (`budget_edit_policy.dart:151-180,226-242`) και το `_saveBudget` εφαρμόζει νέο όνομα/λογαριασμό/ημερομηνίες μόνο στα rows (`input_budget_page.dart:678-747`). **Προτεινόμενη σωστή διόρθωση:** τα preserved μέλη της ομάδας να **μεταφέρονται** στο νέο κλειδί ομάδας στο ίδιο batch — ίδιο uuid, ίδιο `amount`/`budgetType`/`categoryId`/`subcategoryId`/`createdAt`, νέο `name`/`accountId`/`startDate`/`endDate`/`periodType` + `updated_at`. (1) `BudgetEditPlan` να επιστρέφει και `carried`/`preserved` rows (ή η `buildPlan` να δέχεται το νέο identity) — προσοχή: το `BudgetModel.copyWith` δεν μπορεί να μηδενίσει `name`/`accountId` (`?? this.x`, `budget_model.dart:169-177`) → χρειάζεται ρητός builder ή nullable-sentinel. (2) Το `_saveBudget` προσθέτει τα carried στο `toSave` (χωρίς `createUuids`), ποτέ σε `deleteUuids` — καλύπτει `total`, off-list κατηγορίες/υποκατηγορίες και ανενεργές που ανήκουν στην ομάδα. (3) Tests στο `budget_edit_policy_test`: αλλαγή ονόματος/λογαριασμού/ημερομηνιών με preserved `total`/off-list → ίδιο uuid, νέα πεδία ομάδας, ίδιο ποσό, κανένα delete· χωρίς αλλαγή identity → αμετάβλητα. Εναλλακτική (όχι προτεινόμενη): φραγή αλλαγής identity όταν υπάρχουν preserved. Η μετακίνηση παραμένει σωστή (ενημερώνει όλη την ομάδα, `budgets_provider.dart:514-534`) όσο το snapshot είναι πλήρες.

> **E137 ✅ FIXED (16/12/2026, P1):** επιβεβαιώθηκε read-only. Ο listener τρέχει `_cleanupOrphanedSubcategoryBudgets` με το πρώτο snapshot που περιέχει υποκατηγορίες (`budgets_provider.dart:137-145`), χωρίς να περιμένει server-confirmed πληρότητα (`metadata.isFromCache == false`) και χωρίς επιβεβαίωση· ο έλεγχος γονέα είναι τοπικός (`:178-192`) και η διαγραφή απευθείας `deleteBudgetBatch` soft delete (`:483-505`). Offline ή σε μερική cache → σιωπηλή απώλεια έγκυρης υποκατηγορίας (το queued write συγχρονίζεται χωρίς test ύπαρξης γονέα στον server). **Προτεινόμενη σωστή διόρθωση:** αφαίρεση του αυτόματου cleanup από τον listener (`_orphanCleanupDone` + `_cleanupOrphanedSubcategoryBudgets` — καμία αυτόματη εγγραφή σε snapshot). Τα ορφανά δεν σβήνονται σιωπηλά· αν χρειάζεται καθαρισμός, μόνο με **ρητή ενέργεια χρήστη** (προεπισκόπηση + επιβεβαίωση σε υπάρχουσα σελίδα συντήρησης), με server read (`Source.server`) και έλεγχο αναφορών πριν τη διαγραφή. Ελάχιστο ασφαλές βήμα: απενεργοποίηση της κλήσης `deleteBudgetBatch` από `_onBudgetsChanged` και διατήρηση των ορφανών (χωρίς εμφάνιση/χωρίς αυτόματη απώλεια). Tests: snapshot με υποκατηγορία χωρίς γονέα (και cache/μερικό snapshot) → 0 writes/0 delete· guard test ότι ο listener δεν καλεί `deleteBudgetBatch`. Τα `total` παραμένουν εκτός καθαρισμού. Σχετίζεται με E135/E136· υλοποιήθηκε `2.4.15+55`: αφαίρεση του αυτόματου cleanup (`_orphanCleanupDone`/`_cleanupOrphanedSubcategoryBudgets`), κανένα auto delete· tests στον `budgets_provider_test.dart`.

> **E138 ✅ FIXED (16/12/2026, P2):** επιβεβαιώθηκε read-only (υπάρχει από το αρχικό commit `cd4f722`). Το `_getTotalUsed()` αθροίζει `_categoryAmounts` + `_subcategoryAmounts` (`input_budget_page.dart:401-410`), αλλά το category ποσό είναι **παράγωγο** των υποκατηγοριών (`:1497-1506`) — άρα κάθε κατηγορία με subs μετριέται δύο φορές (300+300 → 600 category + 600 subs = 1.200 αντί 600). Το ίδιο στο `totalBudget` του pie (`:456-463`, `remaining` `:504`), οπότε το «εναπομείναν» μικραίνει/εξαφανίζεται. Το warning (`:418-421`, εμφάνιση `:1233-1247`) δεν μπλοκάρει την αποθήκευση (`_saveBudget` `:653-747` δεν διαβάζει `_errorMessage`). **Προτεινόμενη σωστή διόρθωση:** ένας ορισμός used = άθροισμα **μόνο** των category ποσών (το category είναι ήδη `manual ? categoryAmount : (subSum > 0 ? subSum : categoryAmount)`), σε καθαρή policy (π.χ. `BudgetEditPolicy.totalUsed(...)` ή `BudgetFormTotals`) που θα χρησιμοποιούν **και** warning **και** pie· σύγκριση σε cents. Tests: 300+300 με έσοδα 1.000 → used 600/no warning/remaining 400· manual 500 χωρίς subs → 500· prefill με subs· πολλές κατηγορίες. **Ομάδα:** E135–E138 → ένα κεφάλαιο/υλοποίηση, σειρά E137 → E135 → E136 → E138.

> **E139 ✅ FIXED (16/12/2026, P2):** επιβεβαιώθηκε read-only. Το `_commitBudgetBatch` (`budgets_provider.dart:299-309`) με timeout 3″ επιστρέφει κανονικά· η φόρμα κάνει `pop(true)` χωρίς μήνυμα (`input_budget_page.dart:743-750`, `budget_page.dart:246-248`)· το stats4 χρησιμοποιεί `offline = isConfirmedOffline` **πριν** την αποθήκευση (`stats4_budget_page.dart:892,984-988`) → λάθος μήνυμα αν το timeout συμβεί online. Late `permission-denied`: μόνο banner μέσω `_reportWriteDenied` (`budgets_provider.dart:290-296,319-327`). Το `updateBudgetDates` (`:538-551`) καταπίνει κάθε σφάλμα (και `permission-denied`) χωρίς `_reportWriteDenied`/rethrow → το UI δείχνει «μετακινήθηκε» (`budget_page.dart:559-562`). Web: memory-only cache (`main.dart:248-256`, `firestore_cache_policy.dart:31`), χωρίς budget journal/προειδοποίηση σε αντίθεση με κινήσεις (`write_outcome.dart`, `transaction_entry_details_step.dart:1102-1115`). **Προτεινόμενη διόρθωση:** ενοποίηση save/delete/update budget writes στο `awaitWriteOutcome` + `onLateError` → `_reportWriteDenied`, επιστροφή `WriteOutcome` στους callers· η φόρμα να μη κάνει `pop(true)` σε `queued` (μήνυμα + Web warning για reload, παραμονή σε `denied`), stats4 βάσει πραγματικού outcome, `updateBudgetDates` να μη λέει επιτυχία σε denied· απόφαση για budget journal ή φραγή/προειδοποίηση offline στο Web· tests timeout→queued, late denied→banner, update denied→όχι success. **Ομάδα:** E135–E143. **Follow-up 17/12/2026 (`2.4.16+56`):** ενιαία σειρά ops saves→deletes σε chunks ≤499 μέσω `BudgetBatchPolicy.chunks` (ένα `WriteBatch` ανά chunk· σύνολο ≤499 = ένα atomic batch)· mixed save+delete test (`commits == 1`, `totalChunks == 1`).

> **E140 ✅ FIXED (16/12/2026, P3 — κοινός κώδικας):** επιβεβαιώθηκε read-only. `endDate.add(const Duration(days: 1))` (`budget_model.dart:198`, `transactions_provider.dart:316`) προσθέτει 24 ώρες, όχι μία ημερομηνιακή ημέρα· σε 25ωρη ημέρα DST (π.χ. Κυρ. 25/10/2026) το όριο γίνεται 23:00 της ίδιας ημέρας → χάνονται κινήσεις 23:00–24:00· σε 23ωρη ημέρα επεκτείνεται 1 ώρα στην επόμενη. Ίδιο σφάλμα στο `transactions_show_page.dart:174-178`. **Διόρθωση:** αντικατάσταση με ημερολογιακή αριθμητική `DateTime(endDate.year, endDate.month, endDate.day + 1)` (και αντίστοιχα `start`/όρια) — π.χ. κοινός helper `calendarDayAfter(date)`· tests DST με `TZ`/τοπικές ημέρες 23/25 ωρών. Δεν είναι αποκλειστικά budgets. **Follow-up 17/12/2026 (`2.4.16+56`):** `CalendarDatePolicy.addDays` και στο `stats4_budget_page.dart` `_getBudgetDateRange` (6/29/364 ημέρες, custom `dateOnly`)· tests ημερολογιακών πεδίων.

> **E141 ✅ FIXED (16/12/2026, P3):** επιβεβαιώθηκε read-only. `input_budget_page.dart:1019-1023`: `monday = now.subtract(Duration(days: now.weekday - 1))` κρατά ώρα/λεπτά/δευτερόλεπτα· `_startDate = monday`, `_endDate = monday.add(Duration(days: 6))`. Το `loadPeriod`/query ξεκινά από τη Δευτέρα στην τρέχουσα ώρα → το «Έσοδα περιόδου» (`:1118`) και ο έλεγχος ορίου χάνουν τις κινήσεις της Δευτέρας πριν την τρέχουσα ώρα. Το `toMap` γράφει μόνο `YYYY-MM-DD` (`budget_model.dart:130-131`), άρα μετά από reload/επόμενο άνοιγμα το budget καλύπτει όλη τη Δευτέρα. **Διόρθωση:** κανονικοποίηση σε τοπική ημερομηνία: `start = DateTime(now.year, now.month, now.day - (now.weekday - 1))`, `end = DateTime(start.year, start.month, start.day + 6)` (όχι ώρα/DST). Tests: Δευτέρα πρωί/βράδυ → ίδιο range.

> **E142 ✅ FIXED (16/12/2026, P3):** επιβεβαιώθηκε read-only ότι το φόντο είναι σκούρο στο dark mode: `context.cSurface` → `surfaceDark = 0xFF2B2930` (`ui_tokens.dart:63,186-187`)· το legend text `Colors.black.withValues(alpha: 0.85)` (`input_budget_page.dart:557`) είναι σε αυτή την κάρτα (`:1152`) → σκούρο σε σκούρο. «Άκυρο»: λευκό φόντο/μαύρο κείμενο (`:1562-1563`)· βελάκι `Colors.grey[700]` (`:1338`) χαμηλή αντίθεση. Χρειάζεται οπτικός έλεγχος σε dark mode (και για τα `green[700]`/`blue[800]`/`black` overlays). **Διόρθωση:** theme-aware χρώματα (`context.cText`/`cText2`, `Theme.of(context).colorScheme`) αντί hardcoded.

> **E143 ✅ FIXED (16/12/2026, P4):** επιβεβαιώθηκε read-only: `budget_page.dart:538-550` έχει σχόλιο `// DEBUG - ΑΦΑΙΡΕΣΕ ΜΕΤΑ` και prints με `uuid`/`categoryId`/`subcategoryId`/`amount`. Τρέχουν μόνο αν `DebugConfig._debug = true` (`debug_config.dart:6`), που είναι `false` — αλλά είναι manual flag, όχι `kDebugMode`, και εκθέτει ποσά/UUID. **Διόρθωση:** αφαίρεση του block.

> **E144 ✅ FIXED (17/12/2026, P3):** καταγραφή/σάρωση hardcoded χρωμάτων (`Colors.*`/`Color(0x…)`) στο `lib/presentation` (313 hits) — ασυνεπές contrast/light-dark και σημασιολογία εκτός tokens. **Διόρθωση:** νέες named palettes `graf2/3/5` στο `ui_tokens.dart` (ίδιες τιμές, υπάρχοντα tokens αμετάβλητα)· 26 αρχεία presentation σε semantic getters/helpers· foreground `getOnPrimary`/`getOnError`/`getOnSecondary` σε σταθερές token surfaces και `getAccessibleTextColor` μόνο για δυναμικά χρώματα με τελικό αδιαφανές background (pie slices, chip/tag contrast)· διατηρήθηκαν οι εξαιρέσεις branding login/splash, `tank_visual`, PDF/`PdfColors`, grid/skeleton/disabled neutral greys, shadows `black54`/`black45`, tooltip λευκά (`graf_1/4/7`), Excel brand `#217346`, `view_option` map/fallback, selected-tag border, `Colors.transparent`. Αποδεκτές ορατές αλλαγές light theme (semantic accents, contrast-corrected labels) — οπτικός έλεγχος χρήστη μετά το push. analyze 0/0/0, **1030/1030**, χωρίς bump (`2.4.16+56`)· λεπτομέρειες `oldsessions/115-presentation-color-tokens.md`.

> **E145 ✅ FIXED (17/12/2026, P3, `2.4.16+56` χωρίς bump):** στο `stats2_averages_page.dart` `_buildAppBar` το `AppBar` είχε `backgroundColor: ColorsUI.getPrimary(brightness)` και τίτλο/actions σε `getOnPrimary`, αλλά το `leading` back arrow δεν είχε χρώμα και το `AppBar` δεν όριζε `foregroundColor`/`iconTheme` → κληρονομούσε `textPrimary` του `appBarTheme` (`#1C1B1F` light / `#E6E1E5` dark) πάνω σε `primary` (`#6750A4` / `#D0BCFF`). **Διόρθωση:** `foregroundColor: ColorsUI.getOnPrimary(brightness)` + `iconTheme: IconThemeData(color: ColorsUI.getOnPrimary(brightness))` (ίδιο pattern με `stats4_budget_page.dart`). analyze 0/0/0, **1030/1030**· λεπτομέρειες `oldsessions/116-stats2-back-arrow-color.md`.

> **E146 ✅ FIXED (17/12/2026, P3, `2.4.16+56` χωρίς bump):** στο `options_page.dart` οι διαδρομές «Στατιστικά από Tags» και «Στόχος Εξοικονόμησης» δημιουργούσαν νέο `ConnectivityService()` (ξεκινά `_isOnline=false` → `isOffline` μέχρι async `checkConnectivity()` + 2s debounce `_confirmOnlineStatus`) αντί του global instance του startup (`main.dart`, `prepareStartup`) → ψευδές banner «Εκτός σύνδεσης»/εικονίδιο `cloud_off` για ~2s. **Διόρθωση:** `ChangeNotifierProvider<ConnectivityService>.value(value: context.read<ConnectivityService>())` και στις δύο διαδρομές· χωρίς αλλαγή κανόνων `ConnectivityService`/schema/rules/providers. analyze 0/0/0, **1030/1030**· λεπτομέρειες `oldsessions/117-stats-tag-offline-flash.md`.

> **E147 ✅ FIXED (18/12/2026, P3, `2.4.16+56` χωρίς bump):** ενοποίηση contrast/χρωμάτων εκτός `lib/presentation` (follow-up E144): `offline_appbar_chip.dart` → φόντο `getOnPrimary`, border `getPrimary`, εικονίδιο `getWarning(brightness)`, κείμενο `getPrimary`· `tag_selector_widget.dart` → αφαίρεση `_contrastColor`, αδιαφανές blended φόντο chips/preview + `getAccessibleTextColor`, palette check/ring· `message_policy.dart` → `foregroundFor` με `ColorsUI.contrastRatio` (pure black/white, tie `>=` → white, σύμβαση αμετάβλητη)· `startup_error_view.dart`/`ErrorApp` (`main.dart`) → `AppTheme.lightTheme`/`darkTheme` + `ThemeMode.system`, tokens `getError`/`getOnError`/`getTextPrimary`/`getSurface`/`getBackground` και αδιαφανές error-tinted φόντο. Χωρίς αλλαγή `ui_tokens.dart`, δημόσιων APIs/κειμένων/διάταξης/ροής. analyze 0/0/0, **1057/1057 → 1065/1065** (+8 tests)· λεπτομέρειες `oldsessions/120-e147-contrast-spot-unification.md`.

> **E148 ✅ FIXED (18/12/2026, `2.4.17+57` — νέα λειτουργία, MINOR+BUILD):** «Στόχος Εξοικονόμησης» (stats4): checkboxes επιλογής ενεργών + αρχειοθετημένων λογαριασμών και κατηγοριών/υποκατηγοριών εξόδων (αρχικά όλα επιλεγμένα· νέα υποκατηγορία `followCategory`), loading guard πριν το validation, υποχρεωτικά ≥1 λογαριασμός και ≥1 κατηγορία/υποκατηγορία· νέο καθαρό `ReportSelection` (sync/defaults/collapse φίλτρων SPoT/`signature`/snapshot/exclusion labels) που χρησιμοποιεί και το `stats_page` (`defaultSelected: false`, νέα υποκατηγορία `wasFullySelected` — AUD-060). Το `_CalcInput` κρατά snapshot επιλογής + σημειώσεων· `_recompute` φιλτράρει πριν από `firstExpense`/`resolveWindow` με `MovementSumPolicy.optionsFor(MovementSurface.stats4, ...)` (eligible + windowOptions)· σημείωση «Εξαιρούνται: …» (`Stats4Policy.exclusionsLabel`, max 3 / `+N ακόμη`, exports max 10) σε αποτελέσματα, διάλογο, Excel/PDF· ρητή προειδοποίηση αντικατάστασης ότι παλιοί budgets εξαιρούμενων κατηγοριών διαγράφονται και δεν επανέρχονται· `options_page.dart` παρέχει το υπάρχον `AccountsProvider` στη διαδρομή stats4. Tests: `report_selection_test.dart`, `stats4_policy_test.dart`, `stats4_budget_page_test.dart` (συνολικά **1091/1091**). analyze 0/0/0· λεπτομέρειες `oldsessions/121-e148-stats4-exclusions.md`.

> **E129 ✅ FIXED (16/12/2026):** το `FocusNode` του Flutter ειδοποιεί τους listeners σε **κάθε** «dirty» node στο τέλος του frame (`focus_manager.dart`, `_dirtyNodes → node._notify()`), όχι μόνο σε πραγματική αλλαγή focus. Όταν το `TextField` γίνεται `enabled: false`, θέτει `canRequestFocus = false` → ειδοποίηση → το `_onFocusChange()` θεωρούσε ότι έχασε το focus και καλούσε `_commit()`. Στο `input_budget_page.dart` το πεδίο της κατηγορίας απενεργοποιείται μόλις `subTotal > 0`, δηλαδή με το πρώτο ψηφίο σε υποκατηγορία κατηγορίας με μηδενικό άθροισμα: το commit έγραφε «χειροκίνητο» ποσό κατηγορίας (`_categoryManual = true`) και έσβηνε όλες τις υποκατηγορίες. Γι' αυτό δούλευαν μόνο κατηγορίες με ήδη κλειδωμένο πεδίο (π.χ. «Διατροφή») ή μεγάλα αθροίσματα. Λύση: πεδίο `_hadFocus` στο `_CustomCurrencyFieldState` και επιστροφή όταν `hasFocus` δεν άλλαξε πραγματικά, πριν από κάθε `setState`/`_commit()`. analyze 0/0/0, **934/934** tests, device test POCO X3 («Οικιακά»/υποκατηγορία: το «5» μένει, focus + πληκτρολόγιο ενεργά. Λεπτομέρειες: `oldsessions/110-budget-edit-focus-collapse.md`.

> **E130 ✅ FIXED (16/12/2026):** η `_seedPrefillAmounts()` καλείται μέσα στο `build()` και έκανε `_expandedCategories.add(catId)` σε κάθε πέρασμα όπου υπήρχε υποκατηγορία με ποσό > 0 — άρα η σύμπτυξη που μόλις είχε κάνει το `onPressed` (`remove` + `setState`) ακυρωνόταν στο αμέσως επόμενο rebuild. Λύση: «σπέρνουμε» μόνο ό,τι λείπει (`if (_subcategoryAmounts.containsKey(subId)) continue;`) και το `add` γίνεται μόνο την πρώτη φορά. Device test POCO X3: «Διατροφή» συμπτύσσεται και ξανανοίγει, η επεξεργασία υποκατηγορίας της συνεχίζει να δουλεύει. Λεπτομέρειες: `oldsessions/110-budget-edit-focus-collapse.md`.

> **E133 ✅ FIXED (16/12/2026, P1):** βρέθηκε με debug logs στο Chrome smoke του AUD-047: η σύνδεση και το AppStart αποτύγχαναν με `FirebaseError: failed-precondition: initializeFirestore() has already been called with different options`. Αιτία το `FirebaseFirestore.setLoggingEnabled(DebugConfig.isDebug)` στο `main.dart`: στο Web αγγίζει το singleton platform χωρίς settings → default `getFirestore()`, ενώ το `ensureUserDocument` (`collection()`) χρησιμοποιεί wrapper με τα settings του AUD-014 → `initializeFirestore` conflict. Διόρθωση: `if (!kIsWeb) FirebaseFirestore.setLoggingEnabled(DebugConfig.isDebug);` (backup `backups/main.E133.bak`).

> **E132 ✅ FIXED (16/12/2026, P1):** βρέθηκε στο Chrome smoke του AUD-047 (`build/web` σε τοπικό server, `demo@yahoo.com`): `Unsupported operation: Platform._operatingSystem` από `Platform.isWindows` (`accessibility_service.dart:36`, χωρίς `kIsWeb`). Διόρθωση: `if (kIsWeb || Platform.isWindows) return;` (`backup` `backups/accessibility_service.E132.bak`).

> **E134 ✅ FIXED (16/12/2026, P4):** το «Κατάλαβα» (`OfflineRejectedBanner._clear`) αδειάζει το `OfflineTransactionReconciler.rejected`· ο listener `_onRejectedChanged` (`transactions_show_page.dart`) καλούσε πάντα `_loadTransactions()`, προκαλώντας περιττό spinner. Διόρθωση: early return όταν η λίστα είναι κενή (το clear δεν αλλάζει δεδομένα). analyze 0/0/0, **953/953**, apk debug ✅. Backup: `backups/transactions_show_page.E134-reload.bak`.

> **E131 ✅ FIXED (16/12/2026):** η σελίδα άνοιγε με αυτόματη ανάπτυξη κάθε κατηγορίας που είχε ποσό (`if (subAmount > 0) _expandedCategories.add(catId)` στην `_prepareControllersAndPrefill`, μαζί με το αντίστοιχο στην `_seedPrefillAmounts`). Αφαιρέθηκαν και τα δύο: το `_expandedCategories` μένει κενό στο άνοιγμα, η λίστα εμφανίζεται **όλη συμπτυγμένη** και ο χρήστης ανοίγει όποια κατηγορία θέλει με το βελάκι. Τα ποσά prefill δεν άλλαξαν — απλώς φαίνονται όταν αναπτυχθεί η κατηγορία (σύνολα/αποθήκευση δεν εξαρτώνται από την ανάπτυξη). Η αυτόματη ανάπτυξη **μόνο** σε αποτυχία validation κατά την αποθήκευση (για εστίαση στο λάθος) παραμένει. Ισχύει και για τον νέο προϋπολογισμό (ίδια σελίδα). Device test POCO X3: 9/9 κατηγορίες με υποκατηγορίες σε κατάσταση «Ανάπτυξη» (καμία «Σύμπτυξη»), άνοιγμα «Διατροφής» → 7,96/62,12 € και πληκτρολόγηση «5» σε κενή υποκατηγορία χωρίς απώλεια focus. Λεπτομέρειες: `oldsessions/110-budget-edit-focus-collapse.md`.

> **E111 🔵 OPEN — δεν έχει υλοποιηθεί (14/12/2026):** επιβεβαιώθηκε read-only ότι δεν υπάρχει καμία αλλαγή από την καταγραφή του (06/12/2026). Ο `AppMessenger` (`app_messenger.dart:196-220`) δείχνει `SnackBar` με `Text` χωρίς `Semantics`/`liveRegion` και χωρίς `AccessibilityService.announce*`· δεν υπάρχει test hook (0 matches `E111`/test hook σε `lib/` & `test/`)· 0 εμφανίσεις `liveRegion` στο `app_messenger.dart` (65 `liveRegion: true` σε 36 άλλα αρχεία του `lib/`, 17/12/2026)· το κεφάλαιο 113 (E139, `9fa3aa5`) άγγιξε το `app_messenger.dart` (`showWriteOutcome`) χωρίς να λύσει το E111 — τελευταίο commit του αρχείου: `9fa3aa5` (E139). Ο guard test (`l11_guard_test.dart:160`) ελέγχει μόνο «κανένα άμεσο `SnackBar(`». Δεν έχει οριστεί προτεραιότητα P# — μένει **εκτός ενεργής σειράς** (μαζί με τα Info/Low), μετά τα E125/E126 (AUD-045/AUD-047/AUD-048/E127 ✅ FIXED). **Πλάνο:** (1) device επαλήθευση με TalkBack (ακούγεται το μήνυμα; — 0 κώδικας· αν ναι → `ℹ️ INFO`/`🚫 WON'T FIX` για το uiautomator σκέλος)· (2) αν δεν ακούγεται, `Semantics(liveRegion: true)` **ή** `AccessibilityService.announceLiveRegion` — ένα από τα δύο, όχι και τα δύο (διπλή ανακοίνωση) — + test hook + widget test.

> **P4 & SEC-010 (01/12/2026):** μεταφέρθηκαν από τον πίνακα Ευρημάτων στην ενότητα **«Μελλοντικά Features»** — καμία πληροφορία δεν χάθηκε.

> **SEC-008 🚫 WITHDRAWN (01/12/2026):** η φραγή allow-list είχε απενεργοποιηθεί με απόφαση χρήστη (29/11/2026). Στις 01/12/2026 η αναμονή της ως εκκρεμότητα δεν κρίθηκε αποδεκτή → **αφαιρέθηκε από τη σειρά ενεργειών**. Τρέχουσα κατάσταση: `emailAllowed()` επιστρέφει `true` (καμία φραγή)· η υποδομή (`access_allowlist` 6 docs) και η προηγούμενη έκδοση των κανόνων μένουν ως ιστορικό (`backups/2026-11-29-sec007-sec008/B12-firestore.rules`). Το **SEC-007** (validation) παραμένει ενεργό.

> **SEC-007 ✅ FIXED (29/11/2026):** device tests 15–20 πέρασαν σε POCO X3 (`9593c01e`): εγγραφή/root doc, banner denial με 62 πεδία, batch budget (1 νέο + 1 delete = 2 writes), `updated_at` serverTimestamp, dark/320/600 dp, clean install. Λεπτομέρειες: `oldsessions/62-device-tests-15-20.md`.

> **E106 ✅ FIXED (30/11/2026):** η αιτία δεν ήταν μόνο το init. Το παλιό `input_budget_page.dart` μηδένιζε το ποσό της κατηγορίας όταν υπήρχαν υποκατηγορίες (`:709-716`), ενώ το `saveBudgetBatch` δεχόταν batch με μόνο deletes. Λύση: νέο καθαρό `core/utils/budget_edit_policy.dart` (`buildPrefill` / `buildPlan`) — prefill χωρίς μηδενισμό, διατήρηση ποσού κατηγορίας (`manualCategories`), επαναχρήση uuid για ίδιο `(categoryId, subcategoryId)`, διατήρηση `created_at`/`last_modified_device_id`, καμία σιωπηλή διαγραφή (κενή φόρμα → `budgetNothingToSave`), `AlertDialog` επιβεβαίωσης πριν από αφαιρέσεις, preservation για `total`/ανενεργά/εκτός λίστας. Επίσης `_disposed` guard στο `BudgetsProvider`. Device tests POCO X3 (`9593c01e`, build 2.3.20+27): prefill 300/100 με φίλτρο «Όλες», ακύρωση χωρίς αλλαγή, αφαίρεση 1 ποσού με επιβεβαίωση (soft-delete μόνο του στοχευμένου doc), κενή φόρμα blocked, `total` ανέπαφο, 0 νέα docs, cleanup → 17 alive. Λεπτομέρειες: `oldsessions/63-e106-budget-edit-policy.md`.

> **E107 ✅ FIXED (30/11/2026):** regression από το rewrite του SEC-007 (`fa7e887`). Η παλιά γραμμή `allow create, update: ... && parentActive()` στο `settings` έγινε `create: subCreateOk()` + `update: subUpdateOk()`, και το guard έμεινε μόνο στο create. Επαναφέρθηκε μόνο για το `settings` (`subUpdateOk() && parentActive()`), γιατί εκεί οι εγγραφές είναι μεμονωμένα `set(merge)` (2 access calls, όχι batches). Emulator tests **22/22** (2 νέα: active root → allow, `deleted:true` → deny). Deploy `firebase deploy --only firestore:rules` ✅. Device test POCO X3 (`9593c01e`, build 2.3.20+27): αλλαγή ύψους δεξαμενής 8.5 → 12.5, αποθήκευση, έξοδος/επανείσοδος → 12.5 παρέμεινε· επαναφορά 8.5· logout. Λεπτομέρειες: `oldsessions/64-e107-settings-parent-guard.md`.

> **E108 ✅ FIXED (30/11/2026):** regression από το rewrite του SEC-007 (`fa7e887`). Το `allow create` των `transactions` απαιτούσε `amount`, αλλά η διαγραφή μεταφοράς γράφει `set(merge)` με `{deleted, updated_at}`· αν το ένα leg λείπει (E11/L23), το `set(merge)` γίνεται create tombstone χωρίς `amount` → PERMISSION_DENIED σε όλο το batch. Λύση **μόνο στους κανόνες**: `isTombstoneCreate()` (keys ⊆ `['deleted','updated_at','annulled_by_account_deleted']`, `deleted == true`, `updated_at` timestamp, marker ≤128) ή `isFullCreate()` (το παλιό πλήρες payload)· το `parentActive()` ισχύει κανονικά και τα updates δεν άλλαξαν. Emulator tests **26/26** (4 νέα: batch με missing leg → allow, annulled marker → allow, επιπλέον πεδίο → deny, `deleted:false` → deny). Deploy `firebase deploy --only firestore:rules` ✅. Device test POCO X3 (`9593c01e`, build 2.3.20+27): transfer 1 € Alfa → E26-B, φυσική διαγραφή του peer leg μέσω REST, διαγραφή του transfer από την εφαρμογή → το missing leg ξαναγράφτηκε ως `{deleted, updated_at}` χωρίς `amount`, το υπάρχον leg έγινε tombstone, υπόλοιπα επανήλθαν (Alfa 10.003, E26-B 2.500). **Residual:** κάθε create-tombstone κάνει 2 access calls (`exists` + `get`)· σε account-delete pair-chunks έως 499 writes, αν ένα chunk έχει 10+ missing legs, το batch μπορεί να φτάσει το όριο των 20 — ίδια συμπεριφορά με pre-`fa7e887`, μόνο σε παθολογικά δεδομένα. Λεπτομέρειες: `oldsessions/65-e108-tombstone-create.md`.

> **E109 ✅ FIXED (30/11/2026, `2.3.21+28`):** το βιομετρικό ζητούνταν μόνο στην εκκίνηση (`app_start.dart`)· ζωντανή διεργασία στο background επέστρεφε στο περιεχόμενο χωρίς ταυτοποίηση. Λύση: νέο καθαρό `core/utils/app_lock_policy.dart` (απόφαση + grace **5″** + μηνύματα), νέο `core/services/session_lock_service.dart` (singleton, `locked`/`lastError`, observer `paused`/`hidden`/`resumed`, injectable authenticate για tests, `markAuthenticated`), νέο `core/widgets/lock_gate.dart` (αδιαφανές overlay πάνω από τον Navigator, `IgnorePointer` + `ExcludeSemantics`, scroll για μεγάλο text scale). Attach με **0 επιπλέον reads** (`app_start.dart` μετά το gate, `login_page.dart` μετά το `ensureUserDocument`)· detach σε `AuthService.signOut` **και** στο `DeletionGuardService._lock` (signOut εκτός AuthService)· `updateSettings` από τις Ρυθμίσεις. Κλειδώνει μόνο με `enabled && mode == always`, συνδεδεμένο χρήστη, **διαθέσιμο** βιομετρικό (Web/Windows χωρίς βιομετρικό δεν κλειδώνουν) και απουσία ≥ 5″· `on_demand` δεν κλειδώνει ποτέ. 17 νέα tests (10 policy + 7 widget). Λεπτομέρειες: `oldsessions/66-e109-biometric-lock.md`.

> **P5 ✅ FIXED (01/12/2026, `2.3.22+29`):** επιλογή Β — αφαιρέθηκε η ρύθμιση «Να το θυμάται» από το dialog βιομετρικών και το πεδίο `remember` από `BiometricSettings`/`BiometricSettingsService`· το `saveAll` δεν γράφει πλέον `biometric_remember`, το `setRemember` (0 κλήσεις) αφαιρέθηκε, μαζί με τις αναγνώσεις σε `app_start.dart`/`login_page.dart` και το default payload του `auth_service.dart`. Παλιά docs κρατούν το πεδίο (merge set δεν σβήνει πεδία) — **καμία μετανάστευση**. Αιτιολόγηση: το βιομετρικό δεν μπορεί να αντικαταστήσει τον κωδικό όπου απαιτείται Firebase reauth. Κανένα test δεν ανέφερε το πεδίο. analyze 0/0/0, **446/446**, apk ✅· **device test POCO X3 (build `2.3.22+29`) ✅**. Λεπτομέρειες: `oldsessions/67-p5-remove-biometric-remember.md`.

> **E110 ✅ FIXED (01/12/2026, χωρίς version bump):** τα γραφήματα και οι αναλύσεις αθροίζαν και **εκκρεμείς προγραμματισμένες** κινήσεις (`is_scheduled && !is_executed`) που δεν είχαν εφαρμοστεί. Ο κανόνας υπήρχε σωστά **μόνο** στο υπόλοιπο (`AccountBalanceRules`, E20). Λύση: βγήκε πυρήνας `AccountBalanceRules.isPending(isScheduled, isExecuted)` και τον μοιράζεται το `TransactionModel.isPendingScheduled` (χωρίς αντίγραφο)· το `getTransactionsForPeriod(period, {includePendingScheduled = false})` φιλτράρει **by default**, άρα διορθώθηκαν χωρίς αλλαγή σελίδας τα graf_1/2/3/5/7, Μέσοι Όροι, stats_page/stats3/tag stats, budgets, input budget και ημερολόγιο. Χειροκίνητα: `graf_6_page.dart` (δικό του query), `stats4_budget_page.dart` (δικό του query + ιστορικός μέσος χωρίς μελλοντικές ημερομηνίες), `core/utils/monthly_trend.dart` (defense-in-depth). Το `BudgetSpentSyncPolicy` περιλαμβάνει πλέον `isScheduled`/`isExecuted` στο fingerprint, ώστε το «Spent» να μην παγώνει όταν εκτελεστεί μια εκκρεμής. Legacy docs χωρίς πεδία → `false` (ίδια συμπεριφορά)· καμία αλλαγή σε query/rules/indexes/UI. 7 νέα tests → **453/453**, analyze 0/0/0· **device test POCO X3 5/5 ✅** (εκκρεμείς 500/400/200 έξω από εβδομάδα & μήνα, ακύρωση) — `device test/E110_device_tests.md`. Παρατηρήθηκε επίσης debug overflow 30 px στο dialog βιομετρικών σε landscape (εκτός E110, χωρίς αλλαγή ρυθμίσεων). Λεπτομέρειες: `oldsessions/68-e110-pending-scheduled.md`.

> **E111 🔵 OPEN (06/12/2026):** στο two-device test του AUD-039 (Pixel 9 + Pixel 10 Pro, 2.3.30+37) δεν καταγράφηκε κανένα SnackBar σε 12 διαδοχικά `uiautomator dump` — ούτε το «Η κίνηση διαγράφηκε» σε κανονική διαγραφή ούτε το «Η κίνηση έχει ήδη διαγραφεί» στη stale. Οι ενέργειες ολοκληρώθηκαν σωστά (Firestore/`updated`/υπόλοιπα), άρα δεν είναι ένδειξη αποτυχίας της ενέργειας. Πιθανό accessibility κενό: επαλήθευση με TalkBack· αν επιβεβαιωθεί, τα μηνύματα να εκπέμπονται ως live-region/ρητή ανακοίνωση για screen readers και, προαιρετικά, να εκθέτονται σε test hook για αυτοματοποιημένο έλεγχο.

> **E118 ✅ FIXED (08/12/2026, P2, `2.4.8+48`):** ✅ επιβεβαιώθηκε στον κώδικα. Το `TransactionsProvider.loadPeriod` αποθηκεύει κάθε listener στο `_periodListeners` (`transactions_provider.dart:113,247-260`) και υπάρχει `stopListeningToPeriod` (:368), αλλά το καλούν μόνο τα `clearPeriodCache`/`clearAllCache`/`dispose` — καμία σελίδα. Το stats3 χρησιμοποιεί key `STATS3_YEAR_<έτος>` (`stats3_page.dart:97-98`) και δεν έχει `dispose` → ένας listener για κάθε έτος που επισκέπτεται ο χρήστης (ο provider είναι τοπικός της σελίδας, άρα κλείνουν όταν φύγει). Το Ημερολόγιο χρησιμοποιεί key `YYYY-MM` (`calendar_page.dart:72-79`) πάνω στον session provider και το `dispose` του (:792-796) κλείνει μόνο τον notifications listener → οι μήνες μένουν ενεργοί μέχρι logout. Επίπτωση: ενεργά Firestore queries και επιπλέον reads/rebuilds ανά εγγραφή· όχι λάθος δεδομένων/crash. **Διόρθωση (2.4.8+48):** νέο `core/utils/period_lease_policy.dart` (`PeriodLeasePolicy`/`PeriodLease`) + `retainPeriod`/`releasePeriod` στο `TransactionsProvider`· ο listener κλείνει μόνο όταν φύγει ο τελευταίος κάτοχος (κοινά keys δεν κλείνουν πρόωρα), το cache μένει, το subscription αφαιρείται από τον χάρτη πριν το cancel και το notify γίνεται σε microtask· `clearAllCache`/`dispose` μηδενίζουν τους μετρητές. Leases σε Ημερολόγιο (νέο dispose), stats3 (νέο dispose), Προϋπολογισμό, Φόρμα budget, graf_1/2/3/5/7· stats/stats2/tagstats και route-local providers αμετάβλητα. 9 νέα tests → **764/764**, analyze 0/0/0.

> **E119 ✅ FIXED (09/12/2026, P2, `2.4.9+49`):** ✅ επιβεβαιώθηκε στον κώδικα. Το `isPeriodReady` (`transactions_provider.dart:181`) επιστρέφει πλέον `false` όσο η περίοδος φορτώνει (`isLoadingPeriod`) ή έχει σφάλμα (`getErrorForPeriod != null`), πριν από τους ελέγχους listener/cache/range· έτσι μετά το άνοιγμα περιόδου με cache το `budget_page` δεν συγχρονίζει Spent πριν φτάσει το πρώτο snapshot της νέας συνδρομής, ενώ η σταθερή κατάσταση (listener + cache + ίδιο range, χωρίς loading/error) παραμένει `true`. Νέο test hook `seedPeriodReadinessForTest` + 4 tests (ready, loading, error, λάθος range) → **768/768**, analyze 0/0/0. Καμία αλλαγή σε UI, Firestore, rules ή schema. Device test: Pixel 9 ✅ (build 2.4.9+49).

> **E120 ✅ FIXED (09/12/2026, P2, `2.4.11+51`):** νέο καθαρό `core/utils/transaction_reference_policy.dart` (`ok`/`catalogNotLoaded`/missing|deleted|hidden κατηγορίας ή υποκατηγορίας, κοινοί λόγοι/μηνύματα, ετικέτες ορφανών) και `CategoriesProvider.checkReferences` με πλήρη τοπικό κατάλογο. Έλεγχος πριν από άμεση/προγραμματισμένη καταχώρηση και επεξεργασία· κατάλογος που δεν έχει φορτώσει → επιτρέπεται με μήνυμα επαλήθευσης. Νέο persistent journal ανά χρήστη (`offline_transaction_journal.dart` + `offline_transaction_journal_service.dart`, μόνο IDs/kind/status, όριο 50, σειριακό read-modify-write) για `create`/`edit`/`scheduledCreate`· προαιρετικό `transactionUuid` στα `TransactionsActionsService.create` και `createScheduledTransaction`. Νέος `OfflineTransactionReconciler` (μετά το Firebase init, σε επιβεβαιωμένο online ή auth event): `waitForPendingWrites` 10s → server read κάθε γραμμής· εφαρμοσμένη → καθαρισμός· απών doc με χαμένη αναφορά → «δεν καταχωρήθηκε» + ειδοποίηση, χωρίς αυτόματη επανεγγραφή· timeout/offline → postpone. `firestore.rules`: `categoryRefOk()` σε create/αλλαγή αναφοράς (μεταφορές exempt, `hidden` επιτρέπεται, legacy χωρίς `category_id` περνά)· `categoryReferenceChanged()` για φθηνά updates. Scheduled εκτέλεση: reads αναφοράς μέσα στο transaction → `referenceMissing` + `execution_failed_reason`, reason-aware διάλογος στο Home, φραγή reschedule με `ScheduledReferenceFailureException`. **AUD-060:** `SubcategoryPolicy` orphan set, stats/graf_5 ετικέτες «Διαγραμμένη κατηγορία/υποκατηγορία», φίλτρο τύπου ορφανής κατηγορίας από το πρόσημο· μόνο εμφάνιση, καμία διόρθωση δεδομένων. 46 νέα tests → **837/837**, analyze 0/0/0, rules emulator **141/141**, device test POCO X3 ✅, rules deploy ✅. Περιορισμός: για `edit` χωρίς αλλαγή αναφοράς η επιβεβαίωση δεν διακρίνει αλλαγή μόνο ποσού (L43). Λεπτομέρειες: `oldsessions/106-e120-offline-reference-journal.md`.

> **E121 ✅ FIXED (09/12/2026, `2.4.10+50`):** νέο pure `core/utils/stats4_policy.dart` (allHistory/currentYear/custom windows, DST-safe inclusive days, στρογγυλοποίηση, `replaceableUuids`, όριο 7 ημερών)· η stats4 διαβάζει από `TransactionsProvider` (lease `STATS4_PAGE`) + `CategoriesProvider` και επανυπολογίζει live· `TransactionModel.isExpenseMovement` ενιαίο με το Spent· νέα ενότητα «Περίοδος Υπολογισμού Μέσων Όρων»· η αποθήκευση γίνεται με `saveBudgetBatch(createUuids, deleteUuids)` ώστε η ίδια ομάδα (ίδιο όνομα/εύρος) να αντικαθίσταται χωρίς διπλότυπα, με προειδοποίηση πριν και offline μήνυμα μόνο όταν είναι επιβεβαιωμένο offline· 23 νέα tests → **791/791**, analyze 0/0/0· device test POCO X3 ✅ (build 2.4.10+50). Λεπτομέρειες: `oldsessions/104-stats4-avg-window.md`.

> **E122 ✅ FIXED (09/12/2026, χωρίς version bump):** το `defaultNameForType(type)` αντικαταστάθηκε από τη σταθερά `defaultSubcategoryName = 'Χωρίς Υποκατηγορία'`· ενημερώθηκαν το `ensureDefaultSubcategory`, το κουμπί δημιουργίας default στο edit sheet και το default tile της εισαγωγής· το test ελέγχει πλέον την κοινή ετικέτα. Καμία migration — οι υπάρχουσες «Χωρίς Κατηγορία» υποκατηγορίες μένουν ως έχουν. analyze 0/0/0, **791/791**. Λεπτομέρειες: `oldsessions/105-onboarding-no-subcategory-defaults.md`.

> **E123 ✅ FIXED (10/12/2026, P2, χωρίς version bump):** η `_generateReport` ελέγχει πλέον `getErrorForPeriod` → `MessagePolicy.actionError('φόρτωσης κινήσεων')` και `isPeriodReady(periodKey, from, to)` → `MessagePolicy.periodStillLoading` **πριν** το `_isGenerating`, ώστε να μην παράγεται κενή/ελλιπής αναφορά από παλιό cache ή listener σε σφάλμα. analyze 0/0/0, **859/859**, device test POCO X3 ✅. Λεπτομέρειες: `oldsessions/107-stats-report-policy.md`.

> **E124 ✅ FIXED (10/12/2026, χωρίς version bump):** στο build της σελίδας αφαιρούνται κλειδιά εκτός `visibleCategories`/ενεργών υποκατηγοριών (όπως ήδη με τους λογαριασμούς)· αν η κατηγορία ήταν πλήρως επιλεγμένη (κενό σύνολο = πλήρες, E114), οι νέες υποκατηγορίες παίρνουν `true` αυτόματα ώστε να μη χαθούν σιωπηλά «χωρίς υποκατηγορία»/ορφανές κινήσεις. analyze 0/0/0, **859/859**, device test POCO X3 ✅. Λεπτομέρειες: `oldsessions/107-stats-report-policy.md`.

> **E125/E126 ⏳ OPEN (10/12/2026, P3):** καταγράφηκαν κατά την εξαγωγή της `StatsReportPolicy` — η συμπεριφορά είναι **ίδια με πριν** (καμία διόρθωση σε αυτό το session): (E125) `String.compareTo` χωρίς locale collation για ελληνικά· (E126) grouping key = εμφανιζόμενο όνομα (ομώνυμες κατηγορίες ενώνονται). Θα αντιμετωπιστούν πάνω στην πολιτική, με test που αποδεικνύει τη διαφορά.

> **E127 ✅ FIXED (14/12/2026, P2):** τα 14 σημεία αθροίσματος (graf_1/2/3/5/6, stats/report/tag stats, stats2/3/4, budgets, monthly trend, ημερολόγιο, input budget) διαβάζουν πλέον **έναν** κανόνα (`MovementSumPolicy`): είδος = `transfer_group_id` → doc `transaction_type` → πρόσημο· ένταξη = ένα `counts` (εκκρεμείς προγραμματισμένες έξω, μεταφορές/μέλλον ανά επιφάνεια)· άθροισμα σε **cents** με μία στρογγυλοποίηση· μητρώο επιφανειών (`MovementSurface`) χωρίς αποφάσεις στο call site. Παλιά διπλά φίλτρα/αθροίσματα του provider (`getFilteredTransactionsForPeriod`, `getIncome/ExpenseTransactions`, `groupByCategory/Subcategory`) **αφαιρέθηκαν**· το AUD-059 σενάριο μεταφέρθηκε στο policy test. Το `graf_6` δεν κρατά δικό του query: ίδιος provider με τα άλλα γραφήματα, όριο 100 με ένδειξη «Εμφανίζονται 100 από N». Tests: parity (δηλωμένες διαφορές doc-type vs category) + guard (κάθε επιφάνεια έχει spec & χρήση· καμία τοπική άθροιση) + 3 widget tests του graf_6.

### Λεπτομέρειες

**E1–E3 — Onboarding fixes**
- Η ροή οδηγείται από `onboarding_completed` (όχι από τη λειτουργία Εγγραφή/Σύνδεση).
- Δημιουργία user doc όταν λείπει (`createUserDocumentIfNeeded`) πριν από schema/onboarding.
- Σφάλμα onboarding δεν μπλοκάρει το login.
- `display_order` ανά τύπο: income 1–6, expense 1–8.
- Commit: `1df699a`.

**E4 — Resume ατελής κατηγορία**
- Αιτία: έλεγχος idempotency σε επίπεδο **κατηγορίας** (`type|name`), οπότε μια κατηγορία που γράφτηκε μισή παραλειπόταν ολόκληρη.
- Λύση: `_existingCategoryState` — map `type|name` → categoryId + υπάρχοντα subcategory names· συμπλήρωση **μόνο** των λείπουσων.
- Επαλήθευση στη συσκευή: 95/95, «Μισθοί» 5/5, μηδέν διπλότυπα.
- Commit: `1df699a` · στοιχεία: `device test/README.md`.

**E5 — Offline multi-device (FIXED 26/11/2026, `2.3.11+18`)**
- Πρόβλημα: δύο συσκευές με `onboarding_completed=false` (η μία με offline cache) έγραφαν διαφορετικά docs → 2 accounts, 28 categories, ~190 subcategories.
- Δεν λύνεται με `runTransaction`/batch: απαιτεί server (σπάει το offline-first) και δεν κάνει conflict detection σε διαφορετικά IDs.
- Λύση (v4): 
  - **Σταθερά ids** από `lib/core/data/onboarding_defaults.dart` (καθαρό Dart): `default-account`, `cat-income-1…6`, `cat-expense-1…8`, `sub-1…n` ανά γονέα → idempotent `set(..., merge:true)`.
  - **Server-truth gate 2 επιπέδων:** `login_page`/`AppStart` ελέγχουν πρώτα `ConnectivityService.isConfirmedOffline` (fast fail)· το `OnboardingService` διαβάζει το root doc **και** όλες τις κατηγορίες/υποκατηγορίες με `Source.server` + timeout 8s.
  - **Καμία εγγραφή offline:** `OnboardingOfflineException` → ορατό μήνυμα (overlay + SnackBar) και η είσοδος συνεχίζει· επανάληψη στην επόμενη εκκίνηση.
  - **Guards κατά overwrite:** αν το σταθερό id χρησιμοποιείται ήδη από άλλη (μετονομασμένη) κατηγορία/υποκατηγορία, το onboarding χρησιμοποιεί νέο uuid αντί να πατήσει το υπάρχον doc.
- Tests: `onboarding_defaults_test.dart` (18) → σύνολο **278/278**· `flutter analyze` 0/0/0.
- Χωρίς migration· αφορά μόνο νέους χρήστες και onboarding που ξανατρέχει.

**E63 — Διπλή «Μεταφορά» (FIXED 26/11/2026, `2.3.11+18`)**
- `_getOrCreateTransferCategory` σε `transactions_actions_service.dart:1133` και `scheduled_transactions_service.dart:787` έγραφε τυχαίο uuid σε κάθε συσκευή → 2 system categories `type=transfer`.
- Λύση: σταθερό `OnboardingDefaults.transferCategoryId` (`cat-transfer`) + `SetOptions(merge:true)`. Ο υπάρχων query (`type=transfer`, `is_system=true`) παραμένει πρώτος, άρα legacy docs συνεχίζουν να βρίσκονται.

**E64 — `createUserDocumentIfNeeded` πριν το gate (FIXED 26/11/2026, `2.3.12+19`)**
- Το `login_page.dart:139-145` και το `app_start.dart:80-89` καλούσαν `createUserDocumentIfNeeded` **πριν** το onboarding gate. Η μέθοδος έκανε cache-first `get()`, `set(merge:true)` και poll έως ~7.5s.
- Offline: η εγγραφή έμπαινε στην ουρά και η poll καθυστερούσε την είσοδο. Το doc id είναι `user.uid` (σταθερό) → **κανένας κίνδυνος διπλότυπων**· μόνο UX/καθαρότητα.
- Λύση: `AuthService.ensureUserDocument` (μία κλήση από τα δύο entry points) με καθαρό κανόνα `user_doc_policy.dart`:
  - `Source.cache` hit → επιστροφή δεδομένων, **0 δίκτυο**.
  - Cache miss + `isConfirmedOffline` → **καμία κλήση, καμία εγγραφή**, ορατό μήνυμα (`skippedOffline`).
  - Cache miss online → `Source.server` με timeout 8s· `set(merge:true)` **μόνο** αν ο server επιβεβαιώσει ότι λείπει.
  - Timeout/offline codes → `skippedOffline`· άλλο σφάλμα → `skippedError` (μόνο debug log, κανένα «χωρίς σύνδεση» μήνυμα).
  - Κατάργηση poll και της διπλής ανάγνωσης (`getUserDocument`).
- Tests: `user_doc_policy_test.dart` (14) → σύνολο **292/292**· `flutter analyze` 0/0/0.
- Δεν απαιτείται migration· επηρεάζει μόνο τη ροή εισόδου.

**E65 — AppStart offline + κενό cache: βιομετρικό από το ίδιο doc (FIXED 26/11/2026, `2.3.13+20`)**
- Device test D3 (POCO X3, `2.3.12+19`): airplane mode ON + διαγραφή `databases/firestore.*` μέσω `run-as` → εκκίνηση → `StartupErrorView` «Απαιτείται ταυτοποίηση» με `[cloud_firestore/unavailable] Failed to get document because the client is offline.`
- Αιτία: μετά το E64 ensure (`skippedOffline`, καμία εγγραφή), το `BiometricSettingsService.load(uid)` (`biometric_settings_service.dart:41-51`) έκανε default `get()` στο **ίδιο** user doc· με άδειο cache + offline πετούσε και η εξαίρεση έφτανε στο generic catch του `AppStart`.
- **Δεν ήταν regression του E64:** πριν το E64 η ίδια ροή σταματούσε νωρίτερα στο `getUserDocument` με το ίδιο σφάλμα.
- Λύση (επιλογή Α): το `AppStart` παίρνει `fingerprint_enabled` / `biometric_mode` / `biometric_remember` από το `ensured.data` (**0 επιπλέον reads**) αντί για δεύτερο `get()`.
- Αν το doc δεν είναι διαθέσιμο (offline + κενό cache ή σφάλμα), η είσοδος μπλοκάρει **fail-closed** με σαφές ελληνικό μήνυμα («Χωρίς σύνδεση δεν είναι δυνατός ο έλεγχος ασφαλείας…»). **Δεν** χρησιμοποιούνται defaults, ώστε να μην παρακάμπτεται το βιομετρικό gate. Το `BiometricSettingsService.load` παραμένει για την οθόνη Ρυθμίσεων.
- Tests: κανένα νέο (καθαρή αλλαγή ροής)· `flutter analyze` 0/0/0, **292/292**.
- Device test (POCO X3, `2.3.13+20`): D3 → καθαρό ελληνικό μήνυμα fail-closed (χωρίς raw Firestore error), D4 online relaunch → πλήρης αποκατάσταση δεδομένων.
- ⚠️ **27/11/2026 (L11 regression):** το μήνυμα αυτό χάθηκε από το `AppStart` (generic catch) — βλ. **E77**.

**E6 — Soft-deleted account (WON'T FIX)**
- Ο έλεγχος `accounts.limit(1)` δεν φιλτράρει `deleted` — **σκόπιμα**: αν λείπει το user doc αλλά μένουν accounts, η φραγή εμποδίζει διπλό default.
- Απαιτεί `onboarding_completed=false` + soft-deleted λογαριασμό → πρακτικά μη προσπελάσιμο.
- **Μην προστεθεί φίλτρο:** docs χωρίς πεδίο `deleted` δεν ταιριάζουν σε `where(..., isEqualTo: false)` → θα δημιουργούσε διπλό default.

**E7 — Μηδέν λογαριασμοί**
- Απόφαση (D1): **φραγή** διαγραφής του τελευταίου **ενεργού** λογαριασμού.
- `core/utils/account_delete_guard.dart` (νέο, καθαρό Dart): `evaluate(activeCount)` → `lastActiveAccount` / `noActiveAccount` / `none` + ελληνικό μήνυμα. **0 reads** — χρησιμοποιεί `AccountsProvider.accounts.length`.
- `accounts_page.dart`: warning panel αντί για tile όταν μένει 1· διαγραφή με **ατομικό batch** (≤499 κινήσεις, κινήσεις + λογαριασμός μαζί) ή chunks 500 με λογαριασμό **τελευταίο**· success μετά το commit· καθαρισμός `excluded_accounts_{uid}`.
- `transaction_entry_page.dart`: κενή κατάσταση + CTA «Δημιουργία λογαριασμού» (callback από `home_page._onTabTap(2)`).
- Tests: `account_delete_guard_test.dart` (8) → **97/97**· `flutter analyze` καθαρό.
- Περιορισμός: η φραγή είναι **τοπική** (βλ. `DESIGN.md` §11 L21 — multi-device race).
- Έκδοση: `2.1.2+5`.
- Device tests (POCO X3, build `2.1.2+5`): ✅ φραγή, κενή κατάσταση + CTA, διαγραφή με κίνηση (atomic batch) — βλ. `device test/README.md` § E7. Το chunked >499 δεν δοκιμάστηκε στη συσκευή.
- Commit: `b2b13a8`.

**E8 — Restore app data (INFO)**
- Το `pm clear` διαγράφει το Keystore key· το `com.google.firebase.auth.api.Store.*.xml` δεν αποκρυπτογραφείται μετά από restore.
- Τα δεδομένα/preferences επιστρέφουν, το login γίνεται μία φορά χειροκίνητα. Δεν είναι bug.

**E9 — Τύπος `users.updated_at` (F6)**
- `onboarding_service.dart` έγραφε ISO string (γρ. 34-35, 61), ενώ `auth_service.dart:59` γράφει `Timestamp.now()` και το `docs/tables/users.md:30` ορίζει Timestamp ρητά.
- Κανένας reader σήμερα· ο κίνδυνος είναι μελλοντικός: τα `_parseTimestamp` των models δεν χειρίζονται String (σιωπηλό `DateTime.now()`) και `orderBy`/range filters συγκρίνουν μόνο εντός τύπου.
- Λύση: `Timestamp.now()` και στα δύο σημεία (γραμμές 34-35, 61). `flutter analyze` ✅ · `flutter test` ✅ **89/89**.

**E10 — Bubble layout μετά από cold restart (WON'T FIX)**
- Μετά από cold restart το `MessageBubble` κρατά λάθος layout· navigate-away-and-back το διορθώνει (το `dispose()` καθαρίζει το cache).
- **Καταρρίφθηκε:** η αρχική θεωρία ότι το `_obtainBubble` cache κάνει identity skip. Το `build()` καλείται κανονικά (ίδιο `identity`, `screenW`/`textScale`/`bubbleMaxWidth` σταθερά σε όλα τα builds). Τα δύο attempts (ValueKey, αφαίρεση cache) **αναιρέθηκαν**.
- Επόμενη κατεύθυνση: ListView reconciliation, parent constraints, `MediaQuery` propagation.
- **🚫 23/11/2026 — μη εφαρμόσιμο:** τα `MessageBubble`/`ChatMessagesList` **δεν υπάρχουν** στο `lib/` (η λειτουργία μηνυμάτων αφαιρέθηκε)· παραμένει μόνο το `MessageService` (snackbars — E15). Δεν υπάρχει διαδρομή χρήστη που να αναπαράγει το bug → **WON'T FIX**.
- Πλήρες ιστορικό ελέγχων: [`oldsessions/09-bubble-layout-cache-bug.md`](oldsessions/09-bubble-layout-cache-bug.md).

**E11 — Μεταφορές με διαγραμμένο λογαριασμό (FIXED)**
- Το `_deleteAccount` κρύβει μόνο τα docs με `account_id == uuid`. Σε μεταφορά, το άλλο σκέλος έχει `account_id` = **peer** λογαριασμό και δείχνει πίσω με `transfer_peer_account_id` → μένει ενεργό.
- Αποτέλεσμα: το ποσό παραμένει στο peer υπόλοιπο χωρίς «ταιριαστό» σκέλος· δεν υπάρχει έλεγχος ακεραιότητας.
- Επηρεάζει και προγραμματισμένες μεταφορές (`scheduled_transactions_service`).
- Εντοπίστηκε κατά τον έλεγχο του E7· **δεν** διορθώνεται εκεί.
- **Πλήρες scope (απόφαση Session 18):** (1) cascade ακύρωση ζεύγους + αντιστροφή υπολοίπων με την **ίδια** σημασιολογία όπως η διαγραφή μεταφοράς, (2) συμμετρική επαναφορά με marker `annulled_by_account_deleted`, (3) έλεγχος ακεραιότητας στον executor (skip + log — **όχι** `execution_failed`, γιατί ο διάλογος του `home_page` είναι blocking).
- **Κανόνες:** ολοκληρωμένο ζεύγος → κρύψιμο 2 legs + 2 deltas· εκκρεμές → κρύψιμο 2 legs, 0 deltas· μερικό → κρύψιμο μόνο του ενεργού, 0 deltas, **χωρίς** marker. Ένα ζεύγος = **ένα** batch· deltas **ανά chunk** (σωστό retry)· λογαριασμός τελευταίος· μετράμε **writes** (όχι docs).
- **Επαναφορά:** τα marked legs εξαιρούνται από τη γενική επαναφορά· ζεύγος επανέρχεται μόνο αν 2 legs, **και τα δύο** με marker, έγκυρο σχήμα και ενεργό peer· deltas μόνο για ολοκληρωμένα· chunking ≤499 (κλείνει και **E13**).
- **Αρχεία:** `account_delete_guard.dart` (pure πλάνο), `transactions_actions_service.dart` (+2 μέθοδοι I/O), `accounts_page.dart` (preflight + φραγή offline E24), `account_duplicate_service.dart` (restore), `scheduled_transactions_service.dart` (integrity guard). **0 νέα αρχεία κώδικα.**
- **Indexes/rules:** καμία αλλαγή· όλες οι νέες αναγνώσεις είναι equality-only (το E17 δεν το μπλόκαρε).
- **Έκδοση:** `2.2.0+6` (νέο προαιρετικό πεδίο → MINOR, `DESIGN.md` §1.5.3).
- **✅ Διορθώθηκε 21/11/2026 (`2.2.0+6`):** `account_delete_guard.dart` (πλάνο + chunks + restore units), `transactions_actions_service.dart` (`previewAccountDelete` / `applyAccountDeletePlan`), `accounts_page.dart` (preflight + διάλογος με επίπτωση + φραγή offline E24), `scheduled_transactions_service.dart` (peer πεδία + `_isTransferPairIntact`), `account_duplicate_service.dart` (συμμετρική επαναφορά + chunking E13). Tests: `account_delete_guard_test.dart` 8→26. `flutter analyze` καθαρό, `flutter test` 115/115.
- **✅ Device test 21/11/2026 (POCO X3, `demo@yahoo.com`):** ολοκληρωμένο ζεύγος 200 → ακύρωση + επιστροφή (A 1.000→800, B 700 μετά την επαναφορά)· εκκρεμές ζεύγος 50 → 0 deltas· offline φραγή. Λεπτομέρειες: `device test/README.md` § E11.

**E12 — Budget με διαγραμμένο λογαριασμό (FIXED)**
- `budget_page.dart:712–721` → `accountName = acc?.name` = `null` όταν ο λογαριασμός διαγραφεί· η ετικέτα πέφτει στο `?? 'Όλοι'` (`:100, 809, 906`).
- Το `calculateSpentAmount` φιλτράρει `deleted == false` → το budget δείχνει «Όλοι» με `spent = 0`, ενώ είναι δεσμευμένο σε άλλο λογαριασμό.
- Mislabel + λάθος ποσό, χωρίς crash.
- **✅ Διορθώθηκε 21/11/2026 (`2.3.0+7`):** το `getAccountByUuid` ψάχνει πλέον σε **όλους** τους μη διαγραμμένους (`_accounts`, μαζί με αρχειοθετημένους και legacy `is_active=false`) → το όνομα εμφανίζεται σωστά. Το `spent = 0` παραμένει **ορθό** για όσους είχαν ήδη διαγραφεί (οι κινήσεις τους διαγράφηκαν)· με την αρχειοθέτηση (**E26**) το πρόβλημα δεν ξαναδημιουργείται.

**E13 — Restore >500 κινήσεις (FIXED)**
- `account_duplicate_service.dart:121–130`: ένα `batch` για όλες τις κινήσεις του λογαριασμού → αποτυγχάνει πάνω από 500 εγγραφές.
- Υπάρχει ήδη chunking pattern στο `database_cleanup_service.dart:428,491`.
- **✅ Έκλεισε με το E11 (21/11/2026):** chunking ≤499 και στο restore (βλ. E11, «Επαναφορά»).

**E14 — Restore μετά τον cleanup (FIXED 23/11/2026)**
- Ο cleanup διαγράφει οριστικά soft-deleted κινήσεις μετά από 30 ημέρες (`database_cleanup_service.dart:473–499`) αλλά **δεν** αγγίζει `accounts`.
- Άρα «Με Υπόλοιπο» επαναφέρει τον λογαριασμό χωρίς ιστορικό· το `current_balance` μένει ως είχε → πιθανή ασυμφωνία με το ιστορικό.
- **✅ Διορθώθηκε 23/11/2026 (`2.3.4+11`):** η επαναφορά **δεν** εμπιστεύεται το αποθηκευμένο υπόλοιπο. Το πλάνο υπολογίζει απόλυτα `targetBalance = initial_balance + κινήσεις που μετράνε` (κανόνας `AccountBalanceRules`, σε cents) και η προεπισκόπηση δείχνει **X → Y**· αν δεν βρεθεί ιστορικό, το λέει ρητά («Δεν βρέθηκε ιστορικό προς επαναφορά») αντί να υπονοεί πλήρη επαναφορά. Επιπλέον, η επαναφορά γράφει **νέο `updated_at`** στα legs → νέο παράθυρο 30 ημερών για τον cleanup. **Καμία** εικασία τύπου «purged» (θα ήταν ψευδής μετά το E26).

**E15 — MessageService ανενεργό (FIXED 25/11/2026)**
- `core/services/message_service.dart` (offline-aware snackbars + a11y) είχε **1** call site (`main.dart` → `showSyncComplete`) και αυτό **no-op**: ο μετρητής `_pendingOperations` αυξανόταν μόνο μέσα στο `show()`, που είχε 0 κλήσεις → το μήνυμα «Συγχρονισμός ολοκληρώθηκε» δεν εμφανίστηκε ποτέ, σε καμία έκδοση.
- Επιπλέον το `onSyncComplete` πυροδοτούσε σε **κάθε** offline→online μετάβαση (ανεξάρτητα από εκκρεμείς εγγραφές) — άρα ούτε «αληθινό» θα ήταν το πλήθος.
- Οι οθόνες χρησιμοποιούν άμεσα `SnackBar` (181 σε 27 αρχεία) — βλ. L11 για το υπόλοιπο χρέος. **✅ Κλείστηκε 27/11/2026 (`2.3.14+21`):** 0 άμεσα `SnackBar(` στο `lib/`.
- **✅ Διορθώθηκε 25/11/2026 (χωρίς version bump — καμία αλλαγή συμπεριφοράς):**
  - διαγράφηκαν `core/services/message_service.dart`, `core/widgets/biometric_gate.dart`, `services/recurring_notifications_service.dart` και η αχρησιμοποίητη `OfflineBanner` (το `OfflineAppBarChip` έμεινε, αρχείο → `offline_appbar_chip.dart`) — L6 κλειστό
  - αφαιρέθηκε το `onSyncComplete` από το `ConnectivityService` και το callback/`dispose` από το `main.dart` (το `MyApp` είναι πλέον `StatelessWidget`)
  - αφαιρέθηκαν τα σχολιασμένα `generateAhead` (`app_start.dart`) και το κενό `try` (`login_page.dart`)
  - η ιδέα «offline → θα συγχρονιστεί» καταγράφηκε στο **E61** (INFO)
  - gates: `flutter analyze` 0/0/0 · `flutter test` **260/260**

**E16 — Transaction edit με διαγραμμένο λογαριασμό (FIXED)**
- `transaction_edit_sheet.dart:85` κρατά `_accountId` από το tx· το dropdown (`:235`) δεν περιέχει διαγραμμένους → orphan τιμή.
- Σχετίζεται με E11 (μεταφορές) αλλά αφορά οποιαδήποτε κίνηση.
- **✅ Διορθώθηκε 21/11/2026 (`2.3.0+7`):** το dropdown προσθέτει τον **επιλεγμένο** λογαριασμό ακόμη κι αν είναι αρχειοθετημένος/ανενεργός (ίδιο fix στο `input_budget_page`) → τέλος το assertion `items == value`.

**E17 — Indexes file vs deployed (FIXED 23/11/2026)**
- Το `firestore.indexes.json` είχε **3** indexes, ενώ το deployed είχε **7**· έλειπαν `account_id+deleted+date ASC`, `category_id+deleted+date ASC`, `deleted+date ASC`, `deleted+date DESC`.
- Κίνδυνος: deploy θα πρότεινε διαγραφή των 4 → σιωπηλές αποτυχίες (budgets 0,00 €, graf_6 κενό, Κινήσεις λογαριασμού από cache, executor `[]`).
- **✅ Διορθώθηκε 23/11/2026:** mirror **7/7** (CLI matcher: 7/7 MATCH, 0 deletions/creations)· guard `firestore_indexes_test.dart` (3 tests)· deploy no-op (7 READY, ίδια `createTime`, ίδιο ruleset `76aa78a0…`).
- Legacy D3 (`category_id`) / D7 (`user_id`) διατηρήθηκαν σκόπιμα (κανένα τρέχον query· ρίσκο σε παλιούς clients) — βλ. `DESIGN.md` §6.3.
- Rules: deployed = repo (57=57 semantic) → κλείνει το (α).

**E18 — Peer path μη idempotent (INFO)**
- `deleteTransaction` peer path (`transactions_actions_service.dart:367–406`) αντιστρέφει πάντα τα 2 υπόλοιπα χωρίς να ελέγχει `deleted` του peer· το group path (`:482–490`) φιλτράρει.
- **Απόφαση:** δεν διορθώνεται — ο έλεγχος απαιτεί ανάγνωση peer, που θα χαλούσε το offline-safe μονοπάτι (`:366`). Μετά το E11 η εφαρμογή δεν παράγει μισά ζεύγη.

**E19 — Ανάσταση κινήσεων χρήστη (FIXED 23/11/2026)**
- `restoreAccountWithBalance` (`account_duplicate_service.dart:112–130`) επαναφέρει **όλες** τις `deleted` κινήσεις του λογαριασμού, άρα και όσες διέγραψε ο χρήστης μεμονωμένα.
- Με το E11 καλύπτεται **μόνο** το τμήμα των ζευγών μεταφορών (marker + έλεγχος σχήματος)· οι μεμονωμένες κινήσεις παραμένουν → χρειάζεται χωριστή σημασιολογία (π.χ. `deleted_by`).
- **✅ Διορθώθηκε 23/11/2026 (`2.3.4+11`):** **απορρίφθηκε** νέο πεδίο `deleted_by` (legacy-only πρόβλημα· μετά το E26 δεν παράγονται νέα τέτοια δεδομένα). Ο κανόνας είναι πλέον καθαρός και ζει στο `core/utils/account_restore_policy.dart`: επανέρχεται **μόνο** ό,τι ακύρωσε η διαγραφή — **ολοκληρωμένα, έγκυρα ζεύγη μεταφορών** με marker `annulled_by_account_deleted`· κίνηση χωρίς marker ή εκκρεμές ζεύγος **μένει κρυφή** (με αιτία στο μήνυμα). Οι peers παίρνουν **μόνο** το ακριβώς αντίστροφο του delta της διαγραφής, ανά chunk (≤499 writes, ποτέ σπασμένο ζεύγος).
- **Ροή:** offline φραγή (0 reads) → 4 reads (`Source.server`) → πλάνο/προεπισκόπηση → **επανέλεγχος** πριν τη γραφή (ματαίωση αν άλλαξε το πλάνο) → chunks → **τελευταίο ατομικό batch** (`deleted:false`, `is_active:true`, `archived_at` delete, απόλυτο `current_balance`).
- **«Χωρίς Υπόλοιπο»:** κρύβει **όλα** τα ορατά legs, καθαρίζει markers, μηδενίζει αρχικό/τρέχον → 0 = 0 + τίποτα ορατό.
- **Αρχεία:** `core/utils/account_restore_policy.dart` (νέο, καθαρό), `core/services/account_restore_service.dart` (νέο, I/O), `services/account_duplicate_service.dart` (διάλογος + 3-κατάστατο + ανεκτική ανάγνωση), `core/services/connectivity_service.dart` (`isConfirmedOffline`), `core/utils/account_delete_guard.dart` (`targetIsVisible` — E32), `presentation/screens/accounts/accounts_page.dart`.
- **Tests:** `account_restore_policy_test.dart` (νέο, 23) + `account_delete_guard_test.dart` 36→38 → **178/178**, `flutter analyze` καθαρό.
- **Indexes/rules:** καμία αλλαγή (4 equality reads μόνο single-field· owner-only rules χωρίς field validation).
- **Περιορισμός:** L27 (παράθυρο read→write) — μετριάζεται από τον επανέλεγχο (D11).

**E20 — Επαναϋπολογισμός υπολοίπου (FIXED 22/11/2026)**
- **Πραγματικό αίτιο (όχι «έκλεισε η εφαρμογή 3 μέρες» — το startup εκτελεί πρώτα τις ληξιπρόθεσμες):**
  1. Φίλτρο `date < αύριο` + «Άμεση Εκτέλεση» με μελλοντική ημερομηνία → η κίνηση έχει **ήδη** αφαιρεθεί από το υπόλοιπο, αλλά ο recalc δεν τη βλέπει → το υπόλοιπο «φουσκώνει».
  2. Εκκρεμείς που **δεν** εκτελέστηκαν (ανεπαρκές υπόλοιπο → `execution_failed`, σπασμένο ζεύγος μεταφοράς) μετριούνταν σαν να είχαν εφαρμοστεί.
  3. Offline: `get()` με `serverAndCache` επιστρέφει κενό/μερικό cache χωρίς σφάλμα (E24) → λάθος εγγραφή.
  4. Καμία στρογγυλοποίηση σε cents· διπλό πάτημα = 2 writes· γενικό μήνυμα σφάλματος.
- **Λύση:** κανόνας **κατάστασης** (όχι ημερομηνίας): μετράει ό,τι έχει ήδη εφαρμοστεί — `!(is_scheduled && !is_executed)` και όχι `deleted`. Ο κανόνας ζει στο `core/utils/account_balance.dart` και **μοιράζεται** με το `account_delete_guard.dart` (μηδέν διπλότυπα). Ο υπολογισμός γίνεται σε cents.
- **I/O:** 1 ανάγνωση λογαριασμού + 1 query **μόνο** `account_id` (τα `deleted`/`is_scheduled` ελέγχονται σε Dart — E6) + 1 εγγραφή **τελευταία** μέσω της υπάρχουσας `AccountsProvider.updateAccountBalance` (παύει να είναι νεκρή — E22). Φραγή offline με το υπάρχον `_isOfflineConfirmed`.
- **UI:** ενημερωτικός διάλογος, scrollable, `PopScope` + loading (κανένα διπλό πάτημα), σύνοψη πριν→μετά + πλήθη εξαιρεθέντων, σωστός ενικός/πληθυντικός.
- **Αρχεία:** `core/utils/account_balance.dart` (νέο), `core/utils/account_delete_guard.dart`, `providers/accounts_provider.dart`, `presentation/screens/accounts/accounts_page.dart`, `test/unit/core/utils/account_balance_test.dart` (20 tests).
- **Περιορισμός:** L27 (παράθυρο read→write).
- **Έκδοση:** `2.3.2+9` (PATCH).
- **✅ Device test 22/11/2026 (POCO X3):** 6/6 σενάρια — (α) άμεση έξοδος 300,00 € με **μελλοντική** ημερομηνία → recalc «ήδη σωστό (11.700,00 €)» (με τον παλιό κανόνα θα γύριζε σε 12.000)· (β) **εκκρεμής** προγραμματισμένη 500,00 € → εξαιρείται· (γ) **offline** → «Ο επανυπολογισμός απαιτεί σύνδεση στο internet», καμία εγγραφή· (δ) χαλασμένο υπόλοιπο 99.999,00 € → «99.999,00 € → 11.700,00 € (39 κινήσεις). Εξαιρέθηκαν 1 εκκρεμής (επίδραση -500,00 €)», REST `current_balance=11700`· (ε) text scale 1.45 χωρίς overflow· (στ) διπλό πάτημα → ένα μήνυμα. Στοιχεία: `device test/README.md` § E20, screenshots `e20_*`.

**E21 — Cache fallback no-op (INFO)**
- `_getQueryWithCacheFallback` (`:836–839`) & `_getDocWithCacheFallback` (`:887–890`) καλούν **μόνο** `get()`· τα σχόλια περί fallback δεν ισχύουν. Το offline δουλεύει λόγω `persistenceEnabled` (`main.dart:65–68`).

**E22 — Νεκρές μέθοδοι υπολοίπου (FIXED)**
- Αρχικό εύρημα: `applyLocalBalanceDelta` & `updateAccountBalance` → **0** call sites· το `DESIGN.md` §3.3 ανέφερε μόνο τη δεύτερη.
- **✅ Διορθώθηκε 23/11/2026 (`2.3.7+14`):** η `updateAccountBalance` είναι **ενεργή** (τη χρησιμοποιεί ο επανυπολογισμός E20)· αφαιρέθηκε μόνο η νεκρή `applyLocalBalanceDelta` (~37 γρ., 0 call sites σε `lib/`/`test/`) και το §3.3 ενημερώθηκε. Καμία αλλαγή συμπεριφοράς.

**E23 — Διπλές γραμμές scheduled transfer (INFO)**
- `getScheduledTransactions` (`scheduled_transactions_service.dart:665–682`) επιστρέφει **2 γραμμές** ανά εκκρεμή μεταφορά (μία ανά leg).

**E24 — Offline διαγραφή με ατελή cache (FIXED)**
- Το default `Source.serverAndCache` επιστρέφει offline **κενό/μερικό** `QuerySnapshot` **χωρίς exception**. Άρα το `_deleteAccount` (`accounts_page.dart:1293–1299`) μπορεί να κρύψει μόνο τον λογαριασμό και να αφήσει **ενεργές** κινήσεις (αόρατες μόνο επειδή ο λογαριασμός κρύφτηκε)· με το E11 το ίδιο αφήνει **ενεργό peer σκέλος**.
- **Διόρθωση (στο πλαίσιο E11):** φραγή διαγραφής όταν `ConnectivityService.isInitialized && isOffline`, με σαφές μήνυμα. Το service είναι ήδη provider (`main.dart:83–85`, `connectivity_service.dart:27–29`).
- **✅ Device test 21/11/2026:** airplane mode → «OFFLINE» → διαγραφή → κόκκινο snackbar «Η διαγραφή λογαριασμού απαιτεί σύνδεση στο internet», καμία εγγραφή (`device test/screenshots/e11_79_offline_blocked.png`).

**E25 — Επαναφορά εκκρεμούς ζεύγους (INFO)**
- Μετά από επαναφορά, εκκρεμές ζεύγος με παρελθούσα `scheduled_for_date` εκτελείται στον επόμενο έλεγχο — υπάρχουσα συμπεριφορά για **όλες** τις εκκρεμείς κινήσεις, όχι νέα παρενέργεια.

**E26 — Διαγραφή λογαριασμού μηδενίζει το σύνολο (FIXED)**
- Σενάριο: A=1.500, B=2.000, σύνολο 3.500· διαγραφή A → 1.500, γιατί η διαγραφή κρύβει **όλες** τις κινήσεις του A και αντιστρέφει το peer σκέλος (E11).
- **Λύση:** η διαγραφή επιτρέπεται **μόνο** όταν ο λογαριασμός δεν έχει κινήσεις **και** budgets· σε κάθε άλλη περίπτωση → **αρχειοθέτηση** (`is_active=false` + `archived_at`), χωρίς να αγγίζεται καμία κίνηση.
- **Διακριτικό:** `countsInTotal = isActive || archivedAt != null` → οι legacy `is_active=false` **χωρίς** marker μένουν εκτός (μηδέν migration, ίδιο σύνολο).
- **Φραγές:** τελευταίος ενεργός λογαριασμός (όπως E7)· εκκρεμείς προγραμματισμένες κινήσεις (ο executor δεν ελέγχει `is_active`, άρα δεν πρέπει να μείνουν εκκρεμείς).
- **Αρχεία:** `account_delete_guard.dart` (καθαρή απόφαση + `pendingLegUuids` με 0 επιπλέον reads), `account_totals.dart` (νέο, ένα σημείο αλήθειας για το σύνολο), `accounts_provider.dart`, `transactions_actions_service.dart` (`archiveAccount` / `restoreArchivedAccount`, 1 write), `accounts_page.dart`, `input_budget_page.dart`, `transaction_edit_sheet.dart`, `graf_4_page.dart`.
- **Έκδοση:** `2.3.0+7` (προαιρετικό νέο πεδίο → MINOR).
- **✅ Device test 21/11/2026:** 12/12 σενάρια στο POCO X3 — σύνολο 17.560,00 € αμετάβλητο μετά την αρχειοθέτηση, διαγραφή «καθαρού» λογαριασμού OK, offline αρχειοθέτηση + sync OK, φραγή εκκρεμούς OK. Εύρημα: λάθος ενικός («1 εκκρεμείς») → διορθώθηκε + test (131/131). Στοιχεία: `device test/README.md` § E26, screenshots `e26_*`.

**E27 — graf_4 αγνοεί τις εξαιρέσεις (FIXED)**
- Αρχική περιγραφή (διόρθωση): το `graf_4_page.dart` χρησιμοποιούσε `accountsProvider.accounts` **πριν** το E26· μετά το E26 χρησιμοποιεί `allAccounts` + `countsInTotal` (ενεργοί + αρχειοθετημένοι, εκτός legacy `is_active=false`), αλλά **χωρίς** τις εξαιρέσεις του χρήστη.
- Οι εξαιρέσεις ζούσαν μόνο στο State της `accounts_page` (`excluded_accounts_{uid}`) → δύο διαφορετικά «Σύνολα» στην ίδια εφαρμογή.
- **✅ Διορθώθηκε 22/11/2026 (`2.3.3+10`):** οι εξαιρέσεις μεταφέρθηκαν στον `AccountsProvider` (`excludedAccountUuids`, `isExcludedFromTotal`, `setExcludedFromTotal` — idempotent, ποτέ δεν πετάει)· φορτώνονται μία φορά ανά σύνδεση από το **ίδιο** κλειδί (μηδέν migration). Σελίδα Λογαριασμών και `graf_4` καλούν το ίδιο `AccountTotals` με το ίδιο set· το γράφημα απέκτησε σωστό κενό state («Όλοι οι λογαριασμοί είναι εξαιρεμένοι») και ανακοίνωση πλήθους εξαιρεθέντων. Καμία εγγραφή Firestore, καμία νέα ανάγνωση.
- **Περιορισμός (L28):** τοπική προτίμηση ανά συσκευή· αρχειοθετημένος + εξαιρεμένος λογαριασμός δεν έχει checkbox επανένταξης (μόνο «Επαναφορά»).
- **Tests:** 152/152 (`account_totals_test.dart` +1: «όλοι εξαιρεμένοι → κενή λίστα, σύνολο 0»).
- **✅ Device test 22/11/2026:** 6/6 σενάρια στο POCO X3 (έκδοση `2.3.3+10`) — ίδιο σύνολο σε Λογαριασμούς/γράφημα (17.260 → 14.760 → 17.260), persistence μετά από restart, «όλοι εξαιρεμένοι» → 0,00 € + σωστό κενό state, μηδέν εγγραφές Firestore. Στοιχεία: φάκελος `device test/` (δεν υπάρχει πλέον στο repo), screenshots `e27_*`.

**E28 — Αρχειοθετημένοι λογαριασμοί στις αναφορές περιόδου/tags (FIXED)**
- Η κάρτα «Λογαριασμοί» σε `stats_page.dart:1114,1237` και `tag_stats_page.dart:1169,1439,1466` τροφοδοτείται από `accountsP.accounts` (μόνο ενεργοί) → οι κινήσεις αρχειοθετημένου λογαριασμού **δεν μπορούν να επιλεγούν** στο φίλτρο.
- Είναι φίλτρο επιλογής (checkbox ανά λογαριασμό), **όχι** άθροισμα → καμία σχέση με E27.
- **Διόρθωση:** ενιαία λίστα `[...accountsP.accounts, ...accountsP.archivedAccounts]` σε sync επιλογών **και** κάρτα (0 νέα reads)· ετικέτα «Αρχειοθετημένος» στον υπότιτλο· legacy `is_active=false` χωρίς `archived_at` μένουν εκτός (όπως στα σύνολα).
- Ο βρόχος `removeWhere` πρέπει να χρησιμοποιεί την ίδια λίστα, αλλιώς πετάει τους αρχειοθετημένους σε κάθε rebuild.
- **✅ Διορθώθηκε 22/11/2026 (`2.3.1+8`):** ενιαία λίστα `accounts + archivedAccounts` σε sync και κάρτα (0 νέα reads)· ετικέτα «· Αρχειοθετημένος» στον υπότιτλο· device test στη συσκευή (επιλογή αρχειοθετημένου σε αναφορά περιόδου & tags).

**E29–E33 — Διορθώσεις στην επαναφορά (FIXED 23/11/2026, `2.3.4+11`)**

- **E29 (`archived_at`):** αν ο λογαριασμός ήταν αρχειοθετημένος πριν διαγραφεί, η επαναφορά άφηνε το `archived_at` → `countsInTotal` τον μετρούσε **και** ως ενεργό **και** ως αρχειοθετημένο. Τώρα η ενεργοποίηση γράφει `archived_at: FieldValue.delete()` στο ίδιο τελευταίο batch.
- **E30 (markers):** τα `annulled_by_account_deleted` έμεναν στα legs → ο έλεγχος ακεραιότητας (`_isTransferPairIntact`) και μια νέα διαγραφή έβλεπαν «ήδη ακυρωμένο» ζεύγος. Τώρα τα markers καθαρίζονται **μαζί** με την επαναφορά (`FieldValue.delete()`)· στο «Χωρίς Υπόλοιπο» καθαρίζονται **όλοι** οι markers που δείχνουν στον λογαριασμό, **χωρίς** αλλαγή `updated_at`.
- **E31 (strict casts):** το `AccountModel.fromFirestore` και το `doc.data()['name'] as String` πετούσαν σε legacy docs (π.χ. `name` όχι String). Η επαναφορά χρησιμοποιεί **ανεκτική** ανάγνωση (`_text`/`_amount`) και **δεν** περνά από το factory.
- **E32 (guard):** το `decide` συγκρίνει `provider.accounts.length` (μόνο ενεργοί) με τον στόχο· για **αρχειοθετημένο** στόχο το μέτρημα ήταν λάθος (1 ενεργός + αρχειοθετημένος στόχος → «τελευταίος»). Προστέθηκε `targetIsVisible` (default `true` = καμία αλλαγή για ενεργούς)· 1 call site.
- **E33 (διάλογος):** κάθε `false` από τον έλεγχο ονόματος έκλεινε τον διάλογο δημιουργίας — και η **ακύρωση** της επαναφοράς. Τώρα `CreateAccountOutcome { proceed, closeDialog, keepDialog }`: μόνο `closeDialog` κλείνει, η ακύρωση/αποτυχία κρατά τον διάλογο ανοιχτό με τα δεδομένα του χρήστη.

**E34 — Batch reuse στο cleanup (FIXED 23/11/2026)**
- `database_cleanup_service.dart` κρατούσε **ένα** `WriteBatch` και το ξαναχρησιμοποιούσε μετά το `commit()` → το επόμενο `batch.delete()` πετάει, το catch επιστρέφει 0 και καθαρίζονται μόνο τα πρώτα 500 docs.
- **✅ Διορθώθηκε (`2.3.5+12`):** ο καθαρισμός ξαναγράφτηκε γύρω από **ένα** chunked helper (`CleanupPolicy.chunk` + **νέο** `WriteBatch` ανά chunk ≤499). Κάθε εργασία επιστρέφει **τι έχει πραγματικά committed** + τυχόν σφάλμα (χωρίς exception), ώστε να συνεχίζει στις υπόλοιπες.
- **Αρχεία:** `core/utils/database_cleanup_policy.dart` (νέο, καθαρό Dart), `core/services/database_cleanup_service.dart` (I/O), `presentation/screens/options/database_cleanup_page.dart` (UI).
- **Tests:** `database_cleanup_policy_test.dart` (νέο, 41) → **219/219**, `flutter analyze` καθαρό.
- **Indexes/rules:** **καμία** αλλαγή· μόνο single-field equality + client-side φίλτρο ηλικίας.
- **Περιορισμοί:** L31 (queued writes mid-run), L32 (όνομα κατηγορίας σε scheduled).

**E35 — Chunked διαγραφή χωρίς own delta (INFO)**
- `transactions_actions_service.dart:1012–1015`: στο single-batch μονοπάτι η διαγραφή εφαρμόζει και το delta του ίδιου λογαριασμού (`:975–982`)· στο chunked (>499) γράφει μόνο `deleted: true`. Άρα το αποθηκευμένο υπόλοιπο μεγάλων legacy λογαριασμών ήταν εξ ορισμού ασυνεπές.
- **Ουδετεροποιείται** πλήρως από το απόλυτο υπόλοιπο της επαναφοράς (D1) — δεν χρειάζεται αλλαγή στη διαγραφή.

**E36 — Offline αναζήτηση διαγραμμένου ονόματος (INFO)**
- `account_duplicate_service.dart:72–78`: το query τρέχει στην cache· offline με ελλιπή cache μπορεί να επιστρέψει κενό → παράκαμψη του διαλόγου επαναφοράς και δημιουργία νέου λογαριασμού. Είναι συνεπές με το offline-first μονοπάτι δημιουργίας· δεν αλλάζει.

**E37 — Λάθος διαδρομή υποκατηγοριών (FIXED 23/11/2026)**
- Ο καθαρισμός διάβαζε `users/{uid}/subcategories` (δεν υπάρχει· rules το αρνούνται) → το `catch` επέστρεφε 0 και οι υποκατηγορίες **δεν** καθαρίζονταν ποτέ.
- **✅** Πλέον διάβασμα **nested** `users/{uid}/categories/{id}/subcategories` (χωρίς `collectionGroup` — οι rules δεν το επιτρέπουν), ανά κατηγορία.

**E38 — Hard delete κατηγορίας χωρίς cascade (FIXED 23/11/2026)**
- Η διαγραφή κατηγορίας άφηνε πίσω τις υποκατηγορίες της ως ορφανά docs.
- **✅** Πριν από κάθε κατηγορία μπαίνουν **όλες** οι υποκατηγορίες της στο ίδιο chunk plan (πάντα πριν τη μητρική).

**E39 — Soft-deleted υπενθυμίσεις/budgets (FIXED 23/11/2026)**
- Τα queries είχαν `where('deleted', isEqualTo: false)` → ό,τι είχε ήδη soft-deleted έμενε για πάντα.
- **✅** Ανάγνωση χωρίς `where` (πιάνει και legacy docs χωρίς πεδίο `deleted`) + κανόνας ηλικίας `updated_at` (fallback `created_at`) μόνο για soft-deleted. Χωρίς ημερομηνία → **δεν** διαγράφεται.

**E40 — Oil tank: διπλό commit (FIXED 23/11/2026)**
- `commit()` μέσα στον βρόχο (`% 500`) και **δεύτερο** `commit()` στο τέλος → `StateError` και το `settings/oil_tank` δεν έφευγε ποτέ· τα σφάλματα καταπίνονταν (`return deleted`).
- **✅** `oil_purchases` με chunked helper + `settings/oil_tank` σε **ξεχωριστό** (νέο) batch· το σφάλμα επιστρέφεται ως μερικό αποτέλεσμα. Το `oil_page` ξαναδημιουργεί defaults όταν λείπει το doc.

**E41 — Positional indexing στην προεπισκόπηση (FIXED 23/11/2026)**
- Το `Future.wait` έχτιζε λίστα **με συνθήκες** και μετά διάβαζε `results[0..5]` → αν έλειπε μεσαία επιλογή, τα πλήθη μετατοπίζονταν (π.χ. budgets στο `notificationsCount`).
- **✅** Κάθε εργασία έχει **δική της** μεταβλητή· καμία θέση δεν εξαρτάται από τις υπόλοιπες.

**E42 — Παλιά πλήθη στον διάλογο (FIXED 23/11/2026)**
- Ο διάλογος επιβεβαίωσης χρησιμοποιούσε το `_preview` που μπορεί να είχε υπολογιστεί πριν αλλάξει ο χρήστης slider.
- **✅** Πριν από **κάθε** επιβεβαίωση γίνεται **φρέσκια** προεπισκόπηση· αν είναι κενή → ενημερωτικό μήνυμα, χωρίς διάλογο.

**E43 — Χωρίς offline gate (FIXED 23/11/2026)**
- Offline, κάθε `Source.server` read πετούσε, το `catch` γύριζε 0 → «Επιτυχής Καθαρισμός» με 0 διαγραφές.
- **✅** Φραγή με `ConnectivityService.isConfirmedOffline` πριν από προεπισκόπηση/εκτέλεση + μήνυμα (`CleanupPolicy.offlineMessage`) + `OfflineAppBarChip` στη μπάρα.

**E44 — Καταπνιγμένα σφάλματα (FIXED 23/11/2026)**
- Κάθε εργασία είχε `try/catch → 0` και το report έλεγε πάντα `success: true`.
- **✅** `CleanupOutcome {complete, partial, cancelled}`· μετά από αποτυχία **συνεχίζει** στις υπόλοιπες, κρατά τα committed πλήθη και εμφανίζει ποιες εργασίες απέτυχαν.

**E45 — Έξοδος/αλλαγές κατά την εκτέλεση (FIXED 23/11/2026)**
- Δεν υπήρχε `PopScope` και τα checkboxes/sliders έμεναν ενεργά όσο έτρεχε ο καθαρισμός.
- **✅** `PopScope(canPop: !isRunning)` με μήνυμα + `onChanged: null` σε επιλογές/sliders όσο εκτελείται.

**E46 — Parser ημερομηνιών (FIXED 23/11/2026)**
- Το `_parseTimestamp` του cleanup δεχόταν μόνο `Timestamp`/`String` (τα models δέχονται και `int` millis) → legacy docs αγνοούνταν σιωπηλά.
- **✅** `CleanupPolicy.parseTimestamp`: `Timestamp` / `DateTime` / `int` millis / ISO string.

**E47 — Διπλός slider κατηγοριών (FIXED 23/11/2026)**
- Δύο tiles («Κατηγορίες», «Υποκατηγορίες») έγραφαν την **ίδια** `_categoriesDays` → κινούσες το ένα, άλλαζε και το άλλο.
- **✅** Ενιαίο tile «Κατηγορίες & Υποκατηγορίες» (μία εργασία, ένα slider), όπως είχε εγκριθεί.

**E48 — Όνομα κατηγορίας σε scheduled (INFO)**
- Μετά από hard delete κατηγορίας, το `ScheduledTransactionsService.getCategoryName/getSubcategoryName` επιστρέφει «Άγνωστη Κατηγορία/Υποκατηγορία». Οι **ζωντανές** κινήσεις δείχνουν ήδη «Χωρίς κατηγορία» (τα providers φιλτράρουν `deleted == false`).
- **Απόφαση:** αποδεκτό — μόνο ετικέτα σε προγραμματισμένες· καμία διόρθωση (L32).

**E49 — Queued writes mid-run (INFO)**
- Με `persistenceEnabled: true`, αν χαθεί η σύνδεση **μέσα** στην εκτέλεση, τα `batch.commit()` δεν πετούν· μπαίνουν σε ουρά και εφαρμόζονται αργότερα. Η αναφορά μπορεί να δείξει μερικό αποτέλεσμα ενώ οι διαγραφές θα εφαρμοστούν.
- **Απόφαση:** αποδεκτό (L31) — αφορά δεδομένα που ο χρήστης έχει ήδη επιλέξει να διαγραφούν· η offline φραγή καλύπτει την **έναρξη**.

**E50 — Καμία επαναξιολόγηση μετά το φρέσκο preflight (FIXED 23/11/2026)**
- Το `_handleDeleteAccount` έκανε δεύτερο preflight πριν τη γραφή, αλλά **δεν** επαναξιολογούσε το `AccountDeleteGuard.decide`· αν στο μεταξύ προέκυπταν κινήσεις/budgets, η διαγραφή προχωρούσε σιωπηλά.
- **✅** Μετά το φρέσκο πλάνο γίνεται `decide` με τα νέα πλήθη· αν δεν βγαίνει `delete` (ή αν `budgetsUnknown`) → ματαίωση με «Τα δεδομένα άλλαξαν…» / «Σφάλμα ανάγνωσης…» και **καμία εγγραφή**.

**E51 — Ανενεργά budgets αόρατα (INFO)**
- Ο listener του `BudgetsProvider` φιλτράρει `deleted=false & is_active=true`· η σελίδα Προϋπολογισμών δεν δείχνει ποτέ ανενεργά. Το gate διαγραφής (L26) τα μετρά πλέον από το server, αλλά η **ορατότητα** παραμένει περιορισμένη.
- **Απόφαση:** δεν αλλάζει τώρα — καμία οθόνη δεν τα χρειάζεται· αν ζητηθεί, ξεχωριστή φάση (SPoT στον provider).

**E52 — Legacy budgets χωρίς `is_active`/`deleted` (INFO)**
- Docs χωρίς `is_active` δεν επιστρέφονται από το query (`isEqualTo: true`)· docs χωρίς `deleted` επίσης. Το `BudgetModel` τα θεωρεί ενεργά/μη διαγραμμένα, άρα υπάρχει ασυμφωνία model ↔ query.
- **Απόφαση:** το gate (L26) τα μετρά **συντηρητικά** (`deleted != true`) → αρχειοθέτηση αντί διαγραφής· ο καθαρισμός τα purga με βάση το `end_date`.

**E53 — Εύθραυστο parsing budget (LOW)**
- `budget_model.dart:71/80`: `user_id as String`, `amount as num` (χωρίς null-tolerance) → ένα legacy/ημιτελές doc ρίχνει **όλο** τον listener σε error state (`_onBudgetsChanged` catch).
- **Απόφαση:** δεν αγγίζεται τώρα· ο μετρητής του L26 διαβάζει raw maps, άρα δεν κληρονομεί το πρόβλημα. Αν εμφανιστεί, διόρθωση στο model με defaults.

**E54 — «Οι 0 κινήσεις» στον διάλογο αρχειοθέτησης (FIXED)**
- Όταν ο λογαριασμός έχει μόνο budgets (καμία κίνηση), ο διάλογος έγραφε «Οι **0** κινήσεις και το υπόλοιπο … διατηρούνται».
- **✅ Διορθώθηκε 23/11/2026 (`2.3.7+14`):** `0` → «Καμία κίνηση· το υπόλοιπο … διατηρείται» (σωστός ενικός/πληθυντικός για 0/1/N).

**E55 — Windows artifact στο git (FIXED 26/11/2026)**
- Το `assets/icons/subcategories/expense/desktop.ini` ήταν **tracked** (`git ls-files`), δημιουργήθηκε από τον Explorer σε Windows. Δεν επηρέαζε build ή runtime, αλλά επειδή το `pubspec.yaml` δηλώνει ολόκληρο τον φάκελο `assets/icons/subcategories/expense/`, το αρχείο **συμπεριλαμβανόταν στο APK**.
- **✅ Διόρθωση:** `git rm` (αφαίρεση από index + δίσκο) + γραμμή `desktop.ini` στο `.gitignore` (αναγεννιέται από τον Explorer χωρίς να ξαναμπαίνει στο repo)· ενημέρωση `DESIGN.md` §3.1 (277 → 276 αρχεία). Καμία αλλαγή κώδικα/έκδοσης· backups: `backups/2026-11-26_e55/`.

**E56 — 72 info deprecations: `material.dart` → `material_ui` (FIXED 25/11/2026)**
- **Αίτιο:** από τη Flutter 3.47 το Material αποσπάστηκε από το SDK σε ξεχωριστό πακέτο· το `package:flutter/material.dart` είναι `@Deprecated` (→ `package:material_ui/material_ui.dart`). Κάθε import έβγαζε 1 info, μαζί με τους 2 deprecated localization delegates του `main.dart` = **72 info** (70 αρχεία).
- **✅ Διόρθωση:** `material_ui: ^1.11.1` στο `pubspec.yaml` (transitive `cupertino_ui` 1.1.7)· `dart fix --apply --code=migrate_design_widgets` → **70 imports** σε 70 αρχεία· `main.dart`: `localizationsDelegates: GlobalMaterialLocalizations.delegates` (καλύπτει Material + Cupertino + Widgets) και αφαίρεση του πλέον άχρηστου import `flutter_localizations`.
- **Έλεγχος legacy εξαρτήσεων:** `fl_chart` (χρησιμοποιεί `Theme.of` μόνο στο `CandlestickChart`, που δεν χρησιμοποιούμε), `responsive_framework` (`Theme.of(context).platform` — σωστό fallback), `flutter_phoenix`/`nested` (καμία χρήση Material) → **κανένα** conflict τύπων (δύο αντίγραφα Material classes) και καμία ανάγκη για `MaterialUiCompatibilityBridge` (άλλωστε είναι deprecated).
- **Επαλήθευση:** `flutter analyze` → **No issues found** (0/0/0)· `flutter test` → **238/238**· `build apk --debug` ✅ · `build web --release` ✅ · `build windows --release` ✅.
- **Καμία** αλλαγή σε λογική/Firestore/έκδοση (`2.3.7+14` παραμένει)· backups: `backups/2026-11-25-material-ui/`.

**E57 — Χαλασμένη περίοδος γραφήματος (FIXED 25/11/2026)**
- **Εύρημα (smoke test POCO X3, release):** η κάρτα «Έσοδα / Έξοδα» έδειχνε `Τρέχουσα: ╬£╬«╬╜╬▒╧é` αντί `Μήνας`. Το accessibility tree επιβεβαίωσε ότι η **αποθηκευμένη** τιμή (`graf1_period_<uid>`) ήταν UTF-8 bytes διαβασμένα ως **CP437** (`CE 9C CE AE CE BD CE B1 CF 82`), δηλαδή πρόβλημα δεδομένων παλιάς εγκατάστασης — όχι κώδικα ή localization (καμία ένδειξη σε analyze/test/build/logcat).
- **Επίπτωση:** λάθος ετικέτα· η τιμή δεν ταίριαζε με τις επιλογές, άρα τα γραφήματα έπεφταν στο προεπιλεγμένο εύρος και η «Προβολή γραφημάτων» δεν έδειχνε επιλεγμένη περίοδο.
- **✅ Διόρθωση:** νέο `core/utils/period_prefs.dart` (`PeriodPrefs`): `isValid` (γνωστές επιλογές + `Custom_YYYY-MM-DD_YYYY-MM-DD`), `repairEncoding` (CP437 → UTF-8, Latin-1/CP1252 → UTF-8, αποδοχή **μόνο** αν βγει έγκυρη περίοδος) και `load` που **ξαναγράφει** τη διορθωμένη τιμή (self-healing). Χρήση στα 2 σημεία ανάγνωσης: `general_view_page` (5 γραφήματα) και `view_option_page`.
- **Επαλήθευση:** `flutter analyze` → **No issues found**· `flutter test` → **251/251** (+13 `period_prefs_test.dart`, με το πραγματικό χαλασμένο string)· `flutter build apk --debug` ✅· καμία αλλαγή σε Firestore/έκδοση· backups: `backups/2026-11-25-e57-period-repair/`.

**E58 — Αρχικοποιήσεις εκτός δοχείου σφάλματος (FIXED 25/11/2026, `2.3.10+17`, commit `5cd74c3`)**
- Πριν: το `themeProvider.initialize()`, το `NotificationsService().initialize()` και το `ConnectivityService()` εκτελούνταν **πριν** το `try` της εκκίνησης → εξαίρεση ή κόλλημα = uncaught exception/κενή οθόνη, χωρίς «Σφάλμα Αρχικοποίησης» και κουμπί επανάληψης.
- Διόρθωση: `main()` = `WidgetsFlutterBinding.ensureInitialized()` + `try { _startApplication() } catch { runApp(ErrorApp(onRetry: _startApplication)) }`· νέο `prepareStartup()` (`lib/main.dart:63`) τρέχει theme (όριο **4s**) και notifications (όριο **6s**) **best-effort** και δημιουργεί το `ConnectivityService` **μία φορά ανά διεργασία** (`??=`, `:95`) μέσα στη guarded ροή, ώστε σφάλμα εκεί να οδηγεί σε `ErrorApp` και το retry να μη διπλασιάζει listeners.
- Άδεια ειδοποιήσεων: `initialize({requestPermissions = false})` στην εκκίνηση + δημόσιο `requestPermissions()` που καλείται **μετά το πρώτο frame** από το `SplashScreen` (`unawaited`), ώστε η εκκίνηση να μην περιμένει διάλογο του λειτουργικού.
- Επαλήθευση: 5 νέα unit tests (`test/unit/core/startup/prepare_startup_test.dart`)· `flutter test` **260/260**· `flutter analyze` **No issues found**· device POCO X3: cold start online/offline χωρίς κενή οθόνη, logcat FATAL/Null check 0 (`device test/E58_E59_device_tests.md`).

**E59 — `Phoenix` χωρίς χρήση (FIXED 25/11/2026, `2.3.10+17`, commit `5cd74c3`)**
- Πριν: μετά το L18 το `Phoenix.rebirth` δεν καλούνταν πουθενά → wrapper `Phoenix` (`main.dart:172` πριν την αφαίρεση) + εξάρτηση `flutter_phoenix` (`pubspec.yaml:40`) ήταν νεκρός κώδικας.
- Διόρθωση: αφαιρέθηκαν και τα δύο — το `MyApp.build` επιστρέφει απευθείας το `MaterialApp`· `pubspec.lock` έχασε μόνο το `flutter_phoenix` (−8 γραμμές, το transitive `nested` προέρχεται από άλλο πακέτο).
- Επαλήθευση: `flutter analyze` 0/0/0, `flutter test` 260/260, release APK + device smoke (rotation χωρίς crash, `Phoenix` 0 στο logcat).

**E60 — `DebugConfig` σιωπηλό σε όλα τα builds (🚫 WON'T FIX 27/11/2026)**
- `_debug = false` σταθερό (`lib/core/utils/debug_config.dart:6`) → `DebugConfig.print`/`startup` **δεν τυπώνουν τίποτα**, άρα και τα logs του L18 hardening / E58 είναι σιωπηλά. Το `isDebug` επηρεάζει και το `FirebaseFirestore.setLoggingEnabled` (`main.dart:169`).
- Καμία επίπτωση σε λειτουργία· αν χρειαστεί διάγνωση, η αλλαγή της γραμμής σε `true` γίνεται **τοπικά** (δεν μπαίνει σε commit) ή προτείνεται διακόπτης ανά build (`kDebugMode` ή `--dart-define`).
- **Απόφαση χρήστη (27/11/2026):** κλείσιμο ως **🚫 WON'T FIX** — μένει ως έχει· καμία αλλαγή κώδικα.

**E61 — Κεντρικό μήνυμα συγχρονισμού (🚫 WON'T FIX 26/11/2026)**
- Δεν είναι bug αλλά ιδέα: μετά την αφαίρεση του `MessageService` (E15) κανένα σημείο του κώδικα δεν παράγει μήνυμα συγχρονισμού (έλεγχος 26/11/2026: `waitForPendingWrites` / `onSyncComplete` / «Συγχρονισμός ολοκληρώθηκε» → **0** αναφορές· μόνο debug log `hasPendingWrites` στο `notifications_provider.dart:125`).
- **Απόφαση (Session 36, κεφ. 40): διαγραφή, όχι αναβίωση** — η ένδειξη offline καλύπτεται από το `OfflineAppBarChip` και τις φραγές `isConfirmedOffline`. Αν ποτέ ζητηθεί κεντρικό μήνυμα, απαιτείται **νέα 4-βηματική πρόταση** (θέση, χρόνος, όριο `waitForPendingWrites()`) και νέο ID.

**L23 — Μη ταυτοποιήσιμος peer (🚫 WON'T FIX 26/11/2026)**

- **Τι ήταν:** αν το peer σκέλος δεν ταυτοποιηθεί (αποτυχία ανάγνωσης group, leg χωρίς `transfer_group_id`, group με 0 ή >1 ενεργά legs, άκυρο σχήμα), η διαγραφή λογαριασμού κρύβει **μόνο** το ενεργό σκέλος, χωρίς marker → δεν επανέρχεται. Αμυντικό κενό, όχι ροϊκό bug (`account_delete_guard.dart:240–286`· η κανονική ροή καλύπτεται από E11).
- **Read-only έλεγχος 26/11/2026** (admin ανάγνωση Firestore, μόνο GET — καμία εγγραφή): **6 χρήστες / 2.312 κινήσεις / 146 transfer legs / 73 groups**. Έλεγχοι: leg χωρίς group id, group με ≠2 ενεργά legs, peer ανύπαρκτο/διαγραμμένο/άλλο group, άκυρο σχήμα, `account_id` που δεν υπάρχει, scheduled transfer χωρίς peer+group → **όλα 0**.
- **Ανά χρήστη:** `aristos62@yahoo.com` 67 groups (66 πλήρη, 1 πλήρως διαγραμμένο) · `demo@yahoo.com` 6 groups (2 πλήρη, 4 πλήρως διαγραμμένα) · οι υπόλοιποι 4 χρήστες 0 transfer legs. **0 προβληματικά groups παντού** — τα «πλήρως διαγραμμένα» ζεύγη είναι κανονικές διαγραφές, όχι μισά ζεύγη.
- **Απόφαση χρήστη (26/11/2026):** κλείσιμο ως **🚫 WON'T FIX** — το fail-closed guard κρίνεται **υπερβολή** (κανένα πραγματικό περιστατικό· η κανονική ροή καλύπτεται από E11). Καμία αλλαγή κώδικα, καμία επισκευή δεδομένων, κανένα version bump.

**E66 — L11: κεντρικός presenter μηνυμάτων (✅ FIXED 27/11/2026)**

- **Τι είναι:** 89 άμεσα `SnackBar(...)` σε 28 αρχεία, 5 `hideCurrentSnackBar`, 12 `SnackBarBehavior.fixed`, 1 `SnackBarAction` — χωρίς ενιαίο χρόνο/χρώμα/a11y. Παράλληλα εμφανίζονται raw τεχνικά σφάλματα (`e.toString()`, `e.message`, `provider.error`, `snapshot.error`) και αρκετά dialog validation είναι snackbar αντί inline.
- **Στόχος:** `MessagePolicy` (3/5/6s, semantic χρώματα, contrast, πλάτος 560 σε >600px) + `AppMessenger` (ουρά ανά `ScaffoldMessengerState`, replace μόνο μη-persist) + `UserMessageException`/allowlist + inline validation + guard test.
- **Εμβέλεια:** 28 αρχεία UI + `auth_service.dart`/`main.dart`/`app_start.dart`· νέα `user_message_exception.dart`, `message_policy.dart`, `app_messenger.dart`· tests.
- **Αποτέλεσμα (27/11/2026):** 89/89 sites → `AppMessenger`· **0** άμεσα `SnackBar(` στο `lib/`· `MessagePolicy` (3/3/5/6s, semantic χρώματα + contrast, πλάτος 560, `fromError`/`fromProvider` allowlist)· inline validation σε λογαριασμούς, κατηγορίες, tags, oil και notification· αφαίρεση 5 `hideCurrentSnackBar` και 6 διπλών `announce` δίπλα σε snackbar· guard v2 (D10, 5 tests). `flutter analyze` 0/0/0, **331/331** tests.
- **Post-commit έλεγχος (27/11/2026):** βρήκε **E77–E83** — 2 regressions (E77, E78), raw σφάλματα μέσω providers/μεταβλητών (E79, E80), ελλιπές inline validation (E81), κενό του guard (E82) και άκυρο device test (E83). **Όλα διορθώθηκαν** 27/11/2026· τα docs με **E84**.
- **Device test (27/11/2026):** ✅ νέο release `2.3.14+21` (89 MB) → POCO X3 (`9593c01e`, `versionCode=21`)· footer «Έκδοση 2.3.14 (build 21)»· E81 inline validation (κενό όνομα κατηγορίας, χωρίς αποθήκευση) ✅· επιβεβαιώθηκαν από τον χρήστη και οι ροές E77/E78/E79/E80.
- **Commit:** `7ed135e` — E77–E84 + docs.
- **Κατάσταση:** ✅ FIXED 27/11/2026.

**E67 — L37: contrast helper με threshold (✅ FIXED 27/11/2026, `2.3.15+22`)**

- **Τι ήταν:** `ColorsUI.getAccessibleTextColor` (`ui_tokens.dart:279` πριν) επέλεγε `textPrimaryLight/Dark` με βάση luminance > 0.5 → καμία εγγύηση 4.5:1 (π.χ. warning `#ED6C02` → ανοιχτό κείμενο ~3.1:1· μεσαίο γκρι → ~3.5:1).
- **Διόρθωση:** νέο `ColorsUI.minContrastRatio = 4.5`· η μέθοδος δοκιμάζει **και** τα δύο tokens του theme και επιστρέφει όποιο περνά (το καλύτερο, αν περνούν και τα δύο)· αν **κανένα** δεν φτάνει το όριο, πέφτει σε καθαρό black/white — το max των δύο είναι πάντα ≥ 4.58:1. Η εγγύηση αφορά **αδιαφανές** background (τεκμηριώνεται στο doc comment).
- **Νεκρή έκφραση:** αφαιρέθηκε το `fg.withValues(alpha: 0.78);` (`stats_page.dart:1707` πριν) — το αποτέλεσμα πετιόταν (και θα **χαμήλωνε** την αντίθεση αν ανατίθετο).
- **Tests:** `ui_tokens_test.dart` 4 → **9** (λευκό/μαύρο, warning light, μεσαίο γκρι με fallback, sweep 256 αποχρώσεων γκρι ≥ 4.5:1) → σύνολο **336/336**, `flutter analyze` 0/0/0.
- **Επίπτωση:** μηδενική οπτική αλλαγή στα 2 call sites (`stats_page.dart:1706`, `tag_stats_page.dart:2103`) — τα tokens περνούν ήδη και το `fg` δεν φτάνει σε ορατό στοιχείο (βλ. E85).
- **Έκδοση:** `2.3.15+22` (PATCH — UI/a11y fix· BUILD για το device test).

**E85 — E67 follow-ups (🚫 WON'T FIX 27/11/2026)**

- **(α) Αδρανές `fg`:** στις κάρτες «Περίληψη Επιλογών» (`stats_page`, `tag_stats_page`) το `fg` περνά μόνο σε `IconTheme.merge`/`DefaultTextStyle.merge`, αλλά **κάθε** εσωτερικό `Text`/`Icon` ορίζει δικό του χρώμα (`cPrimary`, `cText2`) → κανένα ορατό στοιχείο δεν το χρησιμοποιεί. Άρα το E67 είχε μηδενική πραγματική επίπτωση στον χρήστη.
- **(β) Ημιδιαφανές background:** τα 2 call sites περνούν `cPrimary.withValues(alpha: 0.08)` (light) — ο υπολογισμός γίνεται στα RGB χωρίς ανάμειξη με το υπόβαθρο. Ακίνδυνο σήμερα λόγω (α)· ο περιορισμός τεκμηριώνεται στο doc comment του helper.
- **Απόφαση χρήστη (27/11/2026):** κλείσιμο ως **🚫 WON'T FIX** — καμία ορατή επίπτωση, δεν αξίζει αλλαγή κώδικα.

**E68 — `accounts_page`: raw `provider.error` στην οθόνη (FIXED 27/11/2026)**

- **Τι είναι:** `accounts_page.dart:1809` περνά `accountsProvider.error` στην `_buildErrorState`· η μέθοδος (γραμμές 1964-1989) το εμφανίζει αυτούσιο σε `Semantics.label: 'Σφάλμα φόρτωσης: $error'` (γραμμή 1970) και `Text(error, ...)` (γραμμή 1989).
- **Γιατί μετράει:** παραβιάζει τον κανόνα «ποτέ raw `provider.error`»· το `label:` θα το πιάσει ο guard test του L11 (D10).
- **Προτεινόμενη διόρθωση (μετά το L11):** γενικό σταθερό μήνυμα στην οθόνη, raw μόνο σε `DebugConfig.print`· αφαίρεση της παραμέτρου `error` από την `_buildErrorState`.
- **Κατάσταση:** ✅ FIXED 27/11/2026 — διορθώθηκε στο τέλος του L11.

**E69 — `change_password_page`: raw `$e` σε page-level error (FIXED 27/11/2026)**

- **Τι είναι:** `change_password_page.dart:137-142` — το γενικό `catch (e)` θέτει `final msg = 'Σφάλμα: $e';` και το εμφανίζει αυτούσιο (`setState(() => _error = msg)` + `announceError(msg)`).
- **Γιατί μετράει:** raw τεχνικό σφάλμα προς χρήστη, εκτός του κεντρικού presenter.
- **Προτεινόμενη διόρθωση (μετά το L11):** `MessagePolicy.fromError(e, action: 'αλλαγής κωδικού')` (ή σταθερό μήνυμα) — όχι raw interpolation.
- **Κατάσταση:** ✅ FIXED 27/11/2026 — διορθώθηκε στο τέλος του L11.

**E70 — `options_page`: raw `e`/`stackTrace` σε page-level error (FIXED 27/11/2026)**

- **Τι είναι (4 σημεία):**
  - `1043` `_errorMessage = 'Σφάλμα φόρτωσης: ${e.toString()}'` → `Text(_errorMessage!)` (1137-1141)
  - `1081` `_errorMessage = 'Αποτυχία αποθήκευσης: ${e.toString()}'` → ίδιο
  - `1894` `_error = 'LOAD ERROR:\n$e\n\nSTACK:\n$st'` → `Text(_error!)` (2050, διάλογος βιομετρικών)
  - `1964` `_error = 'Σφάλμα βιομετρικών: $e'` → ίδιο
- **Γιατί μετράει:** raw τεχνικό σφάλμα και stack trace προς χρήστη· παραβιάζει τον κανόνα «ποτέ raw `e`».
- **Προτεινόμενη διόρθωση (μετά το L11):** σταθερό μήνυμα στην οθόνη, raw μόνο σε `DebugConfig.print` (το `DebugConfig` υπάρχει ήδη στο αρχείο).
- **Κατάσταση:** ✅ FIXED 27/11/2026 — διορθώθηκε στο τέλος του L11.

**E71 — `oil_page`: raw `e` σε page-level error (FIXED 27/11/2026)**

- **Τι είναι (2 σημεία):**
  - `118` `_errorMessage = 'Σφάλμα φόρτωσης: ${e.toString()}'`
  - `173` `_errorMessage = 'Αποτυχία αποθήκευσης: ${e.toString()}'`
  - Εμφάνιση: `Text(_errorMessage ?? 'Άγνωστο σφάλμα')` (541).
- **Γιατί μετράει:** raw τεχνικό σφάλμα προς χρήστη, εκτός του κεντρικού presenter.
- **Προτεινόμενη διόρθωση (μετά το L11):** σταθερό μήνυμα στην οθόνη, raw μόνο σε `DebugConfig.print` (υπάρχει ήδη στο αρχείο).
- **Κατάσταση:** ✅ FIXED 27/11/2026 — διορθώθηκε στο τέλος του L11.

**E72 — `database_cleanup_page`: raw `e` σε snackbar helpers (FIXED 27/11/2026)**

- **Τι είναι (3 σημεία):** `580` `_showError('Σφάλμα προεπισκόπησης: $e')`, `600` ίδιο, `633` `_showError('Σφάλμα καθαρισμού: $e')`· το `_showError` (845-861) το εμφανίζει αυτούσιο σε snackbar.
- **Γιατί μετράει:** raw τεχνικό σφάλμα προς χρήστη μέσω βοηθητικής μεθόδου (δεν το πιάνει ο guard του D10, γιατί δεν υπάρχει `Text(` στο call site).
- **Προτεινόμενη διόρθωση (μετά το L11):** `MessagePolicy.fromError(e, action: ...)` σε κάθε call site, με το raw μόνο σε `DebugConfig.print`.
- **Κατάσταση:** ✅ FIXED 27/11/2026 — διορθώθηκε στο τέλος του L11.

**E73 — `user_details_option`: raw `e` σε page-level error (FIXED 27/11/2026)**

- **Τι είναι (2 σημεία):** `77` `_errorMessage = 'Σφάλμα φόρτωσης: ${e.toString()}'`, `117` `_errorMessage = 'Αποτυχία αποθήκευσης: ${e.toString()}'`· εμφάνιση σε `Text(_errorMessage!)` (176).
- **Γιατί μετράει:** raw τεχνικό σφάλμα προς χρήστη, εκτός του κεντρικού presenter.
- **Προτεινόμενη διόρθωση (μετά το L11):** σταθερό μήνυμα στην οθόνη, raw μόνο σε `DebugConfig.print`.
- **Κατάσταση:** ✅ FIXED 27/11/2026 — διορθώθηκε στο τέλος του L11.

**E74 — `app_start.dart`: raw `e.toString()` στην οθόνη εκκίνησης (FIXED 27/11/2026)**

- **Τι είναι:** `app_start.dart:195` `_error = e.toString().replaceFirst('Exception: ', '')`· εμφανίζεται ως `message: ... _error!` στο `StartupErrorView` (312) και ανακοινώνεται αυτούσιο (198-200).
- **Γιατί μετράει:** raw τεχνικό σφάλμα προς χρήστη στην πιο κρίσιμη οθόνη (αποτυχία εκκίνησης).
- **Προτεινόμενη διόρθωση (μετά το L11):** σταθερό μήνυμα στην οθόνη/ανακοίνωση, raw μόνο στο `DebugConfig.print` που ήδη υπάρχει (192).
- **Κατάσταση:** ✅ FIXED 27/11/2026 — διορθώθηκε στο τέλος του L11.

**E75 — `delete_account_page`: raw `$e`/`e.code` στον διάλογο αποτυχίας (FIXED 27/11/2026)**

- **Τι είναι (4 σημεία):** `188` `announceError('Σφάλμα διαγραφής: ${e.code}')`, `194` `Text('Αποτυχία διαγραφής λογαριασμού: ${e.code}')`, `207` `announceError('Σφάλμα διαγραφής: $e')`, `213` `Text('Αποτυχία διαγραφής λογαριασμού: $e')`.
- **Γιατί μετράει:** raw τεχνικό σφάλμα/κωδικός προς χρήστη· τα 194/213 τα πιάνει ο guard test του D10.
- **Προτεινόμενη διόρθωση (μετά το L11):** σταθερό μήνυμα σε Text/announce, raw μόνο σε `DebugConfig.print`.
- **Κατάσταση:** ✅ FIXED 27/11/2026 — διορθώθηκε στο τέλος του L11.

**E76 — `change_password_page`: τεχνικό `e.code` στο default (FIXED 27/11/2026)**

- **Τι είναι:** `_mapAuthError` (143-155), default `return 'Αποτυχία αλλαγής κωδικού (${e.code})';` → εμφανίζεται σε `_error`.
- **Γιατί μετράει:** αγγλικός τεχνικός κωδικός προς χρήστη.
- **Προτεινόμενη διόρθωση (μετά το L11):** σταθερό μήνυμα, `e.code` μόνο σε `DebugConfig.print`.
- **Κατάσταση:** ✅ FIXED 27/11/2026 — διορθώθηκε στο τέλος του L11.

**E77 — L11 regression: χάθηκαν τα ειδικά μηνύματα εκκίνησης & αλλαγής κωδικού (✅ FIXED 27/11/2026)**

- **Τι είναι:** `app_start.dart:100-108` και `:126` πετούν σκέτο `Exception('...')`· το γενικό `catch` (`:205-214`) δείχνει πάντα «Αποτυχία φόρτωσης στοιχείων». Το ίδιο και `change_password_page.dart:102`, `:107-110` → `catch` `:133-138` → generic.
- **Αιτία:** το `UserMessageException` ορίστηκε και ελέγχεται στο `MessagePolicy.fromError`, αλλά **δεν πετιέται πουθενά** στο `lib/`.
- **Γιατί μετράει:** regression του L11· χάνονται τα μηνύματα του E65 (offline fail-closed / βιομετρικό).
- **Διόρθωση (27/11/2026):** `app_start.dart` → 3 `throw const UserMessageException(...)` + `MessagePolicy.fromError(e, action: 'φόρτωσης στοιχείων')` στο catch· `change_password_page.dart` → 2 `throw const UserMessageException(...)` (το catch ήδη χρησιμοποιεί `fromError`). Νέο guard test στο `l11_guard_test.dart`.
- **Κατάσταση:** ✅ FIXED 27/11/2026 — `flutter analyze` 0/0/0, **329/329** tests.

**E78 — Persistent info μήνυμα προγραμματισμένων κινήσεων (✅ FIXED 27/11/2026)**

- **Τι είναι:** `home_page.dart:137-144` — `AppMessenger.info(..., actionLabel: 'ΟΚ', onAction: () {})`.
- **Αιτία:** `MessagePolicy.build` (`message_policy.dart:72`) θέτει `persist = hasAction`· το μήνυμα δεν έκλεινε ποτέ και (λόγω `app_messenger.dart:139-142`) τα επόμενα περίμεναν.
- **Διόρθωση (27/11/2026):** `persist: false` στην κλήση → info 3s, με το «ΟΚ» να παραμένει για άμεσο κλείσιμο. Η συμπεριφορά `persist:false` + action καλύπτεται ήδη από `message_policy_test` και `app_messenger_test` (δεν προστέθηκε duplicate test).
- **Κατάσταση:** ✅ FIXED 27/11/2026 — `flutter analyze` 0/0/0, **329/329** tests.

**E79 — Providers: raw `e.toString()` στο `error` (✅ FIXED 27/11/2026)**

- **Τι είναι:** `accounts_provider.dart:269/305`, `budgets_provider.dart:132/141`, `categories_provider.dart:309/432`, `notifications_provider.dart:140/148`, `tags_provider.dart:204`, `transactions_provider.dart:216/294` — το `_error`/`_errorStates` έπαιρνε raw `e.toString()`/`msg`. (Το `categories_provider.dart:343` κρατά το raw **μόνο** τοπικά για τον έλεγχο `permission-denied`.)
- **Γιατί μετράει:** κάθε οθόνη που δείχνει `provider.error` (categories, tags, tag selector, transaction entry, charts) εκθέτει τεχνικό κείμενο.
- **Διόρθωση (27/11/2026):** 11 σημεία → σταθερό ελληνικό μήνυμα ανά provider («Αποτυχία φόρτωσης λογαριασμών/προϋπολογισμών/κατηγοριών/ειδοποιήσεων/ετικετών/συναλλαγών. Δοκιμάστε ξανά.»). Το raw παραμένει μόνο στο `DebugConfig.print`· ο έλεγχος `permission-denied` χρησιμοποιεί την τοπική `msg`. Χωρίς `dart format` στα αρχεία, για να μη δημιουργηθεί θόρυβος σε μη-formatted κώδικα.
- **Κατάσταση:** ✅ FIXED 27/11/2026 — `flutter analyze` 0/0/0, **329/329** tests.

**E80 — Raw σφάλματα σε UI sinks (✅ FIXED 27/11/2026)**

- **Τι ήταν:** `unit_converter_page.dart:483/521/657` (το `:521` έδειχνε κυριολεκτικά `$e`), `transactions_show_page.dart:165`, `scheduled_transactions_page.dart:78` (`snapshot.error`), `stats4_budget_page.dart:419`, `transaction_entry_page.dart:122/170`, `expense_categories_page.dart:69/141`, `income_categories_page.dart:68`, `tags_management_page.dart:188`, `tag_selector_widget.dart:112/520`, `login_page.dart:260/302`, `auth_service.dart:247`.
- **Διόρθωση (27/11/2026):**
  - Σταθερά ελληνικά μηνύματα: unit converter (3), transactions_show, stats4, scheduled.
  - `transaction_entry`: `MessagePolicy.actionError('φόρτωσης λογαριασμών/κατηγοριών')`.
  - Categories pages: αφαίρεση της παραμέτρου `error` από το `_buildErrorState`· σταθερό «Δοκιμάστε ξανά αργότερα.»
  - Tags: `MessagePolicy.fromProvider(...)` σε banner, tag selector και announcement.
  - `auth_service`: τα 3 `throw Exception(mapFirebaseError(e))` → `UserMessageException(...)`· default → σταθερό «Αποτυχία ελέγχου ταυτότητας. Δοκιμάστε ξανά.»
  - `login_page`: οι δύο `catch` → `MessagePolicy.fromError(...)`· «Οι κωδικοί δεν ταιριάζουν» → `UserMessageException`. Το `SchemaBlockedException` εξακολουθεί να περνά το φιλικό του `message` αυτούσιο (όπως πριν).
  - `transactions_show_page`: `String? _error` → `bool _hasError` (η οθόνη δεν δείχνει πια το κείμενο).
  - Raw μόνο σε `DebugConfig.print`· το `AccessibilityService.announceError` δεν άλλαξε (παίρνει ήδη φιλικό μήνυμα από τους callers).
- **Κατάσταση:** ✅ FIXED 27/11/2026 — `flutter analyze` 0/0/0, **329/329** tests.

**E81 — Inline validation σε διαλόγους (✅ FIXED 27/11/2026)**

- **Τι ήταν:** `edit_category_dialog.dart:340` και `current_level_card.dart:122`: `AppMessenger.warning` με page context → το μήνυμα έβγαινε πίσω από το barrier του διαλόγου και το πεδίο δεν μαρκάρονταν. `tags_management_page.dart:589-594` (και το αντίστοιχο edit dialog): κενό όνομα → μόνο `announceError`. `notification_edit_dialog.dart:229-311`: message/stop-condition validations μόνο announcements.
- **Διόρθωση (27/11/2026):**
  - `edit_category_dialog`: `errorText: _nameError` + καθαρισμός στο `onChanged`· κενό όνομα → inline + `announceError`.
  - `current_level_card`: `StatefulBuilder` με `heightError` στο `errorText`· άκυρος αριθμός → inline + `announceError`.
  - `tags_management_page` (create **και** edit): `nameError` στο `_TagFormContent` (`errorText`/`onNameChanged`)· κενό όνομα → inline + `announceError`.
  - `notification_edit_dialog`: `errorText: _messageError` στο μήνυμα· `_stopError` με ορατό μήνυμα (`_buildStopErrorText`) στην ενότητα τερματισμού· καθαρισμός σε αλλαγή ημερομηνίας/mode. Η «ώρα στο παρελθόν» είχε ήδη ορατό διάλογο και έμεινε ως έχει.
  - Αφαιρέθηκαν τα `AppMessenger` imports από τα 2 αρχεία που δεν τα χρειάζονται πλέον.
- **Tests:** νέο source-guard στο `l11_guard_test.dart` («E81: inline validation στους διαλόγους»).
- **Κατάσταση:** ✅ FIXED 27/11/2026 — `flutter analyze` 0/0/0, **330/330** tests.

**E82 — Guard D10: κενό μέσω μεταβλητής (✅ FIXED 27/11/2026)**

- **Τι ήταν:** `test/unit/core/messaging/l11_guard_test.dart`: έλεγχος μόνο στην ίδια γραμμή με `Text(`/`content:`/`label:`/`hintText:`. Περνούσαν `_error = e.toString();` + `Text(_error)`, `Text(error)`, `'${snapshot.error}'`, `Text(provider.error)`.
- **Διόρθωση (27/11/2026):**
  - **Taint tracking** ανά αρχείο: συλλέγονται οι μεταβλητές που παίρνουν raw έκφραση (`e.toString()`, `$e`, `${provider.error}`, `snapshot.error` κ.λπ.) και ελέγχεται αν φτάνουν σε sink — ακόμη και σε επόμενες γραμμές (block μέχρι 8 γραμμές).
  - **`.error` unwrapped:** `Text(accountsProvider.error)`, `${snapshot.error}`, `.error.toString()` → παράβαση.
  - **Allowlist:** οι κλήσεις `MessagePolicy.fromError/fromProvider/actionError` αφαιρούνται πριν τον έλεγχο — τα σημεία του E80 δεν σημαίνονται.
  - **Fixtures αυτοελέγχου:** το test αποδεικνύει ότι πιάνει το παράδειγμα του E82 και ότι αφήνει ήσυχα τα `MessagePolicy` και τις φιλικές σταθερές.
  - Δεν έγινε heuristic «όνομα μεταβλητής περιέχει error»: θα σημάδευε τα νόμιμα `_errorMessage` (`input_budget_page`) και `_error` (`options_page`, `account_duplicate_service`) που κρατούν ήδη φιλικά μηνύματα.
- **Κατάσταση:** ✅ FIXED 27/11/2026 — `flutter analyze` 0/0/0, **331/331** tests.

**E83 — Άκυρο device test L11 (✅ FIXED 27/11/2026)**

- **Τι ήταν:** συσκευή POCO X3: `versionCode=20`, `versionName=2.3.13`· τοπικό APK `2.3.13` (build 03:56), ενώ `app_messenger.dart` δημιουργήθηκε 12:30. Άρα το build που δοκιμάστηκε **δεν περιείχε το L11**· το «device test ✅» αφαιρέθηκε από τα docs (E84).
- **Διόρθωση (27/11/2026):**
  - `flutter build apk --release` ✅ (89 MB, 17:17) — μόνο Kotlin/KGP warnings, κανένα error.
  - Εγκατάσταση σε POCO X3 (`9593c01e`) ✅ — `versionCode=21`, `versionName=2.3.14`· footer «Έκδοση 2.3.14 (build 21)» ✅· εκκίνηση χωρίς crash ✅.
  - **E81 σε συσκευή:** νέα κατηγορία με κενό όνομα → inline «Το όνομα δεν μπορεί να είναι κενό», ο διάλογος έμεινε ανοιχτός, δεν αποθηκεύτηκε τίποτα ✅. Επιστροφή στην Αρχική, δεδομένα ανέπαφα.
  - **E77/E78/E79/E80:** επιβεβαιώθηκαν από τον χρήστη στη συσκευή (φιλικά μηνύματα, χωρίς raw, χωρίς μόνιμο/μπλοκαριστό μήνυμα).
- **Κατάσταση:** ✅ FIXED 27/11/2026.

**E84 — Docs overstate (✅ FIXED 27/11/2026)**

- E66 → `🔵 OPEN (partial)`· «Σειρά εκκρεμοτήτων» → E77–E83· κεφ. 47: διορθώθηκε το «Χωρίς commit» (commits `11a6bf8`, `880d616`), αφαιρέθηκε το άκυρο device test και η φράση «raw μόνο σε logs»· `DESIGN.md` §11 L11 → partial.
  - **Μεταγενέστερη ενημέρωση (ίδια ημέρα, μετά το E83):** E66/L11 → ✅ FIXED, «Σειρά εκκρεμοτήτων» → καμία, test count → **331/331**, device test ✅ σε `2.3.14+21`.
- **Κατάσταση:** ✅ FIXED 27/11/2026 (docs-only, χωρίς version bump).

**E86 — SEC-005: πλήρης διαγραφή λογαριασμού (✅ FIXED 27/11/2026, `2.3.16+23`)**

- **Τι ήταν:** η ροή έγραφε μόνο `deleted:true` + `deleted_at` στο root doc και καλούσε `user.delete()`· καμία συλλογή κάτω από `users/{uid}` δεν διαγραφόταν (orphaned data μετά τη διαγραφή του Auth χρήστη). Σε `requires-recent-login` ο χρήστης έβλεπε μήνυμα χωρίς δυνατότητα συνέχισης.
- **Διόρθωση:** client cascade (`AccountDeletionService`) με σειρά marker → 12 συλλογές (υποκατηγορίες πριν τις κατηγορίες, chunks ≤499, timeout 20s) → root doc → `cancelAll` → `user.delete()`. Reauth-first με κωδικό· `requires-recent-login` → μία επανάληψη. Resume guard `UserDocOutcome.deletionPending` σε `AppStart` + σελίδα σύνδεσης («Συνέχισε τη διαγραφή»). Μερική αποτυχία → root μένει + retry χωρίς νέο login.
- **Αρχεία:** `core/utils/account_deletion_policy.dart` (νέο, καθαρό Dart), `core/services/account_deletion_service.dart` (νέο, I/O), `auth_service.dart`, `user_doc_policy.dart`, `app_start.dart`, `login_page.dart`, `delete_account_page.dart`.
- **Tests:** `account_deletion_policy_test.dart` (19) + `user_doc_policy_test.dart` 14→17 → **358/358**, `flutter analyze` 0/0/0.
- **Κατάσταση:** ✅ FIXED 27/11/2026.

**E87–E89 — Διάταξη γραφημάτων (✅ FIXED 28/11/2026, `2.3.17+24`)**

- **E87 (flash):** η `GeneralViewPage` χτιζόταν με `chartOrder = []` και φόρτωνε ασύγχρονα· το πρώτο καρέ έδειχνε μόνο το κουμπί «Επεξεργασία Διάταξης» και μετά τα γραφήματα αντικαθιστούσαν τη διάταξη. **Διόρθωση:** `ChartLayoutPrefs.loadWithin(uid)` στο `AppStart`/`LoginPage` (παράλληλα, όριο 500 ms) → `HomePage(initialChartLayout)` → `GeneralViewPage(initialLayout)`· η σελίδα κρατά κενό `Scaffold` μέχρι να είναι έτοιμη η διάταξη.
- **E88 (μετατόπιση ορατότητας):** το insert του `graf_7` πριν από το `graf_6` δεν μετακινούσε την αντίστοιχη ορατότητα, που συμπληρωνόταν στο τέλος, και η λάθος αντιστοίχιση γραφόταν μόνιμα. **Διόρθωση:** ο νέος reader ζευγαρώνει `(id, visible)` πριν από κάθε μετακίνηση και δεν γράφει σειρά/ορατότητα.
- **E89 (editor):** πιθανό `RangeError` όταν η ορατότητα ήταν μικρότερη από τη σειρά και λείπον γράφημα στην κορυφή λόγω `indexOf` = -1. **Διόρθωση:** ανάγνωση μέσω του ίδιου reader· οι εγγραφές του editor έμειναν αμετάβλητες.
- **Αρχεία:** `chart_layout_prefs.dart` (νέο), `general_view_page.dart`, `view_option_page.dart`, `home_page.dart`, `app_start.dart`, `login_page.dart`.
- **Tests:** `chart_layout_prefs_test.dart` (16) → **374/374**, `flutter analyze` 0/0/0.
- **Device tests:** ✅ POCO X3 (28/11/2026) — E87 cold start & login χωρίς flash, E88 migration/pairing χωρίς μετατόπιση, E89a/E89b editor χωρίς `RangeError`· cleanup/επαναφορά ✅ (`device test/E87_E88_device_tests.md`).
- **Κατάσταση:** ✅ FIXED 28/11/2026.

**SEC-005b — Ολοκλήρωση διαγραφής όταν αποτύχει το Auth delete (✅ FIXED 28/11/2026, `2.3.18+25`)**

- **Πρόβλημα:** το `deleteAccountData()` διαγράφει το root doc μετά το cascade· αν το `user.delete()` αποτύχει, δεν μένει marker. Το επόμενο login βλέπει «doc λείπει» και δημιουργεί νέο άδειο λογαριασμό αντί να συνεχίσει τη διαγραφή.
- **Διόρθωση:** νέο `AccountDeletionService.finalizeDeletion(report, deleteAuthUser)` — προϋπόθεση `report.isComplete` (αλλιώς δεν αγγίζει τίποτα, για να μη μείνουν ορφανές υποσυλλογές), root delete → Auth delete, και σε αποτυχία `_writeMarker()` ώστε η επόμενη σύνδεση να βρει `deleted:true` και να συνεχίσει.
- **UI:** διάλογος «Η διαγραφή δεν ολοκληρώθηκε» με «Συνέχισε τη διαγραφή»/«Κλείσιμο»· το «Κλείσιμο» αποσυνδέει και πηγαίνει στη σελίδα σύνδεσης. Οι ειδοποιήσεις ακυρώνονται **πριν** το root delete για μικρότερο παράθυρο.
- **Αρχεία:** `account_deletion_policy.dart`, `account_deletion_service.dart`, `delete_account_page.dart`, `login_page.dart`.
- **Tests:** `account_deletion_policy_test.dart` (19, επεκτάθηκε το test μηνυμάτων) → **374/374**, `flutter analyze` 0/0/0. Device tests POCO X3 ✅ (retry, close→re-login resume, light theme, release smoke `2.3.18+25`).
- **Περιορισμός:** αν η εφαρμογή κλείσει βίαια ανάμεσα στο root delete και την επανεγγραφή του marker, το πρόβλημα μπορεί να εμφανιστεί ακόμη· το παράθυρο είναι μικρό αλλά όχι μηδενικό.
- **Κατάσταση:** ✅ FIXED 28/11/2026.

**SEC-005c / SEC-006a / SEC-006b / E90–E92 — Ασφάλεια διαγραφής & διάλογοι (✅ FIXED 28/11/2026, `2.3.19+26`)**

- **SEC-005c:** το `_writeMarker()` είχε `.timeout` που **δεν** ακυρώνει το write → σε timeout η διαγραφή δήλωνε αποτυχία ενώ ο marker μπορούσε να γραφτεί αργότερα. **Διόρθωση:** `_writeMarkerConfirmed()` με `runTransaction` + `set(merge:true)` (δεν μπαίνει στην offline ουρά) και, σε timeout/σφάλμα, **server read** που επιβεβαιώνει το `deleted:true` πριν δηλωθεί αποτυχία. Ο restore marker του SEC-005b μένει queued επίτηδες.
- **SEC-006a:** κανένας listener στο root doc → δεύτερη συσκευή με παλιό cache συνέχιζε να γράφει μετά τη διαγραφή. **Διόρθωση:** `DeletionGuardPolicy` (pure) + `DeletionGuardService` (listener, μόνο server-confirmed snapshots) → `cancelAll` + `signOut` + πλοήγηση στη σύνδεση με μήνυμα· `suspend()`/`resume()` γύρω από τις ροές διαγραφής (σελίδα + resume login).
- **SEC-006b:** `firestore.rules` δεχόταν writes σε υποσυλλογές χωρίς έλεγχο γονέα. **Διόρθωση:** `parentActive()` (`exists` + `get().data.get('deleted', false) != true`) **μόνο σε `create`** σε όλες τις υποσυλλογές — τα delete μένουν ελεύθερα για το cascade, τα updates καλύπτονται από το not-found, τα batches δεν ξεπερνούν το όριο 20 access calls. Emulator tests `tools/rules_test/firestore.rules.test.js` (6/6 PASS).
- **E90:** ο διάλογος κωδικού έκλεινε με κενό κωδικό (info dialog) και το `trim()` αλλοίωνε κωδικούς. **Διόρθωση:** `AccountPasswordDialog` με inline `errorText`, παραμένει ανοιχτός, επιστρέφει **raw** κείμενο· το `trim()` μένει μόνο για τον έλεγχο κενού.
- **E91:** το σφάλμα του μηνύματος/stop condition μπορούσε να είναι εκτός ορατού χώρου· νεκρός κλάδος `mo < 1`. **Διόρθωση:** `GlobalKey` + `Scrollable.ensureVisible` (post-frame) σε κάθε αποτυχία validation, αφαίρεση νεκρού κλάδου, καθαρισμός `_stopError` στα βήματα επαναλήψεων.
- **E92:** καμία behavior test για τους δύο διαλόγους. **Διόρθωση:** 3 νέα αρχεία (`deletion_guard_policy_test.dart` 7, `account_password_dialog_test.dart` 4, `notification_edit_dialog_test.dart` 3) → **388/388**, `flutter analyze` 0/0/0.
- **Αρχεία:** `account_deletion_service.dart`, `account_deletion_policy.dart`, `deletion_guard_policy.dart` (νέο), `deletion_guard_service.dart` (νέο), `account_password_dialog.dart` (νέο), `delete_account_page.dart`, `login_page.dart`, `app_start.dart`, `main.dart`, `notification_edit_dialog.dart`, `firestore.rules`, `package.json`, `tools/rules_test/`.
- **Κατάσταση:** ✅ FIXED 28/11/2026 (device tests POCO X3: 9/9 PASS — smoke create/delete, E90 κενός/λάθος κωδικός/Άκυρο, E91 μεγάλο textScale, SEC-005c πλήρης διαγραφή temp user, SEC-006a remote lock· βλ. `oldsessions/52-*`).

**E93 — Κωδικός χωρίς trim (✅ FIXED 28/11/2026, χωρίς version bump)**

- **Πρόβλημα:** το `login_page.dart` έκανε `trim()` σε password/confirm πριν από `signIn`/`register` → κωδικός με κενά στις άκρες δεν συνδεόταν ποτέ· στο register αποθηκευόταν σιωπηλά αλλοιωμένος. Το `change_password_page.dart` έκανε `trim()` σε validation, re-auth και `updatePassword`.
- **Διόρθωση:** νέο pure `PasswordChangePolicy` (`core/utils/`) με `validateLoginPassword`, `validateConfirmPassword`, `validateChange`· όλες οι τιμές περνούν **raw** στο Firebase· το `trim()` χρησιμοποιείται μόνο για τον έλεγχο «μόνο κενά»· το μήκος ≥6 μετριέται στο raw.
- **Tests:** `password_change_policy_test.dart` (12 tests — κενά στις άκρες, exact confirmation, μήκος raw, μόνο κενά, source guard χωρίς `.text.trim()` σε password) → **400/400**, `flutter analyze` 0/0/0.
- **Αρχεία:** `login_page.dart`, `change_password_page.dart`, `password_change_policy.dart` (νέο), `password_change_policy_test.dart` (νέο).
- **Κατάσταση:** ✅ FIXED 28/11/2026 (device tests POCO X3: login με ` e93pass1 `, mismatch raw, αλλαγή σε ` zzzzzz9 `, re-login με τον νέο κωδικό, καθαρισμός temp user — βλ. `oldsessions/53-*`).

**E94 — Παλιά διάταξη γραφημάτων μετά από αλλαγή καρτέλας (✅ FIXED 28/11/2026, χωρίς version bump)**

- **Πρόβλημα:** το `PageView` της `HomePage` δεν κρατά alive τη `GeneralViewPage`· σε κάθε επιστροφή η σελίδα ξαναχτίζεται, εφαρμόζει το `initialLayout` της εκκίνησης και το `_layoutReady` μπλοκάρει τη νέα ανάγνωση των prefs → παλιά σειρά/περίοδοι.
- **Διόρθωση:** `_prefsRequested` ανά instance αντί `_isFirstLoad`· μία νέα ανάγνωση `ChartLayoutPrefs.loadWithin` (όριο 2 s) σε κάθε νέα σελίδα, ανεξάρτητα από `_layoutReady`· το `initialLayout` εφαρμόζεται ακόμα στο `initState` (πρώτο καρέ χωρίς flash)· fallback μόνο όταν δεν υπάρχει έτοιμη διάταξη.
- **Αρχεία:** `general_view_page.dart`.
- **Κατάσταση:** ✅ FIXED 28/11/2026 (device test POCO X3 ✅ — αλλαγή διάταξης/περιόδου → «Λογαριασμοί» → επιστροφή: νέα διάταξη).

**E95 — Ο guard απενεργοποιείται μετά από αποσύνδεση (✅ FIXED 28/11/2026, χωρίς version bump)**

- **Πρόβλημα:** η κανονική αποσύνδεση δεν καλούσε `detach()`· ο listener έπεφτε με permission-denied, αλλά το `_subscription` έμενε μη-`null` → νέα σύνδεση ίδιου χρήστη: το `attach()` θεωρούσε ότι ακούει ήδη και δεν ξεκινούσε listener.
- **Διόρθωση:** `AuthService.signOut()` καλεί `detach()` πριν το `signOut`· `AppStart._logout` και οι δύο ροές του `options_page` περνούν από `AuthService.signOut()`· self-healing στο `_listen` — σε `onError`/`onDone` καθαρίζει το `_subscription` (με `identical` guard) ώστε το επόμενο `attach` να ξαναακούσει. Το `_lock()` μένει με απευθείας `signOut` για να διατηρεί το `_pendingMessage`.
- **Αρχεία:** `deletion_guard_service.dart`, `auth_service.dart`, `app_start.dart`, `options_page.dart`.
- **Κατάσταση:** ✅ FIXED 28/11/2026 (device test POCO X3 ✅ — logout → login ίδιου χρήστη → remote deletion → lock).

**E96 — Ψευδές «διαγράφηκε σε άλλη συσκευή» (✅ FIXED 28/11/2026, χωρίς version bump)**

- **Πρόβλημα:** το `attach()` καλούνταν ακόμα και όταν το user document δεν είχε επιβεβαιωθεί (`skippedOffline`/`skippedError`, `exists:false`). Νέος λογαριασμός με κακό δίκτυο: μόλις ο server απαντούσε «δεν υπάρχει», ο guard έκλεινε τη συνεδρία με λάθος μήνυμα.
- **Διόρθωση:** `attach()` μόνο όταν `ensured.exists` — σε `AppStart` και `LoginPage`. Τα `cache hit`, `server hit` και `created` έχουν `exists:true` και συνεχίζουν να attachάρουν· το `deletionPending` χειρίζεται πριν το attach.
- **Αρχεία:** `app_start.dart`, `login_page.dart`.
- **Κατάσταση:** ✅ FIXED 28/11/2026 (analyze 0/0/0, 400/400· device test E96: ✅ επιβεβαίωση χρήστη 28/11/2026, μετά το κεφ. 54).

**E97 — Μήνυμα προγραμματισμένων κινήσεων 3″ αντί για 5″ (✅ FIXED 28/11/2026, χωρίς version bump)**

- **Πρόβλημα:** η ειδοποίηση «Εκτελέστηκε/Εκτελέστηκαν … προγραμματισμένες κινήσεις» έκλεινε σε **3″**· το `AppMessenger.info` δεν περνούσε `duration`, οπότε ίσχυε το `MessagePolicy.infoDuration` (3″).
- **Διόρθωση:** `duration: const Duration(seconds: 5)` στη μία κλήση του `_showScheduledTransactionsNotification` (`home_page.dart`) — καλύπτει startup και ωριαίο έλεγχο· το global policy μένει ως έχει.
- **Αρχεία:** `home_page.dart`.
- **Κατάσταση:** ✅ FIXED 28/11/2026 (analyze 0/0/0, 400/400· device test POCO X3 ✅ — το μήνυμα μένει ~5″).

**E98 — Πρώτο 429: χάνεται το μήνυμα ορίου API (✅ FIXED 28/11/2026, χωρίς version bump)**

- **Πρόβλημα:** στο `_refreshWatchedPrices` το 429 έθετε `_rateLimitUntil` και πετούσε `Exception` με το μήνυμα ορίου· το επόμενο `catch` το αντικαθιστούσε με «Αποτυχία ανανέωσης τιμών». Έτσι το ειδικό μήνυμα εμφανιζόταν μόνο στο επόμενο αίτημα (early backoff).
- **Διόρθωση:** άμεσο `setState` με το ειδικό μήνυμα + `return` στο 429 branch· το `finally` καθαρίζει το `_isRefreshing`. Καμία αλλαγή σε backoff/cooldown ή άλλα σφάλματα.
- **Αρχεία:** `unit_converter_page.dart`.
- **Κατάσταση:** ✅ FIXED 28/11/2026 (analyze 0/0/0, 400/400· device test POCO X3 ✅ — το πρώτο 429 δείχνει το μήνυμα ορίου API).

**E99 — Σιωπηλό cooldown 30″ στην ανανέωση crypto (✅ FIXED 28/11/2026, χωρίς version bump)**

- **Πρόβλημα:** στο `_refreshWatchedPrices` το cooldown 30″ (`_lastRefresh`) έκανε σιωπηλό `return`. Μετά από επιτυχημένη ανανέωση, το επόμενο πάτημα μέσα σε 30″ δεν έδειχνε τίποτα — ούτε αίτημα ούτε μήνυμα.
- **Διόρθωση:** στο cooldown branch υπολογίζονται τα υπόλοιπα δευτερόλεπτα (`30 - elapsed`, πάντα 1–30) και εμφανίζεται «Αναμονή Xs για νέα ανανέωση τιμών.» στο ίδιο `_ErrorCard`. Το μήνυμα καθαρίζεται όταν ξεκινήσει πραγματική ανανέωση (γραμμή `_cryptoError = null`).
- **Αρχεία:** `unit_converter_page.dart`.
- **Κατάσταση:** ✅ FIXED 28/11/2026 (analyze 0/0/0, 400/400· device test POCO X3 ✅ — το 2ο πάτημα εντός 30″ δείχνει «Αναμονή Xs…»).

**E100 — Ο editor διάταξης μπορεί να σώσει προεπιλογές πάνω από την πραγματική διάταξη (✅ FIXED 28/11/2026, χωρίς version bump)**

- **Πρόβλημα:** ο `ViewOptionPage` ξεκινούσε με προεπιλεγμένη σειρά/όλα ορατά και, αν το `loadWithin(2s)` επέστρεφε `null`, εφάρμοζε `fallback()` σαν να ήταν η αποθηκευμένη διάταξη. Το «Αποθήκευση» ήταν ενεργό από το πρώτο frame και το drag/toggle έκανε άμεσο `_saveOrderAndVisibilityOnly`, άρα μια αποθήκευση (ή ένα drag) μπορούσε να γράψει προεπιλογές πάνω από τα `chart_order_*`/`chart_visibility_*` και τις περιόδους.
- **Διόρθωση:** `_layoutLoaded` gate — χωρίς επιτυχή ανάγνωση δεν γίνεται καμία εγγραφή· καμία χρήση `fallback()` στον editor· disabled «Αποθήκευση»/drag/toggle/περίοδος μέχρι να φορτώσει· μήνυμα «Φόρτωση διάταξης…» και σε αποτυχία «Δεν φορτώθηκε η διάταξη» + «Δοκιμάστε ξανά»· αμυντικοί έλεγχοι και στις τρεις save μεθόδους.
- **Αρχεία:** `view_option_page.dart`.
- **Κατάσταση:** ✅ FIXED 28/11/2026 (analyze 0/0/0, 400/400· device test POCO X3 ✅ — η αποθήκευση κλειδώνει χωρίς επιτυχή ανάγνωση).

**E101 — Η σελίδα Προϋπολογισμών δεν ενημερώνει τα «Spent» μετά από αλλαγή κατηγορίας κίνησης (✅ FIXED 29/11/2026, χωρίς version bump)**

- **Πρόβλημα:** αν σε μια κίνηση αλλάξει **μόνο** η κατηγορία/υποκατηγορία (ή ο λογαριασμός), χωρίς αλλαγή ποσού, η σελίδα Προϋπολογισμών δείχνει τα παλιά «Spent» μέχρι cold start. Τα δεδομένα φτάνουν σωστά (ο listener του `TransactionsProvider` ενημερώνει το `BUDGETS_PAGE` cache)· το `budget_page.dart` αρνείται να ξαναϋπολογίσει.
- **Αιτίες (ίδιο σημείο, `_ensureTransactionsListenerAndRecalc`):**
  1. `if (_lastTxHash.isEmpty && budgetsP.isSpentCachePopulated) return;` — το `BudgetPage` καταστρέφεται όταν αλλάζει καρτέλα (`PageView` χωρίς keep-alive), άρα το `_lastTxHash` είναι πάντα κενό στο άνοιγμα· το `_spentAmountCache` όμως επιβιώνει στον root `BudgetsProvider` → skip recalc → παλιές τιμές. Με cold start ο provider ξαναδημιουργείται, το cache είναι κενό και ο υπολογισμός γίνεται.
  2. `_buildTxHash` = `id:amount` μόνο → αλλαγή κατηγορίας/υποκατηγορίας/λογαριασμού/ημερομηνίας δεν αλλάζει το hash → skip.
- **Απόπειρα 28/11/2026 (⚠️ REVERTED):** `_lastTxHash` → `String?`, αφαίρεση του early-return `isSpentCachePopulated`, hash με `accountId`/`categoryId`/`subcategoryId`/`transferGroupId`/`date`. Device test: **δεν ενημερωνόταν καθόλου** ο προϋπολογισμός — ο recalc έτρεχε πριν γεμίσει το `BUDGETS_PAGE` cache και μηδένιζε όλα τα spent.
- **Διόρθωση v5 (29/11/2026):**
  - **Νέο `core/utils/budget_spent_sync_policy.dart`** (καθαρό Dart, 0 Firebase): `buildSpentFingerprint(...)` — ταξινομημένο αποτύπωμα από `id/ποσό/account/category/subcategory/transferGroup/date/transaction_type` κάθε κίνησης + πεδία κάθε budget + `rangeKey`· `shouldSyncSpent(...)` → `false` όταν `datasetReady == false` (ποτέ υπολογισμός πάνω σε άγνωστο/άδειο dataset).
  - **`TransactionsProvider`:** `TransactionModel.transactionType` (default `'expense'`, από `transaction_type`) και `isPeriodReady(period, start, end)` = ενεργός listener **και** cache **και** ακριβές εύρος. Το `isPeriodReady` αποφασίζει **μόνο** τον υπολογισμό, ποτέ τη φόρτωση (δεν δημιουργεί βρόχο σε permission-denied).
  - **`BudgetsProvider`:** `syncSpentFromCache(transactions, datasetReady, rangeKey)` — η **μόνη** διαδρομή· κρατά `_lastSpentFingerprint`/`_lastSpentRangeKey` και καλεί `calculateSpentAmountsFromCache` + `notifyListeners()` μόνο όταν άλλαξαν. `invalidateSpentFingerprint()` στο app resume (χωρίς να αγγίζει το cache).
  - **Αφαιρέθηκαν:** `calculateSpentAmount`, `recalculateAllSpentAmounts`, `_calculateSpentAmountsAsync`, `saveBudget` (0 call sites), `isSpentCachePopulated`, ο μηδενισμός του cache στο `saveBudgetBatch` και ο επανυπολογισμός στο `updateBudgetDates`.
  - **`budget_page.dart`:** αφαιρέθηκαν `_lastTxHash`/`_buildTxHash`· ένα debounce 250 ms που **δεν** ακυρώνεται σε κάθε build· μέσα σε αυτό διαβάζονται φρέσκα period txs, υπολογίζεται το `isPeriodReady` και καλείται `syncSpentFromCache`· τα `_listeningStart/_listeningEnd` γράφονται στο post-frame callback πριν το `loadPeriod`.
  - **`BudgetModel.matchesTransaction`:** άνω όριο `date < endDate + 1 ημέρα` — περιλαμβάνει **όλη** την `endDate` (π.χ. 23:59), όπως το Firestore query.
- **Tests:** `flutter test` **409/409** (9 νέα: 8 στο `budget_spent_sync_policy_test.dart`, 1 όριο 23:59 στο `budget_model_test.dart`).
- **Device test (POCO X3):** 9 σενάρια ✅ — αλλαγή μόνο κατηγορίας, μόνο λογαριασμού, κίνηση 23:59 `endDate` (και 00:01 εκτός), δημιουργία/επεξεργασία budget από φόρμα χωρίς μηδενισμό, offline με τελευταίες τιμές χωρίς loop, επανασύνδεση. Στοιχεία: `device test/E101_device_tests.md`, screenshots `e101_01…e101_21`.
- **Αρχεία:** `lib/core/utils/budget_spent_sync_policy.dart` (νέο), `lib/providers/budgets_provider.dart`, `lib/providers/transactions_provider.dart`, `lib/models/budget_model.dart`, `lib/presentation/screens/budget/budget_page.dart`, `test/unit/core/utils/budget_spent_sync_policy_test.dart` (νέο), `test/unit/models/budget_model_test.dart`, `DESIGN.md` §5.2/§5.6.
- **Κατάσταση:** ✅ FIXED 29/11/2026 (analyze 0/0/0, 409/409· device test POCO X3 ✅).

**P3 — Νεκρή μέθοδος `getBudgetsByPeriodAndAccount` (✅ FIXED 29/11/2026, χωρίς version bump)**

- **Εύρημα:** 0 σημεία κλήσης σε `lib/` και `test/` (έλεγχος 29/11/2026· στη γραμμή `:641` του `budgets_provider.dart` πριν το E101).
- **Επίπτωση:** καμία λειτουργική — τεχνικό χρέος (dead code).
- **Διόρθωση:** αφαιρέθηκαν οι γραμμές 504–520 του `budgets_provider.dart` (doc comment + σώμα μεθόδου)· επιβεβαιώθηκε ότι δεν υπάρχει καμία κλήση σε `lib/`, `test/` ή `DESIGN.md`.
- **Quality gates:** `flutter analyze` 0/0/0 · `flutter test` **409/409** (καμία αλλαγή συμπεριφοράς· χωρίς build/device test).
- **Κατάσταση:** ✅ FIXED 29/11/2026.

## Πώς προσθέτω εύρημα

1. Νέο `E#` στο τέλος του πίνακα **Ευρήματα** (ποτέ επαναχρησιμοποίηση ID).
2. Κατάσταση: `🔵 OPEN` · `⏸ DEFERRED` (με λόγο) · `✅ FIXED` (με commit) · `🚫 WON'T FIX` (με αιτιολόγηση) · `🚫 WITHDRAWN` (αποσύρθηκε από απόφαση χρήστη, με ημερομηνία) · `ℹ️ INFO`.
3. Αν είναι στην ουρά: γραμμή στον πίνακα **Σειρά εκκρεμοτήτων**.
4. **Μελλοντικό feature/ιδέα:** γραμμή στην ενότητα **«Μελλοντικά Features»** (όχι πίνακας Ευρημάτων) — ID (π.χ. `F1` ή υπάρχον), λεπτομέρεια, κατάσταση `🔮 FUTURE` και ημερομηνία. Όταν αποφασιστεί υλοποίηση → μεταφορά στη «Σειρά εκκρεμοτήτων».
5. Όταν διορθώνεται: αλλάζει μόνο η κατάσταση + ημερομηνία + commit· αν χρειάζεται, συμπληρώνεται σύντομη **Λεπτομέρεια**.
6. Οι τεχνικές λεπτομέρειες μένουν στο `DESIGN.md`· εδώ μόνο τι/πότε/κατάσταση.
7. **Device test:** μόνο **1 γραμμή μετά από επιτυχή ολοκλήρωση** (`Device test: <device> ✅ (build X)`) — χωρίς ανάλυση σεναρίων/logs/ιστορικό.
8. **Κεφάλαιο `oldsessions/`:** μόνο αν η διόρθωση/αλλαγή έχει **ουσιαστική επίπτωση στην εφαρμογή** (κώδικας, `firestore.rules`, δεδομένα, συμπεριφορά, release)· ψιλοδιορθώσεις docs → μόνο εδώ.
