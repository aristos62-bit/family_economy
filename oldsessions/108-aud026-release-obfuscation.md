# 108 — AUD-026: R8, obfuscation & Gson TypeToken

**Ημερομηνία:** 10/12/2026 · **Έκδοση:** `2.4.12+52` · **Τύπος:** διόρθωση ευρήματος ασφάλειας (SEC-026)

## Πλαίσιο

Το release APK δεν είχε καθόλου minify/shrink/obfuscation (AUD-026, Low): ο DEX ήταν πλήρως αναγνώσιμος και τα Dart ονόματα εκτεθειμένα. Στόχος: R8 minify/shrink + Dart obfuscation, χωρίς να σπάσει καμία λειτουργία.

## Αλλαγές

| Αρχείο | Αλλαγή |
|---|---|
| `android/app/build.gradle.kts` | `isMinifyEnabled = true`, `isShrinkResources = true`, `proguard-android-optimize.txt` + `proguard-rules.pro` (legacy DSL, `android.newDsl=false`) |
| `android/app/proguard-rules.pro` *(νέο)* | `-keep com.dexterous.flutterlocalnotifications.**` (JSON cache scheduled notifications) + `-keep com.google.gson.reflect.TypeToken` (generic signature) |
| `android/gradle.properties` | `-Xmx4G` μόνιμα — το `-Xmx8G` σκότωνε τον Gradle daemon στο R8 |
| `build_and_setup_final.bat` | release build με `--obfuscate --split-debug-info=symbols/<ver>+<build>`· copy `mapping.txt` στο ίδιο folder |
| `.gitignore` | `/symbols/` |
| `pubspec.yaml` | `2.4.12+52` |
| `core/utils/offline_transaction_journal.dart` | ρητά literals αντί `Enum.name` (wire format) |
| `presentation/screens/options/oil/tank_type.dart`, `oil/tank_settings.dart`, `oil_page.dart`, `oil/dimensions_card.dart` | tank type literals (`rectangular`/`verticalCylinder`/`horizontalCylinder`) αντί `Enum.name`· `tankTypeToStorage(_selectedType)` |
| `providers/theme_provider.dart` | ρητό literal θέματος αντί `Enum.name` |
| `core/utils/session_cleanup_policy.dart` | ρητά literals στα per-uid κλειδιά |
| Tests | journal/tank/theme round-trip με τα νέα literals |

## Πρόβλημα & διόρθωση (Gson TypeToken)

Το πρώτο release build 52 εγκαταστάθηκε, αλλά η δημιουργία υπενθύμισης απέτυχε:

```
java.lang.IllegalStateException: TypeToken must be created with a type argument:
new TypeToken<...>() {}; When using code shrinkers (ProGuard, R8, ...)
make sure that generic signatures are preserved.
```

- **Αιτία:** ο R8 9.3.16, όταν **μετονομάζει** τη superclass `TypeToken`, γράφει το class signature της anonymous subclass ως raw (`Le02;`) χωρίς `<NotificationDetails>`. Το keep του plugin μόνο δεν αρκεί.
- **Απόδειξη:** `dexdump -a` στο APK — `ScheduledNotificationReceiver$1`/`FlutterLocalNotificationsPlugin$1` με σκέτο `Le02;`· standalone repro με R8 9.3.16 το αναπαρήγαγε.
- **Fix:** `-keep class com.google.gson.reflect.TypeToken { *; }` → τα signatures γίνονται `Lcom/google/gson/reflect/TypeToken<...NotificationDetails;>;` και το decoding των scheduled notifications δουλεύει.

## Αποφάσεις

1. Μόνο το αποδεδειγμένο keep rule — κανένα ευρύ `-keep com.google.gson.**`.
2. `flutter_local_notifications` keep παραμένει (JSON cache με class labels).
3. Obfuscation μόνο Android (Windows/Web εκτός scope).
4. Symbols/mapping τοπικά ανά έκδοση, ποτέ στο git.

## Έλεγχος

- `flutter analyze` → **No issues found** (0/0/0)
- `flutter test` → **882/882 passed**
- Release APK: **72,9 MB**, υπογραφή release key (pinned SHA-256 ✅), versionCode 52
- Build-id symbols ↔ `libapp.so`: `a343d72987d1ba9be4aa5b07846ca0d4`· `flutter symbolize` ✅ (`AccessibilityService.announceError`)
- Device test: POCO X3 ✅ (build 2.4.12+52)
- Build gates: το `.bat` αποτυγχάνει αν λείπει το R8 `mapping.txt` ή αν το APK δεν έχει `TypeToken<...NotificationDetails;>` και στα δύο anonymous classes (apkanalyzer).

## Περιορισμοί

- L44: τα symbols/mapping είναι τοπικά — χωρίς αυτά obfuscated crash δεν διαβάζεται· `flutter symbolize` με `virt` addresses.
- L45: το keep rule του `TypeToken` είναι εμπειρικό· μελλοντικά Gson TypeToken plugins ίσως χρειαστούν επιπλέον rules.

## Αρχεία τεκμηρίωσης

- `DESIGN.md` §2.1, §10.4, §11 (L44, L45)
- `error_list.md`: AUD-026 ✅ FIXED
- `oldsessions.md`, `oldsessions/108-aud026-release-obfuscation.md`

## Backups

`backups/aud026_2026-12-10/` (android/, lib/, docs-final/, docs-sync/, proguard-rules.pro.before-gson-fix, build_and_setup_final.bat.before-release-gates)
