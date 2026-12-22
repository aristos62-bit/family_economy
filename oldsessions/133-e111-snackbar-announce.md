# 133 — E111: ανακοίνωση SnackBar σε TalkBack & επαναλαμβανόμενες ίδιες ανακοινώσεις

**Ημερομηνία:** 2026-12-21 · **Έκδοση:** 2.4.27+67 (χωρίς bump) · **Εύρημα:** E111 (accessibility)

## Πλαίσιο

Το E111 ήταν ανοιχτό από 06/12/2026: τα transient μηνύματα του `AppMessenger` (SnackBar) δεν καταγράφονταν στο accessibility tree / `uiautomator dump`. Επιβεβαιώθηκε με TalkBack στη συσκευή ότι το SnackBar (παρά το `Semantics(container: true, liveRegion: true)` του `material_ui 1.11.1`, `snack_bar.dart:849-851`) **δεν ανακοινωνόταν** — άρα ήταν πραγματικό accessibility κενό και όχι μόνο θέμα του `uiautomator`.

Κατά τη διάγνωση με ρητές ανακοινώσεις (`AccessibilityService.announce*`) βρέθηκε επιπλέον bug: όταν η νέα ανακοίνωση ήταν **ίδια** με την τρέχουσα τιμή του `ValueNotifier<String>` `announcementNotifier`, ο listener δεν ειδοποιούνταν (`ValueNotifier` δεν ειδοποιεί σε ίδια τιμή) → η 2η/3η ίδια ανακοίνωση (π.χ. «Ακυρώθηκε η διαγραφή») δεν έφτανε ποτέ στο `SemanticsService.sendAnnouncement`. Αυτό επιβεβαιώθηκε με προσωρινά debug logs (αφαιρέθηκαν) και διορθώθηκε.

Επιπλέον παρατηρήθηκε (εκτός E111) ότι τα `Semantics(button: true, label: …, child: IconButton/TextButton…)` χωρίς `excludeSemantics`/`container` παράγουν ξεχωριστό μη-clickable outer node με label και κενό/διαφορετικό clickable inner node → το TalkBack λέει σκέτο «κουμπί»/«Ακύρωση» και μετά την επιστροφή focus από διάλογο σε προσωρινά disabled κουμπί λέει «…κουμπί, απενεργοποιημένο». Καταγράφηκε ως **E160** (δεν διορθώθηκε σε αυτό το session).

## Αποφάσεις

- **Μόνο ρητή ανακοίνωση** για τα μηνύματα του `AppMessenger`: καμία πρόσθετη `Semantics(liveRegion: true)` wrapper πάνω στο SnackBar (θα ήταν διπλή ανακοίνωση). Το `material_ui` SnackBar μένει ως έχει.
- Η ανακοίνωση γίνεται στο `AppMessenger.show` μετά το `state.showSnackBar(...)` μέσω `AccessibilityService.announceLiveRegion(spec.text, assertive: kind == error || warning)`. Το `assertive` δεν έχει επίδραση στο Android (υποστηρίζεται μόνο στο Web), διατηρείται για συνέπεια.
- Στο `AccessibilityService.announce`: πριν την ανάθεση της νέας τιμής, αν `announcementNotifier.value == cleaned`, μηδενίζεται ενδιάμεσα (`''`) → ο listener τρέχει ξανά για κάθε ανακοίνωση, ακόμη και ίδια.
- Καμία αλλαγή σε `MessagePolicy`, χρόνους SnackBar ή άλλες σελίδες· χωρίς version bump (νέο build/device test με την ίδια έκδοση).
- Η σειρά «TalkBack focus feedback (disabled button) → ανακοίνωση» στο cancel/delete κρίθηκε αποδεκτή από τον χρήστη («να το αφήσουμε έτσι»).
- Τα νέα ευρήματα καταγράφηκαν στο `error_list.md` ως **E160–E163** χωρίς υλοποίηση.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/accessibility/accessibility_service.dart` | Στο `Timer` callback του `announce`: `if (announcementNotifier.value == cleaned) announcementNotifier.value = '';` πριν το `announcementNotifier.value = cleaned;` (με σχόλιο αιτίας). Τα προσωρινά `[A11Y_DBG]` logs αφαιρέθηκαν. |
| `lib/core/messaging/app_messenger.dart` | Import `accessibility_service.dart`· στο `show` μετά το `state.showSnackBar(...)`: ρητή `AccessibilityService.announceLiveRegion(spec.text, assertive: kind == MessageKind.error || kind == MessageKind.warning)` με σχόλιο E111. |
| `error_list.md` | E111 → ✅ FIXED (γραμμή πίνακα + σημειώσεις OPEN→FIXED)· σύνολα: 8 ανοιχτά / χωρίς E111· νέα ευρήματα E160–E163. |
| `DESIGN.md` | §5.5 `app_messenger.dart` χωρίς «ανοιχτό E111» → ρητή ανακοίνωση· §5.9 λεπτομέρειες `AccessibilityService`/`AnnouncementOverlay` + μηδενισμός ίδιας τιμής. |
| `oldsessions.md` | Κεφ. 133, επόμενη εκκρεμότητα/σύνολα, consistency. |

## Quality gates

- `flutter analyze` ✅ **No issues found** (0/0/0).
- `flutter test` ✅ **1311/1311** (χωρίς νέο test σε αυτό το session).
- `flutter build apk --debug` ✅ (build 2.4.27+67).

## Device test

Device test: POCO X3 ✅ (build 2.4.27+67)

## Backups

- `backups/2026-12-21-e111-debug-logs/accessibility_service.dart` — πριν τα προσωρινά debug logs.
- `backups/2026-12-21-e111-notifier-fix/accessibility_service.dart` — πριν τη διόρθωση του notifier.
- `backups/2026-12-21-e111-appmessenger-announce/` — `app_messenger.dart`, `accessibility_service.dart` πριν τη ρητή ανακοίνωση + αφαίρεση logs.
- `backups/2026-12-21-e111-cancel-delay-probe/transactions_show_page.dart` — backup από το revert του δοκιμαστικού delay (καμία αλλαγή δεν έμεινε).
- `backups/2026-12-21-e111-docs/` — `error_list.md`, `DESIGN.md`, `oldsessions.md` πριν την τεκμηρίωση.

## Εκκρεμότητες

- Νέα ανοιχτά στο `error_list.md`: **E160** (Semantics wrappers σε κουμπιά), **E161** (12 διπλά `announce*` στο `accounts_page.dart`), **E162** (μόνο `announceError` σε `purchase_history.dart`/`tags_management_page.dart`), **E163** (global `_scaffoldMessengerKey` στο `transactions_show_page.dart`).
- Απομένουν συνολικά **8 ανοιχτά** (6 από τα 33 του audit + AUD-006-R4 + E128) + τα νέα E160–E163.
