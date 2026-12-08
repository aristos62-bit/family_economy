# 98 — E114: «Χωρίς υποκατηγορία» και σε κατηγορίες χωρίς υποκατηγορίες

**Ημερομηνία:** 08/12/2026
**Έκδοση:** 2.4.4+44
**Εύρημα:** E114 — ✅ FIXED

## Πρόβλημα

Στο ίδιο session το without-set έπαψε να είναι auto-include όταν τσεκάρεται
η κατηγορία (αφαιρέθηκε το `_includeWithoutSubcategory`)· πλέον παράγεται
από τις επιλογές και απαιτεί τσεκαρισμένη κατηγορία **και όλες** τις ενεργές
υποκατηγορίες της επιλεγμένες. Έμεινε όμως ένα κενό: κατηγορία χωρίς
**τουλάχιστον μία** ενεργή υποκατηγορία, όλες επιλεγμένες. Κατηγορία χωρίς
ενεργές υποκατηγορίες (custom ή όλες διαγραμμένες/κρυφές) τις έχανε
σιωπηλά· αν ήταν η μόνη επιλογή, το κουμπί «Δημιουργία αναφοράς» έμενε
ανενεργό, γιατί το gate απαιτούσε πραγματική επιλεγμένη υποκατηγορία.

## Απόφαση

Επιλογή **2**: κατηγορία χωρίς ενεργές υποκατηγορίες θεωρείται ότι τις έχει
επιλέξει όλες (κενό σύνολο) για τις κινήσεις χωρίς υποκατηγορία. Έτσι δεν
χάνονται παλιές null κινήσεις και η αναφορά μπορεί να παραχθεί.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `lib/core/utils/subcategory_policy.dart` | Νέοι pure helpers `selectsWithoutSubcategory` (τσεκαρισμένη κατηγορία + όλες οι ενεργές subs `true`· κενό σύνολο → `true`) και `hasAnySelection` (πραγματική επιλεγμένη sub ή τσεκαρισμένη κατηγορία χωρίς ενεργές subs) |
| `lib/presentation/screens/stats/stats_page.dart` | Αφαίρεση `_includeWithoutSubcategory`· το without-set παράγεται πλέον από `selectsWithoutSubcategory` (χωρίς `subs.isNotEmpty`)· `_hasSelectedSubcategories`/`_canGenerateReport` δέχονται `subsByCategory` και χρησιμοποιούν `hasAnySelection` |
| `test/unit/core/utils/subcategory_policy_test.dart` | 12 νέα tests: unchecked, 0 subs, όλες/μερικές/καμία, stale ids, μόνο `true`, gate |
| `pubspec.yaml` | `2.4.3+43` → `2.4.4+44` |
| `DESIGN.md` | Έκδοση |
| `error_list.md` | E114 → ✅ FIXED |
| `oldsessions.md` | Νέο κεφάλαιο 98 |

Δεν άλλαξαν providers, `firestore.rules`, schema ή exports/`graf_5`.

## Γιατί δεν κλείνει το AUD-060

Το AUD-060 αφορά κινήσεις με **διαγραμμένη/κρυφή** υποκατηγορία (μη-null id
που δεν είναι active)· εδώ αφορά `subcategory_id == null`. Παραμένει ⏳ OPEN.

## Έλεγχοι

- `flutter analyze` → **No issues found**
- `flutter test` → **740/740 passed**
- `flutter build apk --debug` → ✅ (2.4.4+44)
- Device test: POCO X3 ✅ (build 2.4.4+44)

## Αρχεία

- `lib/core/utils/subcategory_policy.dart`
- `lib/presentation/screens/stats/stats_page.dart`
- `test/unit/core/utils/subcategory_policy_test.dart`
- `pubspec.yaml` (2.4.4+44)
- `DESIGN.md` (version)
- `error_list.md` (E114)
- `oldsessions.md` (νέο κεφάλαιο)
- Backups: `backups/2026-12-08-e114/`
