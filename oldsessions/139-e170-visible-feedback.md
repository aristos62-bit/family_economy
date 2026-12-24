# 139 — E170: ορατά μηνύματα σε Ημερολόγιο & νέο tag

**Ημερομηνία:** 2026-12-24 · **Έκδοση:** 2.4.31+71 · **Ευρήματα:** E170 ✅ FIXED · E171 νέο candidate

## Πλαίσιο

- **E170:** στο `calendar_page.dart` (διάλογος ημέρας) και στο `tag_selector_widget.dart` οι αποτυχίες εμφανίζονταν μόνο με `announceError` (χωρίς ορατό μήνυμα) — ίδιο μοτίβο με E162.
- Ο διάλογος ημέρας είναι `Dialog` χωρίς δικό του `Scaffold`/`ScaffoldMessenger`· `AppMessenger` από μέσα δεν είναι αξιόπιστα ορατό πάνω από το modal barrier.
- Στο `tag_selector_widget` η δημιουργία tag γινόταν μετά το `Navigator.pop()`, άρα ένα διπλό όνομα έκλεινε τον διάλογο χωρίς inline σφάλμα και άφηνε το μήνυμα του provider «κολλημένο» κάτω από τα chips.
- **E171 (candidate, μη επιβεβαιωμένο):** `NotificationsProvider.createNotification`/`updateNotification` περιμένουν το Firestore `set`/`update` που offline δεν ολοκληρώνεται· ο διάλογος ημέρας (`_syncNotificationsFromProvider`) συγκρίνει μόνο μήκος/IDs → πιθανόν μια offline αλλαγή να μη φαίνεται μέχρι να ξανανοίξει ο διάλογος. Καταγράφεται μόνο ως υποψήφιο· κανένα fix.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/presentation/screens/calendar/calendar_page.dart` | Αφαίρεση `AppMessenger` import/κλήσης. Νέο inline `_notice`/`_noticeKind` + `_noticeKey` στον `_DayDetailsDialog`: `_showNotice` (setState + post-frame `Scrollable.ensureVisible`) και `_clearNotice` (σε κάθε νέα ενέργεια `_addNotification`/`_editNotification`/`_deleteNotification` και σε άνοιγμα/κλείσιμο λίστας `_toggleNotifications`). Banner `_buildNotice` με φόντο/εικονίδιο `MessagePolicy.backgroundFor`/`iconFor` και κείμενο `ColorsUI.getAccessibleTextColor` (light/dark contrast). Τα 4 catch χρησιμοποιούν `MessagePolicy.fromError(e, action: 'δημιουργίας/ενημέρωσης/διαγραφής υπενθύμισης')` + inline error + μία ανακοίνωση. Παρελθοντική ημέρα/κλειδωμένη επανάληψη → inline warning/info + `announcePolite`. `mounted` check πριν το `setState` στη διαγραφή απλής υπενθύμισης (`:1073`). |
| `lib/core/widgets/tag_selector_widget.dart` | Νέο inline `nameError` (`errorText: nameError`, clear on change). Κενό όνομα → inline `'Συμπληρώστε όνομα tag'` + `announceError`. Το `await tagsProvider.createTag(...)` μετακινήθηκε πριν το `Navigator.pop()`· σε `null` διαβάζεται το `tagsProvider.error`, καλείται `tagsProvider.clearError()` **μόνο** μετά την ανάγνωση (όχι στο άνοιγμα του διαλόγου), εμφανίζεται inline `MessagePolicy.fromProvider(...)` + `announceError` και ο διάλογος μένει ανοιχτός με `dialogContext.mounted` guards. Επιτυχία → pop + auto-select + `announceSuccess` (χωρίς `AppMessenger.success`). |
| `test/unit/core/messaging/l11_guard_test.dart` | Allowlist inline `errorText: nameError` για `tag_selector_widget.dart` + νέο test `E170: ορατά σφάλματα σε calendar/tag selector` (markers banner/ensureVisible/fromError/clearError κ.λπ.). |
| `test/unit/core/widgets/tag_selector_widget_test.dart` | Νέο `_DuplicateTagProvider` + widget test `E170: διπλό όνομα tag → ο διάλογος μένει ανοιχτός με inline μήνυμα` (έλεγχος `AlertDialog`, inline μηνύματος, `clearError` μία φορά). |
| `pubspec.yaml` | `2.4.30+70` → `2.4.31+71`. |
| `DESIGN.md`, `error_list.md`, `oldsessions.md` | Έκδοση `2.4.31+71`, `AppMessenger` callers 26→25· E170 ✅ FIXED, E171 νέο candidate, ενημέρωση μετρητών/σειράς. |

## Quality gates

- `flutter analyze` → **No issues found!** (0/0/0).
- `flutter test` → **1354/1354** (+2 tests).
- `flutter build apk --debug` → ✅ `build\app\outputs\flutter-apk\app-debug.apk` (`2.4.31+71`).

## Device test

- Device test: POCO X3 ✅ (build 71)

## Εκκρεμότητες

- Ανοιχτά συνολικά **10**: 5 από τα 33 του audit + **AUD-006-R4** (Low) + **E161** + **E163** + **E169** (candidate) + **E171** (candidate)· βλ. `error_list.md`.

## Backups

- `backups/2026-12-24-e170-visible-feedback/` — `calendar_page.dart`, `tag_selector_widget.dart`, `l11_guard_test.dart`, `tag_selector_widget_test.dart`, `pubspec.yaml`, `error_list.md`, `DESIGN.md`, `oldsessions.md`, `138-e162-e168-inline-feedback.md` (πριν τα edits).
