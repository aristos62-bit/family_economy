# Family Economy — DESIGN.md

> **Μοναδική πηγή τεχνικής αλήθειας για το project.**
> Περιέχει **μόνο** αρχιτεκτονική & τεχνολογίες — πρόοδος και tests καταγράφονται στο `oldsessions/`· device tests μόνο ως **1 γραμμή για passed** (χωρίς ανάλυση/ιστορικό).
> Κάθε τιμή εδώ **μετρήθηκε** από κώδικα, config ή toolchain — δεν γράφτηκε από μνήμη.

---

## 0. Σκοπός & πηγή αλήθειας

### 0.1 Ρόλος κάθε αρχείου

| Αρχείο | Ρόλος | Επιτρεπόμενο περιεχόμενο |
|---|---|---|
| `DESIGN.md` (αυτό) | **Τεχνική αλήθεια** | Stack, δομή, αρχιτεκτονική, Firestore schema, build — **χωρίς** πρόοδο/tests |
| `AGENTS.md` | Κανόνες λειτουργίας agent | Μόνο διαδικασία/κανόνες + παραπομπή εδώ |
| `oldsessions.md` | Ιστορικό (ευρετήριο) | Πίνακας κεφαλαίων + κανόνες ενημέρωσης |
| `oldsessions/` | Κεφάλαια ιστορικού | 1 αρχείο ανά **ουσιαστική** φάση (`NN-slug.md`)· device tests: **1 γραμμή μόνο για passed** |
| `README.md` | Παρουσίαση για χρήστες | **Μόνο** γενική περιγραφή λειτουργιών & πλατφορμών· **καμία** τεχνική πληροφορία ή πρόοδος· ενημέρωση **μόνο** με νέα λειτουργία |

Αν μια τεχνική πληροφορία υπάρχει σε δύο αρχεία, **σωστό είναι αυτό του `DESIGN.md`** — τα άλλα δείχνουν εδώ.

### 0.2 Κανόνες περιεχομένου

1. Γράφονται **μόνο επαληθευμένα** στοιχεία — η επαλήθευση/ημερομηνία της καταγράφεται στο `oldsessions/`.
2. Ό,τι περιγράφεται ως «πραγματικό» έχει μετρηθεί· ό,τι είναι πρόθεση/στόχος σημειώνεται ρητά ως τέτοιο.
3. **Καμία τιμή διαπιστευτηρίου** (κλειδιά, secrets, tokens, service accounts).
4. **Καμία οδηγία κατάχρησης** αδυναμίας — μόνο ουδέτερη περιγραφή κατάστασης.
5. Χωρίς προσωπικά paths ή ονόματα μηχανημάτων.
6. Ιστορικό αλλαγών/fixes **με ουσιαστική αλλαγή στην εφαρμογή** → νέο κεφάλαιο στο `oldsessions/` + γραμμή στο `oldsessions.md`, όχι εδώ· ψιλοδιορθώσεις docs → μόνο `error_list.md`.
7. **Καμία** πληροφορία προόδου ή tests — ανήκουν **μόνο** στο `oldsessions/`· device tests: **1 γραμμή μόνο για passed**, χωρίς ανάλυση/ιστορικό.
8. Οι αριθμοί ενοτήτων και οι κωδικοί `L` είναι **σταθερά αναγνωριστικά**· αν ένα τμήμα αφαιρεθεί, ο αριθμός **δεν** επαναχρησιμοποιείται (γι' αυτό μπορεί να υπάρχουν κενά).

### 0.3 Πώς επαληθεύεται το περιεχόμενο

```powershell
flutter --version                  # toolchain
flutter analyze                    # static analysis (μόνο lib/ + test/)
Get-Content pubspec.lock           # resolved εκδόσεις πακέτων
git ls-files | Measure-Object      # τι είναι tracked
```

**Κανόνας μέτρησης:** τα πλήθη κώδικα μετρώνται με
`Get-ChildItem lib -Recurse -Filter *.dart | Select-String -Pattern <X> | Measure-Object`
και γράφονται ως τρέχουσα κατάσταση (η ημερομηνία μέτρησης πάει στο `oldsessions/`). Όπου ένα πλήθος **δεν** είναι σταθερό ή αναπαραγώγιμο
(π.χ. εξαρτάται από το φίλτρο/εργαλείο), χρησιμοποιείται **ποιοτική** διατύπωση
(«δεκάδες», «σε όλα τα σημεία») αντί για ακριβές νούμερο.

---

## 1. Stack & εκδόσεις

### 1.1 Toolchain

| Στοιχείο | Τιμή |
|---|---|
| Flutter | **3.50.3** — channel stable, framework `493b58a7f9` (10/12/2026), engine `c2f14115add05f48beb96e5b5fbd13086b6e8dd7` |
| Dart | **3.14.3** |
| DevTools | 2.61.0 |
| JDK (CLI) | **21.0.2** (default) · **22.0.1** εναλλακτικά (`flutter config --jdk-dir`) — και τα δύο δουλεύουν με Gradle 9.5.0 / AGP 9.3.1 |
| Android SDK | 36.0.0 · platform `android-36` · build-tools 36.0.0 |
| Gradle / AGP / Kotlin | **9.5.0 / 9.3.1 / 2.4.20** (βλ. §2.1) |
| Visual Studio | Community **2026 18.1.1** · Windows SDK **10.0.26100.0**· ⚠️ με **2022 17.10.1** + SDK 10.0.22621.0 αποτυγχάνει (§2.5, §11 L33) |
| App version | **`2.4.36+76`** (`pubspec.yaml`) |

### 1.2 Constraint vs resolved

> Το `environment.sdk: ^3.10.4` του `pubspec.yaml` είναι **constraint της Dart**, **όχι** έκδοση Flutter.
> Η πραγματική έκδοση κάθε πακέτου είναι στο `pubspec.lock`.

| Πακέτο | Constraint (`pubspec.yaml`) | Resolved (`pubspec.lock`) |
|---|---|---|
| firebase_core | `^4.5.0` | **4.15.2** |
| firebase_auth | `^6.2.0` | **6.7.1** |
| cloud_firestore | `^6.1.3` | **6.10.2** |
| provider | `^6.1.2` | **6.1.5+1** |
| shared_preferences | `^2.5.4` | 2.5.4 |
| connectivity_plus | `^7.0.0` | 7.0.0 |
| local_auth | `^3.0.1` | 3.0.1 |
| fl_chart | `^1.1.1` | 1.1.1 |
| flutter_local_notifications | `^18.0.1` | 18.0.1 |
| timezone | `^0.10.1` | 0.10.1 |
| permission_handler | `^12.0.1` | 12.0.1 |
| pdf / excel | `^3.11.3` / `^4.0.6` | 3.11.3 / 4.0.6 |
| file_picker | `^10.3.10` | 10.3.10 |
| http | `^1.6.0` | 1.6.0 |
| uuid | `^4.5.3` | 4.5.3 |
| intl | `^0.20.2` | **0.20.3** |
| material_ui | `^1.11.1` | **1.11.1** (+ transitive `cupertino_ui` 1.1.7) |
| package_info_plus | `^9.0.1` | **9.0.1** |
| flutter_lints (dev) | `^6.0.0` | 6.0.0 |

`flutter pub outdated` → **48** upgradable (locked στο `pubspec.lock`) · **27** constrained σε παλαιότερη από τη resolvable έκδοση.
Τα πλήθη **δεν** είναι σταθερά (αλλάζουν με κάθε publish) — βλ. κανόνα μέτρησης §0.3.

### 1.3 Πακέτα χωρίς (ή με ελάχιστη) χρήση

| Πακέτο | Αναφορές στο `lib/` | Σημείωση |
|---|---|---|
| flutter_secure_storage | **0** | Δεν αποθηκεύονται credentials σε secure storage |
| responsive_framework | **0** | Η responsive συμπεριφορά γίνεται με `MediaQuery`/layout |
| cupertino_icons | **0** | Δεν χρησιμοποιείται σε κώδικα |
| http | 1 αρχείο | Μόνο `unit_converter_page.dart` |
| permission_handler | 1 αρχείο | Μόνο `notifications_service.dart` |

### 1.4 Assets & γραμματοσειρές (μετρημένο)

| Path | Κατάσταση |
|---|---|
| `assets/fonts/` | ✅ 3 αρχεία NotoSans (Regular, Bold, Italic) — δηλωμένα στο `pubspec.yaml` (`fonts:`) |
| `assets/icons/` | ✅ 276 αρχεία (accounts, categories/subcategories income/expense, default.*, app_icon.png) — χωρίς Windows artifacts (E55) |
| `assets/images/` | ✅ Υπάρχει (άδειος φάκελος + `.gitkeep`)· δηλώνεται στο `pubspec.yaml` |

Η γραμματοσειρά που εφαρμόζεται πραγματικά στο UI είναι **Roboto** (`TypographyUI.primaryFont` στο `core/theme/ui_tokens.dart`). Το NotoSans είναι δηλωμένο αλλά **δεν** χρησιμοποιείται από το theme.

**Περιορισμός build:** το `assets/images/` δηλώνεται στο `pubspec.yaml`. Αν το `.gitkeep` αφαιρεθεί και γίνει clone, το build αποτυγχάνει με `unable to find directory entry in pubspec.yaml`.

### 1.5 Versioning

#### 1.5.1 Μορφή — SemVer `MAJOR.MINOR.PATCH+BUILD`

| Τμήμα | Αλλάζει όταν | Παραδείγματα |
|---|---|---|
| **MAJOR** | Ασυμβατότητα με **υπάρχοντα δεδομένα** | Αλλαγή σημασίας πεδίου, διαγραφή πεδίου, νέο υποχρεωτικό πεδίο, νέα δομή συλλογών |
| **MINOR** | Νέα λειτουργία, **συμβατή** με παλιά δεδομένα | Νέο γράφημα, νέο module, νέα οθόνη, νέο export |
| **PATCH** | Διόρθωση χωρίς νέα λειτουργία | Bug fix, λάθος υπολογισμός, UI fix |
| **BUILD (`+N`)** | **Κάθε** παραδοτέο | Rebuild, νέος installer/APK, δοκιμαστική έκδοση |

**Κανόνας:** το build number (`+N`) αυξάνεται **πάντα** σε κάθε παραδοτέο — αλλιώς δεν γίνεται update πάνω από την προηγούμενη εγκατάσταση (Android `versionCode`, Windows installer).

#### 1.5.2 Single source of truth

```
pubspec.yaml  (version: 2.4.36+76)       ← ΜΟΝΟ εδώ αλλάζει η έκδοση
   │
   ├── Android   build.gradle.kts  versionName/versionCode = flutter.*      (auto)
   ├── iOS/macOS Info.plist        $(FLUTTER_BUILD_NAME)/$(…NUMBER)         (auto)
   ├── Windows   Runner.rc         FLUTTER_VERSION* (flutter_tools/cmake)   (auto)
   ├── Web       build/web/version.json                                     (auto)
   │
   └── build_and_setup_final.bat  APP_VER=2.4.30 · BUILD_NO=70   (από pubspec, STEP 0)
         ├── APK      FamilyBudget_v2.4.30.apk
         └── ISCC /DMyAppVersion /DMyBuildNo /DMyOutputBase
               └── FamilyBudgetSetup_v2.4.30.exe   (FileVersion 2.4.30.70)
```

**Κανόνες παραγωγής (R1–R5):**

| # | Κανόνας | Πού εφαρμόζεται |
|---|---|---|
| **R1** | **Μία** πηγή: μόνο το `version:` του `pubspec.yaml` γράφεται με το χέρι | κανένα άλλο αρχείο δεν περιέχει νούμερο έκδοσης |
| **R2** | Ό,τι μπορεί να παραχθεί, **παράγεται** | Android / iOS / macOS / Windows / Web από το Flutter· installer από το `.bat` |
| **R3** | Κάθε hardcoded fallback **αποτυγχάνει δυνατά** | `fam_eco_new.iss`: `#error MyAppVersion is not defined` |
| **R4** | Κάθε παραδοτέο φέρει την έκδοση **στο όνομα** | `FamilyBudget_v2.1.2.apk`, `FamilyBudgetSetup_v2.1.2.exe` |
| **R5** | Κάθε release = **tag** | `v2.1.0` στο commit του release |

Εμφάνιση στον χρήστη: Ρυθμίσεις/Επιλογές → footer **`Έκδοση 2.4.30 (build 70)`** (μέσω `package_info_plus`, `core/utils/app_info.dart`).

#### 1.5.3 Πίνακας απόφασης

| Αλλαγή | Bump |
|---|---|
| Διόρθωση υπολογισμού / κειμένου / UI | PATCH |
| Νέο γράφημα, οθόνη, module, export | MINOR |
| Αλλαγή σημασίας ή υποχρεωτικότητας πεδίου | **MAJOR** |
| Προαιρετικό νέο πεδίο (με default) | MINOR |
| Μόνο rebuild / νέος installer | BUILD |

---

## 2. Πλατφόρμες & build

### 2.1 Android

| Στοιχείο | Τιμή |
|---|---|
| Gradle | **9.5.0** |
| Android Gradle Plugin | **9.3.1** (Built-in Kotlin) |
| Kotlin | **2.4.20** |
| Java source/target | **17** |
| Core library desugaring | 2.0.4 |
| google-services plugin | 4.3.15 |
| `namespace` / `applicationId` | `com.example.family_economy` |
| `MainActivity` | `FlutterFragmentActivity` (απαιτείται για `local_auth`) |
| min / target / compileSdk | Από τα `flutter.*` defaults του SDK (δεν ορίζονται ρητά) |
| Release | Υπογράφεται με **release key** μέσω `android/key.properties` (keystore εκτός repo)· `minifyEnabled`/`shrinkResources` **on** (R8 + `proguard-android-optimize.txt` + `proguard-rules.pro`)· Dart **obfuscation** + `--split-debug-info=symbols/<ver>+<build>` |

> Από Flutter 3.50.1 / AGP 9 το `id("kotlin-android")` **δεν** εφαρμόζεται· χρησιμοποιείται Built-in Kotlin και το `jvmTarget` ορίζεται με `kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }`.

> **Release signing:** `android/key.properties` (gitignored) + keystore **εκτός repo**· χωρίς αυτά το release build σταματά (fail-fast). Το `build_and_setup_final.bat` επαληθεύει με `apksigner` το pinned certificate SHA-256 και απορρίπτει debug certificate ή διαφορετικό digest.

> **AUD-026 — R8 + obfuscation:** το release APK περνά από R8 (minify/shrink, R8 **9.3.16**) και Dart obfuscation. Τα `symbols/<ver>+<build>/` (τοπικά, gitignored) περιέχουν 3 `.symbols` (arm64/armv7/x86_64) + `mapping.txt` του R8 — χρειάζονται για `flutter symbolize` και retrace. Το build-id των symbols πρέπει να ταιριάζει με το `libapp.so` του APK (`llvm-readelf -n`). **Απαραίτητο keep rule:** `-keep class com.google.gson.reflect.TypeToken { *; }` — ο R8 9.3.16, όταν μετονομάζει τη superclass `TypeToken`, γράφει το generic signature ως raw (`Lxxx;` χωρίς `<...>`) και το Gson του `flutter_local_notifications` πετά `TypeToken must be created with a type argument` (χάνονται οι προγραμματισμένες ειδοποιήσεις).

### 2.2 AndroidManifest

| Στοιχείο | Τιμή |
|---|---|
| Permissions | `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`, `USE_BIOMETRIC`, `USE_FINGERPRINT`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE` |
| `MainActivity` | `exported="true"` (launcher) |
| Notification receivers | `exported="false"` |
| `allowBackup` | **`false`** (`android:allowBackup="false"` — AUD-015): κανένα cloud backup |
| `dataExtractionRules` | `@xml/data_extraction_rules` — εξαίρεση **όλων** των domains (root/file/database/sharedpref/external + `device_*`) από cloud backup **και** device-to-device transfer (API 31+) |

### 2.3 iOS / macOS

| Στοιχείο | Κατάσταση |
|---|---|
| `ios/Podfile`, `macos/Podfile` | ❌ **Δεν υπάρχουν** → δεν έχει γίνει ποτέ pod install / build |
| Bundle id (iOS/macOS) | `com.example.familyEconomy` (**διαφέρει** από το Android) |
| `Info.plist` | `NSFaceIDUsageDescription` ✅, display name «Family Economy» ✅ |

> **Versioning iOS/macOS:** το `MARKETING_VERSION = 1.0` στα `project.pbxproj` **δεν** χρησιμοποιείται — το `Info.plist` διαβάζει `$(FLUTTER_BUILD_NAME)`· το `flutter create` θα το ξαναγράψει. Το `Runner.rc` (Windows) γράφεται αυτόματα από το Flutter. Το `Greek.isl` δεν περιέχει έκδοση εφαρμογής.

### 2.4 Web

- `web/index.html` + `web/manifest.json`: τίτλος/όνομα **«Οικογενειακός Προϋπολογισμός»**, `lang=el`, τοπικοποιημένη περιγραφή.
- Έκδοση web: το `flutter build web` παράγει `build/web/version.json` (`version`, `build_number`) από το `pubspec.yaml` — δεν γράφεται με το χέρι.
- Firestore: **memory-only cache** στο Web (χωρίς IndexedDB persistence)· το offline ισχύει μόνο εντός της ανοιχτής καρτέλας — μετά από reload δεν υπάρχει cache (AUD-014).

### 2.5 Windows

- Απαιτεί **Visual Studio 2026 (18.1.1)** + Windows SDK **10.0.26100.0** (βλ. §11 L33).
- ⚠️ Με **VS 2022 17.10.1 + SDK 10.0.22621.0** το build αποτυγχάνει σε linker (LNK2019/LNK1120, Firebase C++ SDK 13.13.1) — βλ. §11 L33.
- Target output: `build/windows/x64/runner/Release/` (release) ή `build/windows/x64/runner/Debug/` (debug) — τοπικό build.

### 2.6 Installer & build script

| Στοιχείο | Τιμή |
|---|---|
| Script | `fam_eco_new.iss` (Inno Setup 6.6.1) |
| AppVersion | `{#MyAppVersion}` — **μόνο** από `/D` του script· χωρίς αυτό → `#error` (δεν υπάρχει fallback) |
| File version (exe) | `VersionInfoVersion={#MyAppVersion}.{#MyBuildNo}` → π.χ. `2.3.1.8` |
| Default dir | `{localappdata}\f_budget` |
| Output | `.\InstallerOutput\FamilyBudgetSetup_v<ver>.exe` (π.χ. `FamilyBudgetSetup_v2.3.1.exe`) |
| Compression | `lzma2/ultra64` |
| Privileges | `PrivilegesRequired=lowest` |
| Εξάρτηση | `Dependencies/VC_redist.x64.exe` (17,7 MB, tracked) |
| Build automation | `build_and_setup_final.bat` (version από pubspec, logs σε `build_logs/`, καθαρό build, pre-flight release signing, `apksigner` έλεγχος pinned certificate SHA-256 πριν το rename, έλεγχος έκδοσης του setup) |
| CI | ❌ **Καμία** (δεν υπάρχει `.github/`) |
| Σημείωση | Το `.iss` χρησιμοποιεί **σχετικές** διαδρομές (`{#SourcePath}` / script dir) → μεταφέρεται σε άλλο PC |
| `InstallerOutput/` | ✅ στο `.gitignore` (38+ MB exe — δεν ανεβαίνει ποτέ) |

---

## 3. Δομή repo & `lib/`

### 3.1 Μετρήσεις

| Στοιχείο | Πλήθος |
|---|---|
| Dart αρχεία στο `lib/` | **161** (0 tracked `*.backup`· τα τοπικά είναι ignored) |
| Σελίδες (`*_page.dart`) | 32 |
| Αρχεία Oil module | 17 (`oil_page.dart` + `oil/` 16) |
| Providers | 7 |
| Μοντέλα | 2 στο `models/` + 5 ορίζονται **μέσα** σε providers (`AccountModel`, `CategoryModel`, `SubcategoryModel`, `TagModel`, `TransactionModel`) |
| `docs/` (legacy) | 15 αρχεία (πίνακες + rules) — δεν αναφέρονται από κώδικα/build |
| `node_modules/` | **Ignored**· υπάρχει τοπικά μόνο μετά από `npm install` / `npm run test:rules` |

### 3.2 Δέντρο `lib/`

```
lib/
  main.dart                     # Entry point, guarded startup (prepareStartup), Firebase init, MultiProvider, MaterialApp, ErrorApp · post-auth maintenance (reconcile → auto cleanup AUD-033)
  firebase_options.dart         # Firebase config ανά πλατφόρμα (5 πλατφόρμες)

  core/
    accessibility/accessibility_service.dart   # Semantics / screen reader (59 αρχεία το χρησιμοποιούν· SPoT helpers E160)
    errors/
      user_message_exception.dart              # L11: εξαίρεση με μήνυμα ασφαλές για χρήστη
    messaging/
      app_messenger.dart                       # L11/E139: κεντρικός presenter (ουρά ανά ScaffoldMessengerState, showWriteOutcome)
    data/
      schema.dart                              # Έκδοση δεδομένων: σταθερές, parser, καθαρή απόφαση (χωρίς Firebase)
      schema_service.dart                      # Gate + migrations + εγγραφή έκδοσης (timeout + cache verify)
      onboarding_defaults.dart                 # E5: σταθερά onboarding ids + 14 κατηγορίες / 95 υποκατηγορίες (καθαρό Dart)
      user_doc_policy.dart                     # E64: cache → server → create, offline codes, timeout 8s (καθαρό Dart)
    services/
      auth_service.dart                        # Firebase Auth API + E64 ensure user document + AUD-013 expected sign-out hooks (signOut/deleteCurrentUser/signIn/register)
      auth_session_watcher.dart                # AUD-013: watcher auth state μετά την εκκίνηση (idTokenChanges → AuthSessionPolicy) + post-frame πλοήγηση
      biometric_auth_service.dart              # LocalAuth API
      biometric_settings_service.dart          # Ενεργό βιομετρικό ανά χρήστη (AUD-009: χωρίς mode)
      connectivity_service.dart                # Online/offline, 2s debounce + AUD-048 pending-online guard + onConfirmedOnline hook (E120)
      database_cleanup_service.dart            # Καθαρισμός παλιών / soft-deleted (chunked, E34) + αυτόματη εκκαθάριση tombstones (AUD-033)
      deletion_guard_service.dart              # SEC-006a: server-confirmed listener στο root doc → lock/αποσύνδεση
      offline_transaction_journal_service.dart # E120: persistent journal κινήσεων σε SharedPreferences ανά χρήστη
      offline_transaction_reconciler.dart      # E120: server read μετά την ουρά → επιβεβαίωση/«δεν καταχωρήθηκε»
      session_cleanup_service.dart             # AUD-016: deferred cache wipe + per-uid prefs σε logout/deletion (best-effort) + hasPendingCleanup (AUD-033)
      session_lock_service.dart                # E109: κλείδωμα σε resume με AppLockPolicy + `obscured` (AUD-017)
      trusted_device_service.dart              # AUD-009: μνήμη συσκευής για fallback κωδικού (prefs, best-effort)
      account_deletion_service.dart            # Πλήρης διαγραφή δεδομένων λογαριασμού: marker → cascade → root → Auth (SEC-005/SEC-005b)
      account_restore_service.dart             # I/O επαναφοράς διαγραμμένου λογαριασμού (E19/E14/E29-E31)
      transactions_actions_service.dart        # CRUD transactions + ενημέρωση υπολοίπων (batch)
    session/
      session.dart                             # userId, defaultCurrency
      session_scope.dart                       # InheritedWidget + extension SessionX
    theme/
      app_theme.dart                           # lightTheme / darkTheme (Material 3)
      ui_tokens.dart                           # ColorsUI, TypographyUI (primaryFont = Roboto)
    utils/
      account_delete_guard.dart                # Φραγή/απόφαση διαγραφής-αρχειοθέτησης λογαριασμού (E7, E26, καθαρό Dart)
      account_budget_usage.dart                # Μέτρηση **όλων** των μη διαγραμμένων budgets ανά λογαριασμό (L26, καθαρό Dart)
      account_balance.dart                     # Κανόνας «μετράει στο υπόλοιπο;» + υπολογισμός (E20, καθαρό Dart)
      account_restore_policy.dart              # Πλάνο επαναφοράς λογαριασμού: skip reasons, απόλυτο υπόλοιπο, chunks (E19/E14, καθαρό Dart)
      account_totals.dart                      # Ένα σημείο αλήθειας για το συνολικό υπόλοιπο (E26, εξαιρέσεις E27)
      amount_parser.dart                       # AUD-034: ενιαίος parser ποσών (καθαρό Dart)
      database_cleanup_policy.dart             # Κανόνας καθαρισμού: ηλικία, soft-deleted, chunks, μηνύματα (E34) + retention/token clock auto purge (AUD-033, καθαρό Dart)
      deletion_guard_policy.dart               # SEC-006a: server-confirmed snapshot → lock/ignore (καθαρό Dart)
      firestore_cache_policy.dart              # AUD-014: persistence/cache ανά πλατφόρμα, one-time legacy Web flag (καθαρό Dart)
      session_cleanup_policy.dart              # AUD-016: pending record, startup action, per-uid keys, no downgrade (καθαρό Dart· AUD-033 auto key)
      subcategory_policy.dart                  # AUD-059/AUD-061: κλειδί/κείμενο/κενό, επιλογή «χωρίς υποκατηγορία» + default id/όνομα (E122, καθαρό Dart)
      stats3_policy.dart                       # E115: ημερολογιακή σύγκριση ημέρας & κλειστοί μήνες (καθαρό Dart)
      stats4_policy.dart                       # E121/E148: περίοδοι μέσων όρων, DST-safe ημέρες, replaceable UUIDs, exclusionsLabel (καθαρό Dart)
      greek_collation_policy.dart              # E125/E154: ενιαία ελληνική collation (trim/κενά/lowercase/ς→σ/τόνοι, raw tie-break, decorate-sort-undecorate) — και σε duplicate checks tags/accounts/κατηγορίες (καθαρό Dart)
      stats_report_policy.dart                 # E123/E124/E125/E126/E152/E155/E156/E158/E159: γραμμές/ταξινόμηση/ομαδοποίηση/σύνολα αναφοράς stats_page & tag report (StatsReportGroup, IDs/flags, StatsTagRef, formatTagNames), without/ορφανά (καθαρό Dart)
      report_selection.dart                    # E148: ενιαία επιλογή λογαριασμών/κατηγοριών/υποκατηγοριών, sync/defaults, φίλτρα SPoT, validation, signature/snapshot, σημειώσεις εξαιρέσεων (καθαρό Dart)
      transaction_write_policy.dart            # AUD-039: κανόνας delete/edit online (καθαρό Dart)
      write_outcome.dart                       # AUD-021/E139: WriteOutcome/WriteOutcomeResult + awaitWriteOutcome (καθαρό Dart)
      scheduled_execution_policy.dart          # AUD-022/AUD-045: due/skip/cancel/reschedule για προγραμματισμένες κινήσεις (καθαρό Dart)
      scheduled_check_policy.dart              # AUD-046: ασφαλής στιγμή διαλόγων, online rising edge, throttle resume 30″, φίλτρο «Κλείσιμο» (καθαρό Dart)
      account_deletion_policy.dart             # Κανόνας πλήρους διαγραφής: σειρά 12 συλλογών, chunks, μηνύματα (SEC-005, καθαρό Dart)
      app_info.dart                            # έκδοση από package_info_plus (footer Επιλογών)
      app_lock_policy.dart                     # E109: κανόνας κλειδώματος σε resume, grace 5s (καθαρό Dart)
      auth_session_policy.dart                 # AUD-013: μετάβαση trackedUid → nextUid σε none/signedIn/expectedSignOut/sessionExpired/accountSwitched (καθαρό Dart)
      biometric_settings_policy.dart           # E65: αλλαγή βιομετρικών που αδυνατίζει την προστασία → επιβεβαίωση (καθαρό Dart)
      budget_batch_policy.dart                 # E139: chunks ≤499 για ενιαία σειρά ops batch writes (καθαρό Dart)
      budget_edit_policy.dart                  # E106/E135–E138/E151: prefill/plan/groupKey/groupActionMembers/carryPreservedToGroup/totalUsed (καθαρό Dart)
      budget_spent_sync_policy.dart            # E101: fingerprint/range για τον μοναδικό δρόμο spent (καθαρό Dart)
      calendar_date_policy.dart                # E140/E141: dateOnly/dayAfter/addDays/startOfWeek/endOfWeek, χωρίς DST (καθαρό Dart)
      category_budget_usage.dart               # E150: μέτρηση ενεργών budgets με strict gate + διπλό match (καθαρό Dart)
      category_lifecycle_policy.dart           # E150/E154: όριο ονόματος 200, nameKey (delegate στο GreekCollationPolicy.sortKey), display order, typed απορρίψεις/απόφαση διαγραφής (καθαρό Dart)
      currency_change_policy.dart              # AUD-031: requiresWarning/warningMessage για αλλαγή default_currency χωρίς μετατροπή ποσών (καθαρό Dart)
      chart_helpers.dart
      currency_formatter.dart
      debug_config.dart                        # _debug = false (logs OFF)
      icon_mapper.dart
      message_policy.dart                      # L11: χρόνοι/χρώματα/contrast/πλάτος + fromError/fromProvider (καθαρό Dart)
      password_change_policy.dart              # E93: κανόνες κωδικού χωρίς trim (login/εγγραφή/αλλαγή, καθαρό Dart)
      monthly_trend.dart                       # MonthlyPoint + computeMonthlyTrend (SPoT: MovementSumPolicy.byMonthOfYear)
      movement_sum_policy.dart                 # E127: ΕΝΑ σημείο αλήθειας για κάθε άθροισμα κίνησης — kindOf/counts/filter/sum/byCategory/bySubcategory/byMonthOfYear/byDay + μητρώο MovementSurface (καθαρό Dart)
      number_display.dart                      # AUD-037: ελληνική εμφάνιση αριθμών (καθαρό Dart)
      offline_transaction_journal.dart         # E120: μοντέλο/κωδικοποίηση journal (IDs/kind/status, καθαρό Dart)
      period_lease_policy.dart                 # E118: lease ανά period key (retain/release, καθαρό Dart)
      period_prefs.dart                        # Ανάγνωση/επιδιόρθωση περιόδου γραφημάτων (E57, καθαρό Dart + prefs)
      privacy_shield_policy.dart               # AUD-017: lifecycle → κάλυμμα ιδιωτικότητας (καθαρό Dart)
      transaction_reference_policy.dart        # E120/AUD-060/E157: έλεγχος αναφορών, λόγοι αποτυχίας, ετικέτες ορφανών, resolveReportReferences/TransactionReportReferenceFields (καθαρό Dart)
    widgets/
      account_password_dialog.dart             # E90: re-auth dialog πριν τη διαγραφή
      calculator_engine.dart
      custom_currency_field.dart
      custom_text_field.dart
      helper_calculator_sheet.dart
      lock_gate.dart                           # E109: overlay κλειδώματος (IgnorePointer/ExcludeSemantics)
      notification_edit_dialog.dart
      notifications_list_widget.dart
      offline_appbar_chip.dart                  # Ένδειξη OFFLINE στην AppBar
      offline_rejected_banner.dart              # AUD-047: μόνιμο banner μη καταχωρημένων κινήσεων (Αρχική + Κινήσεις)
      privacy_shield.dart                      # AUD-017: αδιαφανές κάλυμμα όταν η εφαρμογή δεν είναι ορατή
      startup_error_view.dart                   # Κοινή οθόνη σφάλματος (ErrorApp + AppStart)
      tag_selector_widget.dart

  models/
    budget_model.dart              # BudgetModel: budget_type, περίοδος, spent, matchesTransaction (E140), withGroupIdentity (E136)
    notification_model.dart        # NotificationModel: recurring (series, stop conditions)

  providers/                       # ChangeNotifier (6/7 με StreamSubscription· όχι το ThemeProvider)
    accounts_provider.dart         # AccountModel + AccountsProvider (local balance deltas)
    budgets_provider.dart          # Budgets + in-memory spent· E137/E139: κανένα auto cleanup, typed ενιαία ordered chunked batch writes
    categories_provider.dart       # CategoryModel, SubcategoryModel + firstLoad flag· E150 typed lifecycle/delete-check
    notifications_provider.dart    # Notifications + offline-first scheduling + recurring engine
    tags_provider.dart             # TagModel, TagColorUtil + optimistic CRUD· E154: duplicate checks με GreekCollationPolicy.sortKey, lazy _db
    theme_provider.dart            # ThemeMode (SharedPreferences, χωρίς Firestore)
    transactions_provider.dart     # TransactionModel + per-period cache + φίλτρα

  presentation/
    auth/app_start.dart            # Auth gateway (currency → biometric → schema gate → scheduled → providers)
    auth/login_page.dart
    dialogs/                       # category_actions, category_type_selector, create_type_selector, edit_category
    screens/
      accounts/accounts_page.dart
      budget/budget_page.dart, input_budget_page.dart
      calendar/calendar_page.dart
      categories/expense_categories_page.dart, income_categories_page.dart
      charts/chart_layout_prefs.dart # E87/E94: φόρτωση/αποθήκευση διάταξης (order/visibility/periods)
      charts/chart_registry.dart   # σειρά: graf_1, 2, 3, 4, 5, 7, 6
      charts/graf_1_page.dart .. graf_6_page.dart, graf_7_monthly_trend_page.dart
      charts/general_view_page.dart, view_option_page.dart
      home/home_page.dart
      options/options_page.dart, change_password_page.dart, database_cleanup_page.dart,
              delete_account_page.dart, unit_converter_page.dart
      options/oil_page.dart + oil/ # oil.dart, avg_cost_calculator.dart, purchase_edit_dialog.dart, purchase_delete_dialog.dart, purchase_writes.dart, tank_*.dart, purchase_*.dart, *_card.dart, utils.dart
      scheduled/scheduled_transactions_page.dart
      splash/splash_screen.dart
      stats/stats_page.dart, stats2_averages_page.dart, stats3_page.dart,
            stats4_budget_page.dart, tag_stats_page.dart,
            report_reference_lookups.dart # E157: κοινός adapter providers → TransactionReferencePolicy.resolveReportReferences
      tags/tags_management_page.dart
      transactions/transaction_entry_page.dart, transaction_entry_accounts_step.dart,
                   transaction_entry_details_step.dart, transaction_entry_state.dart,
                   transactions_show_page.dart, widgets/transaction_edit_sheet.dart

  services/
    account_duplicate_service.dart          # Έλεγχος διπλών ονομάτων (E154: GreekCollationPolicy.sortKey) + επαναφορά διαγραμμένων
    notifications_service.dart              # Singleton flutter_local_notifications (Europe/Athens)
    onboarding_service.dart                 # Default account/categories/subcategories
    scheduled_transactions_service.dart     # is_scheduled / is_executed / scheduled_for_date / execution_failed
```

### 3.3 Νεκρός ή ανενεργός κώδικας

**Κανένα γνωστό νεκρό αρχείο.** Ο κώδικας που αφαιρέθηκε (`biometric_gate`, `message_service`, `OfflineBanner`, `recurring_notifications_service`) καταγράφεται στο `oldsessions/` και στο `error_list.md` (E15/L6).

> **Μηνύματα:** όλα περνούν από `core/messaging/app_messenger.dart` (0 άμεσα `SnackBar(` έξω από τον presenter)· guard test στο `test/unit/core/messaging/l11_guard_test.dart`.

---

## 4. Boot & routing

### 4.1 `main.dart` — σειρά εκκίνησης

| # | Ενέργεια | Γραμμή |
|---|---|---|
| 1 | `WidgetsFlutterBinding.ensureInitialized()` (το μόνο βήμα εκτός δοχείου — χωρίς binding δεν μπορεί να υπάρξει UI) | 43 |
| 2 | `try { _startApplication() } catch → runApp(ErrorApp(onRetry: _startApplication))` (E58) | 46–51 |
| 3 | `prepareStartup()` → `ThemeProvider.initialize()` με **όριο 4s**· σε throw/λήξη → log + default theme (**best-effort**) | 76–113 |
| 4 | `NotificationsService().initialize(requestPermissions: false)` με **όριο 6s**· best-effort· η άδεια ζητείται μετά το πρώτο frame (`SplashScreen`) | 96–106 |
| 5 | `ConnectivityService()` — δημιουργείται **μία φορά** (`??=`), μέσα στη guarded ροή· σφάλμα διαδίδεται | 108–109 |
| 6 | `_bootstrap(...)` → `Firebase.initializeApp(options)` (`isRetry` → skip αν `Firebase.apps` δεν είναι κενό) | 228–245 |
| 7 | `FirebaseAuth.authStateChanges().first` με **timeout 2s** → persisted user· `authConfirmed=true` μόνο με πρώτο event (AUD-016) | 252–264 |
| 8 | `Settings` από `FirestoreCachePolicy`: persistence ανά πλατφόρμα (Web off, Android/Windows on), cache 100 MB — **best-effort** (L18) | 275–286 (`Settings` 276–279) |
| 9 | AUD-016: `SessionCleanupService.runStartupCleanup(authConfirmed)` — εκκρεμές logout/deletion· cache wipe με timeout 5s (Web no-op)· per-uid prefs μόνο σε deletion· best-effort | 290–292 |
| 10 | Web: one-time `clearPersistence` παλιάς IndexedDB (`firestore_legacy_web_cache_cleared_v1`, timeout 5s) — **best-effort** | 193–224 · 296 |
| 11 | `if (!kIsWeb) FirebaseFirestore.setLoggingEnabled(DebugConfig.isDebug)` (E133: στο Web δεν αγγίζει το platform singleton) | 301–303 |
| 11α | **E120/E167:** `_setupOfflineReconciler(connectivityService)` — μετά τα Firestore settings, το startup cleanup, το `clearPersistence` (Web) και το logging, πριν το `runApp`: συνδέει `onConfirmedOnline` + `authStateChanges` με τον `OfflineTransactionReconciler` (μία φορά ανά διεργασία) | 305–309 |
| 12 | `runApp(MultiProvider(ThemeProvider, ConnectivityService) → MyApp)` (το `MyApp` είναι πλέον `StatelessWidget` — E15) | 359–370 |
| 13 | **AUD-013:** ορίζονται τα `onSessionExpired`/`onAccountSwitched` του `AuthSessionWatcher.instance` (composition root) και μετά το `runApp` καλείται `start()`· το `resetStartupForTest` καλεί `stop()` | 180 · 329–371 |
| 14 | Σε αποτυχία (connectivity/Firebase) → `ErrorApp`· το «Δοκιμή ξανά» καλεί ξανά το `_startApplication` (ίδια instances, κανένα διπλό listener) | 46–51 · 165–176 |

> **E120 (`2.4.11+51`, βήμα 11α — E167 `2.4.29+69`):** μετά τα Firestore settings, τον καθαρισμό cache/startup cleanup και το Firestore logging, πριν το `runApp` (βήμα 11α), το `_setupOfflineReconciler` συνδέει το `ConnectivityService.onConfirmedOnline` και το `authStateChanges` με τον `OfflineTransactionReconciler` (μία φορά ανά διεργασία). Έτσι το journal ελέγχεται όταν επιβεβαιωθεί η σύνδεση ή όταν εμφανιστεί συνδεδεμένος χρήστης· το `resetStartupForTest` καθαρίζει τη σύνδεση. Guard σειράς: `test/unit/core/startup/main_startup_order_test.dart` (E167).

> **AUD-013 (`2.4.28+68`):** ο `AuthSessionWatcher` ακούει `FirebaseAuth.idTokenChanges()` και αποφασίζει μέσω `AuthSessionPolicy.decide` (καθαρό Dart): `signedIn` (μόνο `_trackedUid`, καμία πλοήγηση), `expectedSignOut` (η έξοδος ξεκίνησε από την εφαρμογή — κανένα teardown), `sessionExpired` (finishLogout(A) → `onSessionExpired` → `detachLock`), `accountSwitched` (finishLogout(A) χωρίς signOut → `onAccountSwitched` → `detachLock`). Πριν από το `finishLogout` καλείται `detachGuard` (`DeletionGuardService.instance.detach()`), ώστε ο guard να μη ακούει τον παλιό χρήστη. Η πλοήγηση γίνεται post-frame με retry μέχρι `true` (unbounded — ο navigator υπάρχει μετά το `runApp`), το `accountSwitched` υπερισχύει εκκρεμούς πλοήγησης στο login, και το `stop()` ακυρώνει εκκρεμή πλοήγηση με generation guard. Το `onSessionExpired` πλοηγεί στο `LoginRegisterPage(initialMessage: MessagePolicy.sessionExpired)` με zero transition (`PageRouteBuilder`), ενώ το `onAccountSwitched` στο `AppStart`. Οι ροές εξόδου/διαγραφής/σύνδεσης σημειώνουν `markExpectedSignOut`/`clearExpectedSignOut` (βλ. §5.7).

### 4.2 `SplashScreen`

| Στοιχείο | Τιμή |
|---|---|
| Animation | 1500 ms (γίνεται 1 ms αν `disableAnimations` / reduce motion) |
| `precacheImage` | `assets/icons/finance1.webp` (logo) |
| Άδεια ειδοποιήσεων | `NotificationsService().requestPermissions()` **post-frame** (χωρίς `await`) — δεν μπλοκάρει την εκκίνηση (E58) |
| Καθυστέρηση πριν τη μετάβαση | **Καμία**· 2500 ms **μόνο** όταν `accessibleNavigation` (να προλάβει να τελειώσει η ανακοίνωση TalkBack) |
| Μετάβαση | `Navigator.pushReplacement → AppStart` (πάντα· το `AppStart` αποφασίζει Login/Home) |

### 4.3 `AppStart` (auth gateway)

| # | Βήμα | Γραμμή |
|---|---|---|
| 1 | `FirebaseAuth.instance.currentUser` → αν `null` → `LoginRegisterPage` | 78–86 |
| 2 | Φόρτωση user document (E64: cache → server → create, χωρίς poll) → `default_currency` (default `EUR`) | 94–126 |
| 3 | **E65:** βιομετρικές ρυθμίσεις από το **ίδιο** doc (0 επιπλέον reads)· αν λείπει (offline + κενό cache) → fail-closed με καθαρό μήνυμα | 128–146 |
| 4 | **AUD-009:** αν `enabled` → `isAvailable()`· διαθέσιμο → `clear(uid)` + `authenticate()` (αποτυχία → exception)· μη διαθέσιμο → `isTrusted(uid)`· χωρίς σημάδι → κωδικός μία φορά (reauth) + `markTrusted(uid)`, ακύρωση/αποτυχία → exception → `StartupErrorView` | 148–185 |
| 5 | **E4 gate:** `SchemaService.checkAndMigrate(...)` με το doc των γραμμών 94–126 (**0 νέα reads**) | 193–198 (μέθοδος 307) |
| 6 | `_runOnboardingIfNeeded` — resume διακοπέντος onboarding | 204 (μέθοδος 327) |
| 7 | `ScheduledTransactionsService.checkAndExecutePendingTransactions(uid)` | 207 (μέθοδος 363) |
| 8 | **Προφόρτωση διάταξης γραφημάτων:** ξεκινά μόλις γίνει γνωστό το `uid` (παράλληλα με 2–7) και περιμένει πριν τη μετάβαση· όριο **500 ms** με fallback `null` | 92, 211 |
| 9 | `MultiProvider` (Accounts, Categories, Transactions, Notifications, Budgets, Tags) + `SessionScope(Session(uid, currency))` + `HomePage(initialChartLayout)` | 214–256 |

> Οι recurring ειδοποιήσεις παράγονται από το `NotificationsProvider` (§5.10)· το νεκρό `recurring_notifications_service.dart` **αφαιρέθηκε** (L6), μαζί με τα σχολιασμένα `generateAhead` εδώ και στο `login_page.dart`.

> **Σειρά σημαντική:** το E4 gate τρέχει **μετά** το βιομετρικό και **πριν** τις scheduled transactions (που γράφουν). `SchemaBlockedException` → typed catch (258) → `StartupErrorView` (423) με «Ξανά» / «Αποσύνδεση». Από `2.3.12+19` το E64 ensure εκτελείται πριν το βιομετρικό· μπορεί να γράψει μόνο όταν ο server επιβεβαιώσει ότι λείπει το doc (E64). Από `2.3.13+20` το βιομετρικό διαβάζεται από το **ίδιο** doc (E65, 0 επιπλέον reads)· αν το doc δεν είναι διαθέσιμο (offline + κενό cache), η είσοδος μπλοκάρει fail-closed με σαφές μήνυμα — το βιομετρικό gate δεν παρακάμπτεται.

> **Από `2.3.17+24` (E87/E88, E94):** η αρχική διάταξη γραφημάτων προφορτώνεται **μία φορά** μέσω `ChartLayoutPrefs.loadWithin(uid)` μόλις γίνει γνωστό το `uid` και περνά στο `HomePage` → `GeneralViewPage(initialLayout)`. Το πρώτο καρέ της Αρχικής δείχνει την τελική διάταξη· αν η ανάγνωση ξεπεράσει τα **500 ms** ή αποτύχει, επιστρέφεται `null` και η σελίδα φορτώνει μόνη της όπως πριν. Κάθε **νέα** `GeneralViewPage` (το `PageView` την καταστρέφει στην αλλαγή καρτέλας) ξαναδιαβάζει τα prefs με όριο **2 s** — το `initialLayout` μένει μόνο για το πρώτο καρέ (E94). Η ίδια προφόρτωση γίνεται και στο `login_page.dart` πριν τη μετάβαση.

> **Από `2.3.25+32` (AUD-009):** το `on_demand` αφαιρέθηκε· με `enabled` ο έλεγχος γίνεται πάντα. Όπου η συσκευή δεν μπορεί να ρωτήσει βιομετρικό (`isAvailable()` = hardware + enrolled· Windows Hello), ζητείται ο κωδικός **μία φορά** και η συσκευή θυμάται (`trusted_device_{uid}`)· χωρίς σημάδι η είσοδος μπλοκάρει fail-closed. Το σημάδι καθαρίζεται όταν υπάρχει βιομετρικό, σε αλλαγή κωδικού και σε διαγραφή λογαριασμού.

> **Από `2.3.21+28` (E109):** μετά το βιομετρικό gate (βήμα 4) και **πριν** τη μετάβαση, το `SessionLockService.attach(uid, bio)` ενεργοποιεί το κλείδωμα στην επιστροφή από background με τις **ίδιες** ρυθμίσεις (0 επιπλέον reads). Το attach γίνεται και στο `login_page.dart` μετά το `ensureUserDocument` (μόνο όταν υπάρχει `data`).

### 4.4 `MyApp` / `ErrorApp`

- **E59 (`2.3.10+17`):** ο `Phoenix` wrapper και η εξάρτηση `flutter_phoenix` **αφαιρέθηκαν** — το `MyApp.build` επιστρέφει απευθείας το `MaterialApp`. Καμία αναφορά δεν έμεινε σε `lib/`/`test/` (`pubspec.lock`: μόνο το `flutter_phoenix` έφυγε, το transitive `nested` προέρχεται από άλλο πακέτο).
- **E15/L6:** το `MyApp` είναι πλέον `StatelessWidget` χωρίς `connectivityService` παράμετρο· δεν υπάρχει `initState`/`dispose` ούτε callback συγχρονισμού. Ο `ConnectivityService` μένει στο `MultiProvider` (`.value`) και το διαβάζουν οι οθόνες.
- `ErrorApp` → κοινό `StartupErrorView` (`core/widgets/startup_error_view.dart`)· **ίδια** κείμενα/ροή. **E147:** `AppTheme.lightTheme`/`darkTheme` + `ThemeMode.system`, `Builder` για `Brightness`, αδιαφανές error-tinted `Scaffold` background (`Color.alphaBlend(getError(0.15), getBackground)`) και tokens `StartupErrorView` (`getError`/`getOnError`/`getTextPrimary`/`getSurface`) — χωρίς Provider/SharedPreferences.
- Το `ErrorApp` είναι stateful· το κουμπί «Δοκιμή ξανά» καλεί ξανά την πλήρη εκκίνηση (`_startApplication`, `main.dart:165–176`) και ανοίγει την εφαρμογή· σε αποτυχία δείχνει το νέο σφάλμα + μετρητή προσπαθειών (L18). Δεν υπάρχει `Phoenix.rebirth`.
- **E58 (`2.3.10+17`):** καμία αρχικοποίηση δεν μένει εκτός δοχείου σφάλματος. Το `prepareStartup` (`main.dart:76`) τρέχει theme (όριο 4s) και notifications (όριο 6s) **best-effort** — σε throw/λήξη γράφει log και συνεχίζει· το `ConnectivityService` δημιουργείται **μία φορά ανά διεργασία** (`??=`, `main.dart:108–109`) μέσα στην ίδια ροή, ώστε ένα σφάλμα να οδηγεί σε `ErrorApp` αντί για κενή οθόνη και το «Δοκιμή ξανά» να μην προσθέτει δεύτερο instance/listener. Η άδεια ειδοποιήσεων ζητείται **μετά το πρώτο frame** (`SplashScreen`, `notifications_service.dart` → δημόσιο `requestPermissions()`), όχι πριν το `runApp`.
- **Retry hardening (`2.3.9+16`, μετά από code review):** η προσπάθεια έχει όριο **20s** (`Future.timeout` + `ignore()` ώστε μια καθυστερημένη ολοκλήρωση να μη βγει uncaught) και σε λήξη εμφανίζεται σχετικό μήνυμα αντί για μόνιμο «Νέα προσπάθεια…»· το κουμπί είναι **disabled** όσο τρέχει (`StartupErrorView.primaryEnabled`, default `true` ώστε το `AppStart` να μη μεταβληθεί)· κάθε αποτυχία/λήξη γράφεται με `DebugConfig.print`.
- `localizationsDelegates`: Material/Widgets/Cupertino.
- `supportedLocales`: `el-GR` (προεπιλογή), `en-US` (fallback).
- `themeMode` από `ThemeProvider` (light/dark/system).
- `builder`: `TextScaler` clamp **0.85 – 1.45** + `AnnouncementOverlay` + `LockGate` (E109: overlay πάνω από τον Navigator· κλειδωμένο → `IgnorePointer` + `ExcludeSemantics` στο περιεχόμενο και αδιαφανής οθόνη).
- **E109 (`2.3.21+28`):** το `SessionLockService.instance.onSignOutRequested` ορίζεται στο composition root (δίπλα στο `DeletionGuardService.onLocked`) — κάνει `AuthService().signOut()` και `pushAndRemoveUntil` στη σελίδα σύνδεσης.
- Κεντρικός presenter μηνυμάτων: `AppMessenger` (`core/messaging/app_messenger.dart`) + `MessagePolicy` (`core/utils/message_policy.dart`) — όλα τα μηνύματα περνούν από εκεί (βλ. §5.5).

---

## 5. Αρχιτεκτονική

### 5.1 Στρώματα — στόχος και πραγματικότητα

| Στρώμα | Ρόλος | Μετρημένη κατάσταση |
|---|---|---|
| Presentation (32 σελίδες + dialogs/widgets) | UI, `context.watch/read` | ✅ |
| Providers (7, `ChangeNotifier`) | State + real-time listeners | ✅ 6/7 με `StreamSubscription` (εξαίρεση: `ThemeProvider`) |
| Core services | Auth, biometric, connectivity, CRUD, cleanup | ✅ |
| `lib/services/` | Notifications, scheduled, onboarding, duplicates | ✅ |
| Firestore | `users/{userId}/...` | ✅ |

**Κανόνας που ισχύει ως πρόθεση, όχι ως πραγματικότητα:** «Firestore μόνο από Providers/Services».
Μετρημένο: **40 άμεσες κλήσεις `FirebaseFirestore.instance` σε 29 αρχεία**

| Στρώμα | Κλήσεις |
|---|---|
| `presentation/` | **15** (σε 9 αρχεία) |
| `providers/` | 9 (σε 6 αρχεία) |
| `services/` | 4 (σε 3 αρχεία) |
| `core/` | 10 (σε 10 αρχεία) |
| `main.dart` | 2 (σε 1 αρχείο) |

### 5.2 Providers

| Provider | Ευθύνη | Ιδιαιτερότητα |
|---|---|---|
| `AccountsProvider` | Λίστα λογαριασμών + **εξαιρέσεις από το σύνολο** (E27) | `updateAccountBalance` **ενεργή** (εγγραφή E20)· οι εξαιρέσεις ζουν εδώ (getter/setter, prefs) ώστε Λογαριασμοί & `graf_4` να δείχνουν το ίδιο σύνολο· η νεκρή `applyLocalBalanceDelta` **αφαιρέθηκε** (E22) |
| `CategoriesProvider` | Categories + subcategories | `firstLoad` flag για UI readiness· `ensureDefaultSubcategory` (AUD-061) γράφει πραγματική default υποκατηγορία «Χωρίς Υποκατηγορία» (E122 — κοινό όνομα για έσοδα/έξοδα· σταθερό id ή auto id, μόνο επιτρεπτά πεδία, normalization με `nameKey`)· **E150:** typed lifecycle CRUD (`create/update/delete…`), `CategoryWriteResult` = written|rejected, `checkCanDelete` server-only (`Source.server` + 5″ → `unknown`) με re-check μέσα στη διαγραφή, lazy `_db` (προαιρετικό `db`), strict budget gate + διπλό match (βλ. §5.20) |
| `TransactionsProvider` | Transactions ανά περίοδο | Cache + φίλτρα· E140: ημερολογιακά όρια ημερομηνιών (`CalendarDatePolicy`)· `getTransactionsForPeriod` επιστρέφει **μόνο εφαρμοσμένες** κινήσεις (E110, default· opt-in `includePendingScheduled`)· `isPeriodReady` (ενεργός listener + cache + εύρος) για spent· **E118:** listeners με lease ανά period key (`core/utils/period_lease_policy.dart`) — `retainPeriod`/`releasePeriod`· ο listener κλείνει μόνο όταν φύγει ο τελευταίος κάτοχος, το cache μένει· 9 σελίδες (Ημερολόγιο, stats3, Προϋπολογισμός, input budget, graf_1/2/3/5/7) |
| `BudgetsProvider` | Budgets + spent | **Μία** διαδρομή: `syncSpentFromCache` + fingerprint (βλ. §5.6)· **E137:** κανένας αυτόματος καθαρισμός ορφανών· **E139:** typed `WriteOutcomeResult`, ενιαία σειρά saves→deletes σε chunks ≤499, optimistic rollback/denied banners (βλ. §8.9) |
| `NotificationsProvider` | Ειδοποιήσεις + scheduling | Timer **2 λεπτών** για catch-up recurring· **E171:** offline-first CRUD/`notifications` μέσω `WriteBatch` + `awaitWriteOutcome` (typed `result` + `localScheduleFailed`, rollback σε denied/failed)· startup diff-reschedule **πριν** το catch-up· `markAsDelivered` atomic spawn (τρέχον + επόμενη εμφάνιση, `Timestamp.now()`, stop condition → μόνο τρέχον) χωρίς αναμονή server· guards `delivered_at`/deleted + lock `_catchUpInProgress`· lazy `_db` + injectable `commitBatch`/`NotificationsService`· **E171 follow-up/E172:** `_scheduleLocalBestEffort` επιστρέφει `false` χωρίς κλήση service σε Web/Windows (`kIsWeb \|\| defaultTargetPlatform == TargetPlatform.windows`) → κανένα `localScheduleFailed`· μόνιμη γραμμή «Σε αυτή τη συσκευή δεν εμφανίζονται ειδοποιήσεις.» στον διάλογο ημέρας Web/Windows |
| `TagsProvider` | Tags | Optimistic CRUD· E154: duplicate checks με `GreekCollationPolicy.sortKey`, lazy `_db` (προαιρετικό `db`) |
| `ThemeProvider` | ThemeMode | Μόνο SharedPreferences — **χωρίς** Firestore |

### 5.3 `TransactionsActionsService` — πόσο «single source of truth» είναι

| Στοιχείο | Μέτρηση |
|---|---|
| Αρχεία που το χρησιμοποιούν | **3** (`accounts_page.dart`, `transactions_show_page.dart`, `transaction_entry_details_step.dart`) |
| Σημεία κλήσης | **12** — `create`, `delete`/`deleteTransactionOffline`, `saveTransactionEdit`/`saveTransactionEditOffline`, `previewAccountDelete` (×3), `archiveAccount`, `restoreArchivedAccount`, `checkBalanceBeforeWrite` (×2) |
| Τι κάνει | Batch write + `FieldValue.increment` στο `current_balance` |
| Pre-check πριν το batch | `checkBalanceBeforeWrite` (AUD-023): φρέσκια ανάγνωση (`Source.serverAndCache`) με όριο 5″· income → `ok` χωρίς ανάγνωση· expense/transfer → έλεγχος source· edit → «νέο υπόλοιπο ≥ 0» σε κάθε λογαριασμό που χρεώνεται (ίδιος/νέος/peer μεταφοράς)· cache/timeout/σφάλμα → `unavailable` → επιτρέπεται |
| Delete/edit (AUD-039) | Online: μία `runTransaction` με **φρέσκια** ανάγνωση self + peer, απόφαση από `core/utils/transaction_write_policy.dart`, typed outcomes (`deleted/saved`, `alreadyDeleted`, `notFound`, `scheduledPending`, `inconsistentPair`)· η offline διαδρομή (`deleteTransactionOffline`/`saveTransactionEditOffline`) επιλέγεται **πριν** την κλήση και κρατά το batch. Αμφίσημη online αποτυχία (timeout/δίκτυο) → «δεν επιβεβαιώθηκε» + reload, **ποτέ** offline batch |
| Τι **δεν** περνά από αυτό | Budgets, categories, tags, notifications, oil, scheduled CRUD — οι λογαριασμοί περνούν **μόνο** για preview/archive/restore |

### 5.4 Ποιος γράφει `current_balance`

| Αρχείο | Αναφορές |
|---|---|
| `core/services/transactions_actions_service.dart` | 23 |
| `services/scheduled_transactions_service.dart` | 3 |
| `providers/accounts_provider.dart` | 4 |
| `presentation/screens/accounts/accounts_page.dart` | 1 |
| `core/services/account_restore_service.dart` | 4 (peer delta / απόλυτο υπόλοιπο / μηδενισμός — E19) |
| `services/account_duplicate_service.dart` | 0 εγγραφές (μόνο ανάγνωση: `_amountOf(data['current_balance'])`) |
| `services/onboarding_service.dart` | 1 |

> Τα `core/utils/account_balance.dart` και `core/utils/account_restore_policy.dart` αναφέρουν το πεδίο **μόνο** ως κανόνα (καθαρό Dart, 0 I/O) — δεν είναι writers.
>
> **AUD-023:** ο έλεγχος επάρκειας (`checkBalanceBeforeWrite`) **διαβάζει** το `current_balance` με φρέσκια ανάγνωση πριν το batch, αλλά **δεν** το γράφει — οι writers παραμένουν οι παραπάνω.

> Άρα το υπόλοιπο **δεν** ενημερώνεται αποκλειστικά από ένα σημείο (όπως ίσχυε σε παλιότερη περιγραφή).
>
> **E20:** ο επανυπολογισμός υπολοίπου **δεν** προσθέτει 7ο writer — η εγγραφή γίνεται από το `AccountsProvider.updateAccountBalance` (ίδιο αρχείο) και ο κανόνας «μετράει στο υπόλοιπο;» ζει στο `core/utils/account_balance.dart`.

### 5.5 Μηνύματα προς χρήστη

**Αρχιτεκτονική (L11):** μία διαδρομή — καμία οθόνη δεν καλεί `ScaffoldMessenger`/`SnackBar` απευθείας.

| Στοιχείο | Ρόλος |
|---|---|
| `core/utils/message_policy.dart` | Καθαρή πολιτική: `MessageKind` (success/info/warning/error), χρόνοι **3/3/5/6s**, semantic χρώματα + max-contrast foreground, πλάτος **560** σε οθόνες >600px, `fromError(e, action:)`, `fromProvider(message, action:)` (allowlist μόνο για τα γνωστά μηνύματα `TagsProvider`), `genericError`, `queuedMessage(isWeb, verification)` — Web queued warning **8s** χωρίς persist (AUD-047), `sessionExpired` (μήνυμα λήξης συνεδρίας, AUD-013) |
| `core/messaging/app_messenger.dart` | Presenter: `success` / `info` / `warning` / `error`, προαιρετικό `actionLabel`+`onAction`, `persist`, `messenger:` για στοχευμένο `ScaffoldMessengerState`. Ουρά ανά messenger (`Expando`)· μη-persist αντικαθίσταται, persistent προστατεύεται. **E111:** μετά το `state.showSnackBar(...)` καλεί ρητά `AccessibilityService.announceLiveRegion(spec.text, assertive: kind == error || warning)` — μόνο ρητή ανακοίνωση, χωρίς δικό του `Semantics`/`liveRegion` wrapper (device-confirmed με TalkBack — §5.9). **E139:** `showWriteOutcome(result)` — κοινή εμφάνιση confirmed/queued/denied/failed/partial για budget writes (Web queued warning 8″ χωρίς persist). **E161:** στο `accounts_page.dart` οι `_show*Snack` είναι η μόνη πηγή ανακοίνωσης (κανένα επιπλέον `announceSuccess`/`announceError`). |
| `core/errors/user_message_exception.dart` | `UserMessageException`: μήνυμα ασφαλές για χρήστη· οτιδήποτε άλλο → `MessagePolicy` generic |
| Guard test | `test/unit/core/messaging/l11_guard_test.dart`: (1) κανένα `SnackBar(` έξω από το `app_messenger.dart`, (2) κανένα raw `$e`/`$error` σε UI sinks (taint tracking ανά αρχείο: πιάνει και `_error = e.toString(); Text(_error)`), εξαιρούνται σχόλια/logging/allowlist `MessagePolicy` και fixtures αυτοελέγχου (E82)· (3) **E161:** μηδέν `announceError(`/`announceSuccess(` στο `accounts_page.dart` + 3 ενιαία μηνύματα σφαλμάτων· (4) **E163:** το `_scaffoldMessengerKey` του `transactions_show_page.dart` δηλώνεται μέσα στο `_TransactionsShowPageState` (state-scoped, όχι top-level) |

> **E163:** το `transactions_show_page.dart` κρατά τοπικό `ScaffoldMessenger` για απομόνωση της σελίδας, αλλά το `GlobalKey<ScaffoldMessengerState>` ανήκει πλέον στο `_TransactionsShowPageState` (κάθε mounted instance έχει δικό της messenger key/ουρά).

| Μέτρηση | Τιμή |
|---|---|
| Άμεσα `SnackBar(...)` στο `lib/` | **0** — μόνο η κατασκευή μέσα στον presenter |
| Αρχεία που καλούν `AppMessenger` | 25 |
| Κεντρικό `MessageService` | **Αφαιρέθηκε** (E15) — αντικαταστάθηκε από το παραπάνω ζεύγος |

### 5.6 Budgets — υπολογισμός spent

**E101 (29/11/2026): μία διαδρομή υπολογισμού — το spent βγαίνει πάντα από τις τρέχουσες κινήσεις.**

| Στοιχείο | Ρόλος |
|---|---|
| `core/utils/budget_spent_sync_policy.dart` | Καθαρό Dart (0 Firebase): `buildSpentFingerprint(...)` — ταξινομημένο αποτύπωμα `id/ποσό/account/category/subcategory/transferGroup/date/type` + `is_scheduled`/`is_executed` (E110) για κινήσεις + πεδία budgets + `rangeKey`· `shouldSyncSpent(...)` → `false` όταν `datasetReady == false` |
| `BudgetsProvider.syncSpentFromCache(...)` (`budgets_provider.dart:162`) | Ο **μόνος** δρόμος: αν το fingerprint/range άλλαξε, καλεί `calculateSpentAmountsFromCache` + `notifyListeners()`· αλλιώς δεν κάνει τίποτα. Καλείται από `budget_page.dart` |
| `BudgetsProvider.invalidateSpentFingerprint()` (`:197`) | Μηδενίζει το αποτύπωμα (app resume) **χωρίς** να αγγίξει το cache |
| `calculateSpentAmountsFromCache(...)` (`:205`) | In-memory, 0 queries· `MovementSumPolicy.sum(... MovementSurface.budgets)` = μόνο έξοδα (doc kind), εκκρεμείς προγραμματισμένες έξω, άθροισμα σε cents· το matching προϋπολογισμού μένει στο `BudgetModel.matchesTransaction` |
| `TransactionsProvider.isPeriodReady(period, start, end)` (`transactions_provider.dart:234`) | «Είναι έτοιμο το dataset;» = ενεργός listener **και** cache **και** ακριβές εύρος. Αποφασίζει **μόνο** τον υπολογισμό, ποτέ τη φόρτωση (δεν δημιουργεί βρόχο σε permission-denied) |

**Αφαιρέθηκαν (E101):** `calculateSpentAmount`, `recalculateAllSpentAmounts`, `_calculateSpentAmountsAsync`, `saveBudget` (0 call sites), `isSpentCachePopulated`, ο μηδενισμός του cache στο `saveBudgetBatch` και ο επανυπολογισμός στο `updateBudgetDates`.

`BudgetModel.matchesTransaction` ακολουθεί το Firestore query: `date >= startDate && date < endDate + 1 ημέρα` — περιλαμβάνει **όλη** την `endDate` (π.χ. 23:59). **E140:** το άνω όριο είναι ημερολογιακή επόμενη ημέρα (`CalendarDatePolicy.dayAfter(endDate)`), όχι `+24h`, και στο `transactions_provider.dart:312-325`.

### 5.7 Session

- `Session(userId, defaultCurrency)` — `core/session/session.dart`
- `SessionScope` (`InheritedWidget`) + `extension SessionX on BuildContext` → `context.session`, `context.sessionOrNull`
- Δημιουργείται στο `app_start.dart` και τυλίγει το tree των providers
- **AUD-013 — αντίδραση σε αλλαγή auth state μετά την εκκίνηση:**
  - `AuthSessionPolicy.decide` (`core/utils/auth_session_policy.dart`, καθαρό Dart): `none` (ίδιος uid/κατάσταση) · `signedIn` (`null → uid` ή `uid A → uid B` με `expectedSignOutUid == A`) · `expectedSignOut` (`uid → null` με `expectedSignOutUid == uid`) · `sessionExpired` (`uid → null` χωρίς αναμενόμενη έξοδο) · `accountSwitched` (`uid A → uid B` χωρίς αναμενόμενη έξοδο).
  - `AuthSessionWatcher` (`core/services/auth_session_watcher.dart`): `start()` (idempotent, ακρόαση `idTokenChanges().map(uid)`), `stop()` (sync· generation guard + ακύρωση subscription/εκκρεμούς πλοήγησης), `markExpectedSignOut(uid)`/`clearExpectedSignOut(uid)`. Το teardown του A ολοκληρώνεται πάντα — μόνο το `stop()` το ακυρώνει. `signedIn` ενημερώνει μόνο `_trackedUid` (η σελίδα σύνδεσης κάνει τη μετάβαση). Για `sessionExpired`/`accountSwitched`: **πρώτα `detachGuard`** (`DeletionGuardService.instance.detach()`, best-effort σε exception) → `finishLogout(A)` (`SessionCleanupService.instance.finishLogout`, best-effort) → post-frame `onSessionExpired`/`onAccountSwitched` με retry μέχρι `true` → `detachLock` (`SessionLockService.instance.detach()`) **μετά** την πλοήγηση.
  - Callbacks (composition root, `main.dart`): `onSessionExpired` → `LoginRegisterPage(initialMessage: MessagePolicy.sessionExpired)` με zero transition· `onAccountSwitched` → `AppStart`· και τα δύο `pushAndRemoveUntil((route) => false)`. Η σελίδα σύνδεσης δείχνει `takeMessage() ?? initialMessage` και ανακοινώνει το `initialMessage` (`announceError`).
  - Expected sign-out hooks (`AuthService`): `signOut()`/`deleteCurrentUser()` σημειώνουν το uid πριν το auth call και καθαρίζουν σε αποτυχία· `signIn()`/`register()` σημειώνουν τον προηγούμενο uid όταν υπάρχει ήδη συνεδρία (Web/άλλη καρτέλα — η πλοήγηση γίνεται από τη σελίδα σύνδεσης) και καθαρίζουν αν επιστρέψει ο ίδιος χρήστης (`signIn`) ή σε `FirebaseAuthException`.
  - `DeletionGuardService.detach()` και `SessionLockService.detach()` κατά το teardown του watcher: το `detachLock` μετά την πλοήγηση ώστε να μη φανούν δεδομένα της παλιάς συνεδρίας. Όριο: σε διαγραφή από άλλη συσκευή, αν το Auth κλείσει τη συνεδρία πριν προλάβει ο DeletionGuard, ο watcher τη χειρίζεται ως λήξη: μένουν οι per-uid προτιμήσεις και εμφανίζεται «Η συνεδρία έληξε» (L57).

### 5.8 Τοπική κατάσταση (SharedPreferences)

| Key | Χρήση |
|---|---|
| `theme_mode` | Επιλογή light/dark/system |
| `excluded_accounts_{uid}` | Λογαριασμοί εκτός συνολικού υπολοίπου & γραφήματος (E27· πηγή: `AccountsProvider`) |
| `chart_order_{uid}` / `chart_visibility_{uid}` | Σειρά & ορατότητα γραφημάτων |
| `{grafN}_period_{uid}` | Επιλεγμένη περίοδος ανά γράφημα |
| `crypto_watched_ids` | Παρακολούθηση crypto (unit converter) |
| `firestore_legacy_web_cache_cleared_v1` | One-time cleanup παλιάς Web cache (AUD-014· μόνο Web) |
| `session_cleanup_pending_v1` | AUD-016: μία JSON εγγραφή (`v`, `mode`=logout/deletion, `uid`) για την εκκαθάριση της επόμενης ψυχρής εκκίνησης |
| `trusted_device_{uid}` | AUD-009: ISO-8601 UTC σημάδι ότι η συσκευή έδωσε τον κωδικό μία φορά (fallback όταν δεν υπάρχει βιομετρικό)· χωρίς λήξη, σβήνεται σε αλλαγή κωδικού και σε διαγραφή λογαριασμού |
| `offline_tx_journal_{uid}` | E120: JSON journal κινήσεων που περιμένουν συγχρονισμό (`v`, `tx`, `kind`, `cat`, `sub`, `at`, `status`, `reason`)· μόνο IDs/κατάσταση, ποτέ ποσά· όριο 50 εγγραφών, καθαρίζεται στη διαγραφή λογαριασμού |
| `auto_cleanup_last_run_{uid}` | AUD-033: millis τελευταίας αυτόματης εκκαθάρισης tombstones (throttle 7 ημερών) |

> **AUD-016/AUD-009:** τα per-uid κλειδιά (`chart_order_{uid}`, `chart_visibility_{uid}`, `{grafN}_period_{uid}`, `excluded_accounts_{uid}`, `trusted_device_{uid}`, `offline_tx_journal_{uid}`, `auto_cleanup_last_run_{uid}`) διαγράφονται **μόνο** στη διαγραφή λογαριασμού· στην αποσύνδεση διατηρούνται (απόφαση 1Β). Τα `theme_mode`, `crypto_watched_ids` και `firestore_legacy_web_cache_cleared_v1` δεν διαγράφονται ποτέ (2Β). Νέα per-uid κλειδιά πρέπει να προστίθενται στο `SessionCleanupPolicy`.

> **Από `2.3.17+24` (E87/E88):** η ανάγνωση των `chart_order_{uid}`, `chart_visibility_{uid}` και `{grafN}_period_{uid}` γίνεται **μόνο** μέσω `ChartLayoutPrefs` (`presentation/screens/charts/chart_layout_prefs.dart`): ζευγάρωμα `(id, visible)` πριν από κάθε μετακίνηση, αφαίρεση άγνωστων/διπλών ids, migration `graf_7` πριν από `graf_6`, περίοδοι μέσω `PeriodPrefs`. Όριο **500 ms** στην εκκίνηση και **2 s** στον editor/refresh· μοναδικός writer παραμένει το `ViewOptionPage`.

### 5.9 Connectivity & accessibility

- `ConnectivityService`: μία φορά ανά διεργασία από `prepareStartup` (`main.dart:108–109`)· 2s debounce πριν επιβεβαιώσει επανασύνδεση· ενημερώνει τις οθόνες με `notifyListeners()` (`isOnline`/`isOffline`/`isConfirmedOffline`). **AUD-048:** `isConfirmedOffline` είναι false όσο εκκρεμεί η επιβεβαίωση online (`_isConfirmingOnline`), με generation guard για stale confirm και guard μετά το `dispose()`. Το `dispose()` δεν καλείται (`.value` provider — L36). Το `onConfirmedOnline` (E120/AUD-033) καλεί post-auth maintenance (reconcile journal → auto cleanup tombstones) μόνο στην επιβεβαιωμένη μετάβαση offline→online· ο auth listener του `main.dart` την καλεί όταν ο χρήστης είναι ήδη online.
- **E146:** κάθε διαδρομή που χρειάζεται το `ConnectivityService` παίρνει το global instance μέσω `ChangeNotifierProvider<ConnectivityService>.value(value: context.read<ConnectivityService>())` — όχι νέο `ConnectivityService()` (ξεκινά `_isOnline=false` και χρειάζεται async check + 2s debounce → ψευδές offline banner), π.χ. στο `options_page.dart` για «Στατιστικά από Tags»/«Στόχο Εξοικονόμησης».
- `AccessibilityService`: χρησιμοποιείται σε **59** αρχεία (semantics/ανακοινώσεις). Debounce **120ms**, ελάχιστο κενό ίδιου μηνύματος **700ms**, early-return σε Web/Windows· όταν η νέα ανακοίνωση είναι ίδια με την τρέχουσα τιμή του `announcementNotifier`, μηδενίζεται ενδιάμεσα (`''`) ώστε να ειδοποιηθεί ξανά ο listener (E111). **E160:** SPoT helpers `semanticButton` / `semanticIconButton` / `semanticMaterialButton` (`container` + `button` + `enabled` + `excludeSemantics` + `onTap`, βλ. §8.10).
- `AnnouncementOverlay` στο `MaterialApp.builder` (μαζί με `TextScaler` clamp 0.85–1.45) — στέλνει `SemanticsService.sendAnnouncement` για κάθε αλλαγή του `announcementNotifier`.

### 5.10 Ειδοποιήσεις (local notifications)

| Στοιχείο | Τιμή |
|---|---|
| Υλοποίηση | `flutter_local_notifications` (singleton) |
| Ζώνη ώρας | `Europe/Athens` (`tz.setLocalLocation`) |
| Android mode | `AndroidScheduleMode.exactAllowWhileIdle` |
| Συχνότητες recurring | `daily` / `weekly` / `monthly` |
| Συνθήκη τερματισμού | `recurring_end_at` **ή** `max_occurrences` |
| Catch-up | Timer **2 λεπτών** (`notifications_provider.dart:263`) |
| Ροή | Offline-first Firestore `WriteBatch` + `awaitWriteOutcome` (E171) → best-effort τοπικός προγραμματισμός/ακύρωση· `localScheduleFailed` warning μόνο όταν υποστηρίζεται τοπικός προγραμματισμός |
| Πλατφόρμες | Android: τοπικές ειδοποιήσεις· **Web/Windows:** παράλειψη τοπικού προγραμματισμού (`kIsWeb \|\| defaultTargetPlatform == TargetPlatform.windows`, E171 follow-up/E172) και μόνιμη διακριτική γραμμή «Σε αυτή τη συσκευή δεν εμφανίζονται ειδοποιήσεις.» στον διάλογο ημέρας (εκτός `_notice`) |

### 5.11 Scheduled transactions

| Στοιχείο | Τιμή |
|---|---|
| Πεδία | `is_scheduled`, `is_executed`, `scheduled_for_date`, `transfer_peer_uuid`, `execution_failed`, `execution_failed_reason`, `execution_failed_at` |
| Έλεγχος στην εκκίνηση | `AppStart → checkAndExecutePendingTransactions` (μόνο online) |
| Περιοδικός έλεγχος | `home_page.dart` — `Timer.periodic(Duration(hours: 1))` (μόνο online, ένας τη φορά) |
| Έλεγχος σε resume/online (AUD-046) | `home_page.dart`: `WidgetsBindingObserver` (`resumed`) + listener στο `ConnectivityService` (rising edge offline→online, χωρίς αντικατάσταση του `onConfirmedOnline`) → `checkAndExecutePendingTransactions` (μόνο online, `_scheduledCheckRunning`)· throttle 30″ στο resume check (`ScheduledCheckPolicy.shouldRunResumeCheck`) |
| Διάλογοι αποτυχημένων (AUD-046) | Μετά από κάθε online έλεγχο (timer/resume/online) + startup: `getFailedScheduledTransactions` → ροή μόνο σε ασφαλή στιγμή (`ScheduledCheckPolicy.canShowDialogs`: resumed, ξεκλείδωτο, όχι `obscured`, Home route current, tab «Αρχική»)· πριν το πρώτο `showDialog` πλήρες `canShowDialogs` (και μετά τα awaits query/`getAccountName`)· μετά από δικό μας διάλογο `canContinueDialogs` (χωρίς `routeIsCurrent` λόγω pop animation)· εκκρεμότητα `_pendingFailedDialogs` καταναλώνεται στην αρχή της ροής, νέο request/exception → `true`, post-frame re-entry (build/tab/route) ή απευθείας νέα είσοδος αν υπάρχει pending μετά την ολοκλήρωση· listeners `locked`/`obscured` μόνο με pending, `Future<bool>` αναβολής, καμία διπλή είσοδος (`shouldStartFlow`) |
| Reference failure «Κλείσιμο» (AUD-046) | `_dismissedReferenceFailures` ανά session: δεν ξαναεμφανίζεται· μόνο νέα αποτυχία ή επόμενη εκκίνηση |
| Ατομικότητα (AUD-022) | Μία `runTransaction` ανά κίνηση (ή ζεύγος μεταφοράς): reads πριν τα writes, guard `is_executed`· επιστρέφει typed `ScheduledExecutionResult` |
| Ακύρωση (AUD-022) | `cancelScheduledTransaction` σε transaction με έλεγχο `is_executed`/ζεύγους· typed `ScheduledCancelOutcome` |
| Επαναπρογραμματισμός (AUD-045) | Online-only `rescheduleFailedTransaction` σε `runTransaction` (server truth): φρέσκια ανάγνωση self + peer (pre-read hint για legacy ζεύγη χωρίς pointers), απόφαση `ScheduledExecutionPolicy.rescheduleDecision`, typed `ScheduledRescheduleOutcome`· καθαρίζει `execution_failed`/`execution_failed_reason`/`execution_failed_at`, γράφει και τα 2 legs μόνο αν το ζεύγος είναι ακέραιο και ομοιότυπα αποτυχημένο· αποτυχία αναφοράς → `ScheduledReferenceFailureException`. UI: offline guard πριν το date picker (`MessagePolicy.scheduledRescheduleNeedsConnection`), `awaitOnlineOutcome` με `TransactionWritePolicy.onlineTimeout`, timeout/αμφίσημη αποτυχία → `MessagePolicy.writeUnconfirmed` χωρίς ψευδή επιτυχία |
| Offline | Καμία εκτέλεση/ακύρωση/επαναπρογραμματισμός· αναβολή εκτέλεσης στον επόμενο έλεγχο (χωρίς offline ουρά)· offline guard πριν το date picker |
| Policy | `lib/core/utils/scheduled_execution_policy.dart` — due ημερομηνία, skip reasons, ακεραιότητα ζεύγους, cancel/reschedule decision |
| Αναφορές (E120) | Πριν από κάθε εκτέλεση, reads κατηγορίας/υποκατηγορίας μέσα στο transaction· αν λείπουν/είναι `deleted` → `referenceMissing` + `execution_failed_reason` (όχι εκτέλεση, χωρίς αλλαγή υπολοίπων)· οι μεταφορές εξαιρούνται |
| Αποτυχία αναφοράς | Ο διάλογος του `home_page` δείχνει τον λόγο και προσφέρει «Διαγραφή»/«Κλείσιμο» (χωρίς «Επαναπρογραμματισμός»)· το `rescheduleFailedTransaction` πετά `ScheduledReferenceFailureException` |
| Journal (E120) | Η δημιουργία προγραμματισμένης κίνησης γράφει `scheduledCreate` πριν το `set` με προαιρετικό doc id· αν η εγγραφή δεν μπει σε ουρά, η γραμμή αφαιρείται |
| Server guard | `firestore.rules`: εκτέλεση μόνο `is_executed` false→true, με `scheduled_for_date.toMillis() <= request.time`· AUD-045: `execution_failed` true→false μόνο με `isRescheduleFailureClear()` (`scheduled_for_date` μελλοντική και αυξημένη, όχι executed/deleted, `execution_failed_reason`/`execution_failed_at` null) |
| Μεταφορές | Cache-only εύρεση κατηγορίας «Μεταφορά»· αν λείπει, δημιουργείται στο ίδιο batch με τα 2 σκέλη (AUD-042) |

### 5.12 Oil module & exports

- Oil: `oil_page.dart` + `oil/` (16 αρχεία) — ρυθμίσεις σε `settings/oil_tank` (`avg_cost_per_liter`, `liters_at_last_purchase`, `price_per_liter`, `dimensions_by_type`), ιστορικό σε `oil_purchases`.
- Oil edit (E169/E177): το edit αγοράς σε ένα atomic `WriteBatch` (αγορά + `oil_tank`) μέσω `PurchaseEditDialog`/`_savePurchaseEdit` + `awaitWriteOutcome` 3s· καθαρές `computeTankFields` (κοινή edit/delete) + `editLitersDelta` σε `oil/avg_cost_calculator.dart`· listener στο `settings/oil_tank` μετά την επιτυχή `_loadSettings` ενημερώνει μόνο τα 3 recalc πεδία + `_hasOilTankDoc`· `TankSettings.save(includeComputedFields: false)` ώστε να μη γράφονται τα recalc πεδία· `purchase_history.dart` δείχνει το `WriteOutcome`.
- Oil add (E174/E178/E179/E180/E181): νέο `oil/purchase_writes.dart` (`savePurchaseAdd`) — atomic `WriteBatch` (αγορά + `oil_tank`) + `awaitWriteOutcome` 3s· νέα/ίδια ημέρα αλλάζει στάθμη/λίτρα/μέσο κόστος, παλαιότερη ημέρα (`isOlderPurchaseDay`/`computePurchaseAdd`) ενημερώνει μόνο ιστορικό + μέσο κόστος με online `get` 3s + Web cache guard· `PurchaseCard` με injectable `onSavePurchase`, validation πριν το saving (E178), υποχρεωτική τιμή υπάρχοντος αποθέματος όταν `avgCostPerLiter <= 0 && currentLiters > 0` (E180), κλείδωμα φόρμας, rollback στάθμης σε late error· κοινός `showLateWriteError` στο `oil/utils.dart`· E181: `handleLateError` με αφαιρεμένη κάρτα → `rootContext`/`rootMessenger` (χωρίς `State.context`).
- Oil delete (E173): νέο `PurchaseDeleteDialog` + `deleteLitersDelta` + `_savePurchaseDelete` — cache read, atomic `WriteBatch` (delete + `oil_tank`), `awaitWriteOutcome` 3s, offline guard inline, spinner/disabled, `PopScope`, inline σφάλμα, pop `WriteOutcome` και μηνύματα από το sheet· αφαίρεση `_recalculateAvgCost`.
- Εξαγωγή δεδομένων: `pdf` + `excel` + `file_picker` σε **5** σελίδες στατιστικών (`stats_page`, `stats2_averages_page`, `stats3_page`, `stats4_budget_page`, `tag_stats_page`).

### 5.13 Διαγραφή & αρχειοθέτηση λογαριασμού (E7, E11, E26, E28)

| Στοιχείο | Τιμή |
|---|---|
| Απόφαση E7 | `core/utils/account_delete_guard.dart` — καθαρό Dart, **0 reads** |
| Είσοδος E7 | `AccountsProvider.accounts.length` (ήδη φιλτραρισμένο: `deleted == false` ∧ `isActive`) |
| Κανόνας E7 | `1` ενεργός → φραγή (warning panel αντί για tile)· `≥2` → επιτρέπεται |
| Απόφαση E26 | `AccountDeleteGuard.decide(activeAccountCount, hasAnyTransaction, budgetsCount, pendingCount, targetIsVisible)` → `delete` / `archive` / `block*` |
| Κανόνας E26 | Διαγραφή **μόνο** χωρίς κινήσεις **και** χωρίς **μη διαγραμμένα** budgets· αλλιώς αρχειοθέτηση· φραγή για τελευταίο ενεργό ή εκκρεμείς προγραμματισμένες |
| Αρχειοθέτηση | `is_active=false` + `archived_at` (client `Timestamp.fromDate`)· `updated_at` = `serverTimestamp`· **1 write, 0 reads, offline-safe**· καμία κίνηση δεν αγγίζεται |
| Σύνολο E26 | `countsInTotal = isActive || archivedAt != null` → οι legacy `is_active=false` χωρίς marker μένουν **εκτός** (0 migration)· υπολογισμός μόνο μέσω `AccountTotals` |
| Αναγνώριση ονόματος | `getAccountByUuid` ψάχνει σε **όλους** τους μη διαγραμμένους (`_accounts`) → σωστό όνομα σε budgets/κινήσεις (E12) |
| Αναφορές (E28) | Φίλτρο λογαριασμών σε `stats_page`/`tag_stats_page` = `accounts + archivedAccounts` (`0` νέα reads, ίδια λίστα σε sync & κάρτα) · υπότιτλος «· Αρχειοθετημένος» · legacy `is_active=false` χωρίς marker μένουν εκτός |
| Preflight E11 | `TransactionsActionsService.previewAccountDelete` — ενεργές κινήσεις λογαριασμού (`account_id` + `deleted`), 0 επιπλέον reads για νέα ζεύγη (peer δείκτες) |
| Μετρήσεις E26 | Το ίδιο preflight δίνει `activeLegCount` + `pendingLegUuids` (`is_scheduled && !is_executed`) — **0 επιπλέον reads** |
| Gate budgets (L26) | Το preflight διαβάζει **1 query** `budgets` (`account_id == uuid`, χωρίς index) και μετρά **όλα** τα μη διαγραμμένα (`deleted != true`, raw maps) → `budgetsCount` / `inactiveBudgetsCount` / `budgetsUnknown`. Αποτυχία ανάγνωσης **δεν** ρίχνει το preflight: φράσσει μόνο τη διαγραφή (η αρχειοθέτηση μένει offline-safe) |
| Πλάνο E11 | `AccountDeleteGuard.buildPlan` → ζεύγη (complete/pending), απλά legs, deltas ανά λογαριασμό |
| Σημασιολογία | Ολοκληρωμένο ζεύγος → **2 legs** + αντιστροφή **και των δύο** υπολοίπων· εκκρεμές (`is_scheduled && !is_executed`) → 2 legs, 0 deltas· μερικό/άγνωστο → μόνο το ενεργό leg, 0 deltas, **χωρίς** marker |
| Marker | `annulled_by_account_deleted: <uuid>` σε **κάθε** ακυρωμένο leg· καθαρισμός με `FieldValue.delete()` στην επαναφορά |
| Εγγραφή | `≤499` writes: **ένα** batch· `>499`: απλά legs → ζεύγη (ποτέ split, deltas **ανά chunk**) → λογαριασμός **τελευταίος** |
| Offline E24 | Φραγή όταν `ConnectivityService.isConfirmedOffline` (`isInitialized && !isOnline && !isConfirmingOnline` — AUD-048) — ατελής cache → ορφανές κινήσεις |
| Executor guard | `_isTransferPairIntact` πριν την εκτέλεση: 2 ενεργά legs, έγκυρο σχήμα, χωρίς marker, σωστοί peer δείκτες → αλλιώς skip + log (**όχι** `execution_failed`, γιατί ο διάλογος `home_page` είναι blocking) |
| Επαναφορά (E19/E14) | `core/services/account_restore_service.dart` (I/O) + `core/utils/account_restore_policy.dart` (κανόνας). `buildRestoreUnits`: ζεύγος επανέρχεται μόνο με 2 legs, **και τα δύο** marked για αυτόν τον λογαριασμό, έγκυρο σχήμα, **υπαρκτούς** λογαριασμούς (και διαγραμμένο peer επιτρέπεται) |
| Κανόνας E19 | Επιστρέφει **μόνο** ό,τι ακύρωσε η διαγραφή· κίνηση χωρίς marker ή **εκκρεμές** ζεύγος μένει κρυφή (με αιτία) |
| Υπόλοιπο επαναφοράς | **Απόλυτο**: `initial_balance + κινήσεις που μετράνε` μέσω `AccountBalanceRules` (cents) — **όχι** εμπιστοσύνη στο `current_balance` (E14) |
| Ροή E19 | offline gate (0 reads) → 4 reads (`Source.server`: account, own tx, marked legs, όλοι οι λογαριασμοί) → πλάνο/προεπισκόπηση → **επανέλεγχος** (ματαίωση σε drift) → chunks → **τελευταίο ατομικό batch** ενεργοποίησης |
| Deltas peers | **Ανά chunk**, μόνο το αντίστροφο του delta της διαγραφής· ο ίδιος ο λογαριασμός **δεν** παίρνει delta (έχει απόλυτο υπόλοιπο) |
| Ενεργοποίηση | Τελευταίο batch: `deleted:false`, `is_active:true`, `archived_at: FieldValue.delete()`, `current_balance: Y` (E29) |
| Marker cleanup | `annulled_by_account_deleted: FieldValue.delete()` σε κάθε επαναφερόμενο leg (E30) |
| «Χωρίς Υπόλοιπο» | Κρύβει **όλα** τα ορατά legs (chunks) → καθαρίζει **όλους** τους markers (χωρίς `updated_at`) → `initial_balance/current_balance = 0` + ενεργοποίηση |
| Ανεκτική ανάγνωση | `DeletedAccountInfo` χωρίς `AccountModel.fromFirestore` (E31)· `CreateAccountOutcome {proceed, closeDialog, keepDialog}` (E33) |
| Μηνύματα | success/error **μετά** το commit (όχι success-first) |
| Κενή κατάσταση | `transaction_entry_page.dart` — μήνυμα + CTA προς καρτέλα «Λογαριασμοί» (`home_page._onTabTap(2)`) |

> Ο κανόνας E7 **δεν** αγγίζει υπόλοιπα· το E11 αντιστρέφει **μόνο** τα deltas των ζευγών μεταφορών που ακυρώνει. Η αρχειοθέτηση (E26) δεν αγγίζει καμία κίνηση και δεν χρειάζεται preflight για εγγραφή· τα budget docs που δείχνουν σε αρχειοθετημένο λογαριασμό συνεχίζουν να δουλεύουν και δείχνουν σωστό όνομα (E12).
>
> **E19 — όπου «επαναφορά», ο κανόνας ζει σε καθαρό Dart** (`account_restore_policy.dart`, 0 I/O). Ο διάλογος (`account_duplicate_service.dart`) παίρνει **μόνο** `ConnectivityService` από το δικό του context (root provider)· `userId`/νόμισμα/όνομα περνούν ως παράμετροι (ο `AccountsProvider` δημιουργείται **μέσα** στο `MaterialPageRoute` του `app_start.dart`).

### 5.14 Καθαρισμός βάσης (E34)

| Στοιχείο | Τιμή |
|---|---|
| Κανόνας | `core/utils/database_cleanup_policy.dart` — καθαρό Dart, **0 I/O** |
| I/O | `core/services/database_cleanup_service.dart` (`users/{uid}/...`, `Source.server`) |
| Εργασίες | Υπενθυμίσεις · Προϋπολογισμοί · Συναλλαγές · **Κατηγορίες & Υποκατηγορίες (μία)** · Δεξαμενή Πετρελαίου |
| Chunking | **Νέο** `WriteBatch` ανά chunk ≤**499** — ποτέ επανάχρηση μετά το `commit()` (E34) |
| Reads | Μόνο single-field equality (`transactions.deleted`, auto selectors `deleted == true`, `categories` unfiltered) + **client-side** φίλτρο ηλικίας → **0 νέα indexes** |
| Υποκατηγορίες | **Nested** `categories/{id}/subcategories` (όχι top-level, όχι `collectionGroup`)· cascade πριν τη διαγραφή κατηγορίας |
| Soft-deleted | Υπενθυμίσεις/προϋπολογισμοί με `deleted:true` διαγράφονται με ηλικία `updated_at` (fallback `created_at`) — E39 |
| Αυτόματη εκκαθάριση (AUD-033) | Μετά το reconcile (online + signed-in): **μόνο** `deleted == true` tombstones σε `transactions`/`notifications`/`budgets`/`tags`· retention **180** ημ. γενικά / **365** ημ. για `annulled_by_account_deleted`· `updated_at` υποχρεωτικό (χωρίς αυτό → παραμένει)· server-side selector `deleted == true` |
| Guards auto | `isOnline` + μη κενό uid + throttle SharedPreferences `auto_cleanup_last_run_{uid}` 7 ημ. **πρώτα** (γρήγορη έξοδος πριν από lock/δίκτυο· null/μελλοντική τιμή → due) + token-clock plausible από ID token (`issuedAtTime`/`expirationTime`, ανοχή 10′) + χωρίς pending session cleanup (`SessionCleanupService.hasPendingCleanup`) + χωρίς `AccountDeletionPolicy.isDeletionPending`/λείπει root doc· κοινό static lock με χειροκίνητο (`_cleanupInProgress`, επανέλεγχος μετά το await των prefs)· timeout 20s σε reads/commits + uid-prefix guard στα refs |
| Εκτός Φάσης 1 | `categories`/`subcategories`: μόνο χειροκίνητα· `accounts`: κανένα αυτόματο cleanup (γνωστό όριο L55) |
| Κριτήρια | Υπενθυμίσεις: διαβασμένη/απορριφθείσα/παραδοθείσα/ληγμένη recurring (με το όριο ηλικίας)/προγραμματισμένη στο παρελθόν · Budgets: `end_date` πριν το όριο ή ανενεργό με ληγμένη λήξη · Συναλλαγές/κατηγορίες: `updated_at` < όριο (χωρίς `updated_at` → **δεν** διαγράφονται) |
| Ροή UI | offline gate (`isConfirmedOffline`) → **πάντα φρέσκια** προεπισκόπηση → επιβεβαίωση με τα φρέσκα πλήθη → εκτέλεση · `PopScope` + κλείδωμα επιλογών κατά την εκτέλεση · info κάρτα αυτόματου καθαρισμού |
| Αποτέλεσμα | **3 καταστάσεις**: `complete` / `partial` (συνέχεια στις υπόλοιπες εργασίες + λίστα αποτυχιών) / `cancelled` (busy μήνυμα)· το `CleanupReport` περιλαμβάνει `tagsDeleted` (αυτόματη εκκαθάριση) |
| Oil | `oil_purchases` (chunked) + `settings/oil_tank` (ξεχωριστό batch)· το `oil_page` ξαναδημιουργεί defaults |
| Επίπτωση | Hard delete κατηγορίας: οι κινήσεις δείχνουν ήδη «Χωρίς κατηγορία»· μόνο `ScheduledTransactionsService.getCategoryName` → «Άγνωστη Κατηγορία/Υποκατηγορία» (L32) |

### 5.15 Πλήρης διαγραφή λογαριασμού (SEC-005)

| Στοιχείο | Τιμή |
|---|---|
| Κανόνας | `core/utils/account_deletion_policy.dart` — καθαρό Dart, **0 I/O** |
| I/O | `core/services/account_deletion_service.dart` (`users/{uid}/...`, `Source.server`) |
| Σειρά | offline guard → διπλή επιβεβαίωση → **reauth** (κωδικός) → `cancelAll` (best effort, πριν το root delete) → marker `deleted:true` + `deleted_at` (**transaction + verify**, SEC-005c) → cascade 12 συλλογών → root doc → `user.delete()` |
| Συλλογές | `transaction_tags`, `transaction_splits`, `attachments`, `account_snapshots`, `settings`, `oil_purchases`, `tags`, `accounts`, `budgets`, `transactions`, `notifications`, `categories` (υποκατηγορίες πριν τις κατηγορίες) — **εκτός** το global `exchange_rates` |
| Chunking | Νέο `WriteBatch` ανά chunk ≤**499**· timeout **20s** ανά ανάγνωση/batch |
| Resume guard | `UserDocOutcome.deletionPending` από `ensureUserDocument` (cache ή server)· το `AppStart` κλειδώνει με οδηγία «Αποσύνδεση»· η σελίδα σύνδεσης προσφέρει «Συνέχισε τη διαγραφή» με τα credentials της φόρμας |
| Μερική αποτυχία | Το root doc **δεν** διαγράφεται· διάλογος με «Συνέχισε τη διαγραφή» (idempotent cascade, χωρίς νέο login) |
| Auth αποτυχία (SEC-005b) | Αν το `user.delete()` αποτύχει μετά το root delete, ξαναγράφεται ο marker `deleted:true`· διάλογος «Η διαγραφή δεν ολοκληρώθηκε» με «Συνέχισε τη διαγραφή»/«Κλείσιμο»· το «Κλείσιμο» αποσυνδέει και η επόμενη σύνδεση συνεχίζει τη διαγραφή. Η `finalizeDeletion()` διαγράφει το root **μόνο αν υπάρχει** (server read): στο πρώτο πέρασμα έχει ήδη διαγραφεί από το cascade, στο retry υπάρχει ο marker (AUD-058) |
| Marker (SEC-005c) | `_writeMarkerConfirmed()`: `runTransaction` + `set(merge:true)` — δεν μπαίνει στην offline ουρά· σε timeout/σφάλμα μία **server read** επιβεβαιώνει το `deleted:true` πριν δηλωθεί αποτυχία. Ο restore marker του SEC-005b μένει **queued επίτηδες** (πρέπει να επιβιώσει restart) |
| Guard 2ης συσκευής (SEC-006a) | `DeletionGuardService`: listener στο `users/{uid}`· μόνο **server-confirmed** snapshots (`!fromCache && !hasPendingWrites`) με missing doc ή `deleted:true` → `cancelAll` (best effort) → `signOut` → πλοήγηση στη σύνδεση με μήνυμα «Ο λογαριασμός διαγράφηκε σε άλλη συσκευή». `attach()` μόνο μετά από επιβεβαιωμένο user doc (`ensured.exists` — όχι σε `skippedOffline`/`skippedError`)· `detach()` σε κάθε `signOut` και self-healing σε listener error/done (E95/E96). `suspend()`/`resume()` γύρω από τις δύο ροές διαγραφής (ίδια συσκευή) |
| Διάλογος κωδικού (E90) | `AccountPasswordDialog`: κενός κωδικός → inline σφάλμα, ο διάλογος μένει ανοιχτός· επιστρέφεται το **raw** κείμενο (όχι trimmed) |
| Auth | `reauthenticateWithPassword` πριν από κάθε προσπάθεια· `requires-recent-login` → **μία** επανάληψη reauth· μετά το root delete μένει μόνο το `user.delete()` |
| Ειδοποιήσεις | `NotificationsService.cancelAllNotifications` best-effort μετά την επιτυχία· οι ειδοποιήσεις άλλων λογαριασμών επανέρχονται στο επόμενο login (diff-based reschedule) |
| UI | `PopScope` + κλείδωμα κουμπιών κατά την εκτέλεση· κανένα raw σφάλμα (L11) |
| Γνωστός περιορισμός | Cache-first (E64): αν το marker γράφτηκε σε **άλλη** συσκευή, η ανίχνευση του resume γίνεται στον επόμενο server read· ο guard SEC-006a κλείνει το παράθυρο εγγραφών περιμένοντας **server-confirmed** snapshot (η cache αγνοείται) |

### 5.16 Αριθμοί & ποσά (AUD-034…037)

**Μία κεντρική γραμματική — κανένας τοπικός parser.** Η είσοδος χρήστη
χρησιμοποιεί κόμμα δεκαδικών και τελεία χιλιάδων· τα αποθηκευμένα διαβάζονται
machine-first, ώστε το `1.500` σε String του Firestore να σημαίνει 1,5.

| Στοιχείο | Ρόλος |
|---|---|
| `core/utils/amount_parser.dart` | `AmountParseResult` (`AmountValid`/`AmountEmpty`/`AmountInvalid`), `AmountFieldPolicy` (money/budget/initialBalance/pricePerLiter/liters/dimension/percentage/converter), `parseAmountInput`, `validateAmountInput`, machine-first `parseStoredAmount`· όριο **1 δισ.**· μη αναγνώσιμο → `null` |
| `core/widgets/custom_currency_field.dart` | Policy-driven πεδίο με tri-state `onResult`, `externalErrorText` και blur formatting **μόνο** σε έγκυρη τιμή |
| `core/utils/number_display.dart` | `decimal` / `percent` / `quantity` / `rate` / `compact` με `el_GR`· ποτέ εκθετική μορφή |
| `core/utils/currency_formatter.dart` | `formatForInput` για prefill — ελληνική μορφή χωρίς σύμβολο νομίσματος |
| Save gates | Κίνηση, προϋπολογισμός (σάρωση όλων των controllers + expand/scroll στην πρώτη κατηγορία), αρχικό υπόλοιπο λογαριασμού και δεξαμενή πετρελαίου (δέσμευση ορατών διαστάσεων + scroll στην κάρτα) ελέγχουν πριν από την εγγραφή |
| Restore/duplicate | `AccountRestoreFailure.unreadableAmount`: μη αναγνώσιμο αποθηκευμένο ποσό → ματαίωση πριν από κάθε γραφή· επανέλεγχος και του fresh plan |
| Oil / converter / stats4 | Τιμή/λίτρα έως 3 δεκαδικά, διαστάσεις έως 2· converter χωρίς όριο 1 δισ. και με 10 δεκαδικά· ποσοστό στόχου ακέραιο 1–50 |

**Κανόνας:** νέα πεδία ποσού χρησιμοποιούν `CustomCurrencyField` + policy· νέες
εμφανίσεις χρησιμοποιούν `NumberDisplay`/`CurrencyFormatter` — όχι
`double.parse`, `toStringAsFixed` ή τοπικά `tryParse`.

### 5.17 Offline journal & έλεγχος αναφορών κινήσεων (E120, AUD-047)

| Στοιχείο | Ρόλος |
|---|---|
| `core/utils/transaction_reference_policy.dart` | Καθαρές αποφάσεις: `ok` / `catalogNotLoaded` (επιτρέπεται με επαλήθευση) / `category|subcategoryMissing|Deleted|Hidden` (μπλοκάρισμα)· κοινά μηνύματα/λόγοι αποτυχίας· ετικέτες ορφανών (`Διαγραμμένη κατηγορία/υποκατηγορία`)· E157: `resolveReportReferences`/`TransactionReportReferenceFields` (normalized ids, orphan labels/flags, `withoutSubcategoryLabel` — καθαρή συνάρτηση με injected lookups) |
| `CategoriesProvider.checkReferences` | Χρησιμοποιεί τον **πλήρη** τοπικό κατάλογο (`findCategoryByUuid` / `findSubcategoryByUuid`, μαζί με deleted/hidden)· αν ο κατάλογος δεν έχει φορτώσει → `catalogNotLoaded` (η κίνηση επιτρέπεται και επαληθεύεται στον συγχρονισμό) |
| Σημεία ελέγχου | Άμεση καταχώρηση και προγραμματισμένη κίνηση (`transaction_entry_details_step.dart`)· επεξεργασία (`transactions_show_page.dart`) — πριν από κάθε εγγραφή, οι μεταφορές εξαιρούνται |
| `core/utils/offline_transaction_journal.dart` | Μοντέλο/encode/decode (`v=1`, `kind` = `create`/`edit`/`scheduledCreate`/`delete`, `status` = `pending`/`rejected`)· μόνο IDs/κατάσταση, όριο 50 με προτεραιότητα στα pending (θυσιάζονται πρώτα τα παλαιότερα rejected) |
| `core/services/offline_transaction_journal_service.dart` | SharedPreferences ανά χρήστη, σειριακό read-modify-write (να μη χάνονται γρήγορες εγγραφές), best-effort χωρίς να μπλοκάρει την κίνηση |
| `core/services/offline_transaction_reconciler.dart` | `waitForPendingWrites` (όριο 10s) → `Source.server` read κάθε γραμμής· υπάρχον doc → καθαρισμός· `delete`: ισχύει αν το doc λείπει ή έχει `deleted:true`, αλλιώς `rejected`· απών doc με χαμένη αναφορά → `rejected` + ειδοποίηση (ουδέτερο κείμενο, timeout 3s)· timeout/offline → postpone, το journal μένει· `_publishRejected` ειδοποιεί μόνο σε πραγματική αλλαγή της λίστας |
| `core/widgets/offline_rejected_banner.dart` + `MessagePolicy` (AUD-047) | Μόνιμο banner (Αρχική + Κινήσεις): τίτλος/πλήθος, έως 3 γραμμές + «+N ακόμη», υπόδειξη, «Κατάλαβα» → `clearRejected` + κενό notifier (καθαρίζει **όλα** τα rejected· το clear δεν επαναφορτώνει τη λίστα Κινήσεων — early return στο `_onRejectedChanged`, E134)· `queuedMessage(isWeb, verification)`· Web warning 8″ **χωρίς persist** (memory-only ουρά)· `onLateError` → immediate reconcile· auth listener καθαρίζει το notifier σε sign-out/sign-in |
| Outcome | Offline `queued` + μήνυμα «θα επαληθευτεί με τον επόμενο συγχρονισμό»· **καμία** αυτόματη επανεγγραφή· ο χρήστης καλείται να καταχωρήσει ξανά |
| AUD-060 | Οι αναφορές σε διαγραμμένη/κρυφή κατηγορία ή υποκατηγορία εμφανίζονται με ετικέτα και **δεν** χάνονται από σύνολα/γραφικά· καμία εγγραφή ή διόρθωση δεδομένων· το φίλτρο τύπου για ορφανή κατηγορία χρησιμοποιεί το πρόσημο του ποσού |

> Το journal δεν περιέχει ποσά/σημειώσεις και δεν αντικαθιστά την εσωτερική ουρά του Firestore· ο έλεγχος γίνεται με rules + reconciliation. Για `edit`, η επιβεβαίωση βασίζεται στις αναφορές του server doc (ίδιες/άλλες)· αλλαγή μόνο ποσού χωρίς αλλαγή αναφοράς δεν διακρίνεται από επιτυχημένη εγγραφή (L43).
>
> **E139 (budgets):** τα budget writes δεν χρησιμοποιούν αυτό το journal· η έκβασή τους είναι typed `WriteOutcomeResult` με Web queued warning (βλ. §8.9, L49).

### 5.18 Ενιαίο άθροισμα κινήσεων — SPoT (E127)

**Αρχή:** κανένα UI αρχείο δεν αποφασίζει μόνο του τι είναι έξοδο ή πώς αθροίζεται. Όλα τα σημεία καλούν το `core/utils/movement_sum_policy.dart` (καθαρό Dart, 0 Firebase/I-O).

| Στοιχείο | Ρόλος |
|---|---|
| `Movement` | Ελάχιστο συμβόλαιο (`id`, `amount`, `date`, `accountId`, `categoryId`, `subcategoryId`, `transferGroupId`, `rawType`, `isScheduled`, `isExecuted`) — το `TransactionModel` το υλοποιεί (`rawType` = ακατέργαστο `transaction_type`, nullable) |
| `MovementSumPolicy.kindOf` | Είδος **ανά κίνηση**: `transfer_group_id` → doc `transaction_type` → πρόσημο ποσού. Καμία εξάρτηση από κατηγορία/κατάλογο |
| `MovementSumPolicy.counts` | Ένας κανόνας ένταξης: εκκρεμείς προγραμματισμένες έξω (E110, μέσω `AccountBalanceRules.isPending`), μεταφορές/μέλλον/from–to/λογαριασμός/κατηγορία/υποκατηγορία/κατάλογος ανά επιφάνεια |
| `MovementSurface` + `surfaces` | Μητρώο 16 επιφανειών (`graf1Income/Expense`, `statsReport`, `tagStats`, `stats2/3/4`, `budgets`, `monthlyTrend`, `graf2/3/5`, `graf6List`, `calendarMonth`, `inputBudgetOn/Off`) με σταθερές: `futureMode`, `kinds`, `mode` (net/gross), `catalogRestricted`, `positiveOnly` |
| `sum` / `byCategory` / `bySubcategory` / `byMonthOfYear` / `byDay` | Αθροίσματα σε **cents** (`AccountBalanceRules.centsOf`) με **μία** στρογγυλοποίηση στο τέλος· `bySubcategory` κρατά buckets «χωρίς»/«ορφανή» (graf_5, stats2/4) |
| `MovementTotal` | `net`, `gross`, `count`, `netOf/grossOf/countOf(kind)` — το mode της επιφάνειας κρίνει τι εμφανίζεται |
| `catalogRestricted` | Οι κινήσεις με κατηγορία εκτός ορατού καταλόγου (deleted/hidden) δεν μετράνε σε γραφήματα/stats2/3/4/ημερολόγιο — **E128 🚫 WITHDRAWN (21/12/2026)** ως μη εφαρμόσιμο (νέες κινήσεις απαιτούν ορατή κατηγορία· διαγραφή με κινήσεις μπλοκάρεται από `checkCanDelete`· μόνη hidden η «Μεταφορά», εκτός επιφανειών) — η συμπεριφορά μένει ως έχει για legacy |

**Καταργήθηκαν (E127):** `TransactionsProvider.getFilteredTransactionsForPeriod`, `getIncomeTransactions`, `getExpenseTransactions`, `groupByCategory`, `groupBySubcategory` (και τα `movementType`/`categoryTypeOf`) — η πηγή είναι μόνο το policy. Το `graf_6` δεν έχει δικό του Firestore query: διαβάζει την ίδια περίοδο του `TransactionsProvider`, φιλτράρει με `graf6List`, εμφανίζει **έως 100** γραμμές και την ένδειξη «Εμφανίζονται 100 από N» (τα φίλτρα εφαρμόζονται πριν το όριο).

**Φρουροί:** `test/unit/core/utils/movement_sum_policy_test.dart` (κανόνας είδους/ένταξης/AUD-059), `movement_sum_parity_test.dart` (παλιά vs νέα συμπεριφορά με **δηλωμένες** διαφορές doc-type vs category), `movement_sum_guard_test.dart` (κάθε επιφάνεια έχει spec και χρήση· καμία τοπική άθροιση `+= x.amount`· ο provider δεν ξαναπέκτησε διπλά φίλτρα), `graf_6_page_test.dart` (όριο 100, είδος από το doc, empty state).

### 5.19 Επιλογή αναφορών & εξαιρέσεις «Στόχου Εξοικονόμησης» (E148)

| Στοιχείο | Ρόλος |
|---|---|
| `ReportSelection` (`core/utils/report_selection.dart`, καθαρό Dart) | Ενιαία πηγή επιλογής για `stats4_budget_page` και `stats_page`: maps `selectedAccounts`/`selectedCategories`/`selectedSubcategories`, `syncAccounts`/`syncCategories`/`syncSubcategories`, `set*Selection`, `hasAny*Selection`, `filterSets` (collapse πλήρους επιλογής → κενό φίλτρο = χωρίς περιορισμό· E114/AUD-060 `withoutSubcategory`/`orphan`), deterministic `signature()`/`copy()` και `exclusionLabels()` (`Λογαριασμός: X`, `Κατηγορία: Y`, `Κατηγορία › Υποκατηγορία`) |
| `stats4_budget_page.dart` | Checkboxes για ενεργούς + αρχειοθετημένους λογαριασμούς και κατηγορίες/υποκατηγορίες εξόδων (νέοι λογαριασμοί/κατηγορίες επιλεγμένοι· νέα υποκατηγορία `NewSubcategoryDefault.followCategory`). Loading guard (`AccountsProvider`/`CategoriesProvider.isLoading`) πριν τους ελέγχους· validation «τουλάχιστον ένας λογαριασμός / μία κατηγορία ή υποκατηγορία». Snapshot `ReportSelection.copy()` + `exclusionLabels` στο `_CalcInput`· signature στην ακύρωση/αλλαγή επιλογής· `_recompute` φιλτράρει πριν από `firstExpense`/`resolveWindow` με `MovementSumPolicy.optionsFor(MovementSurface.stats4, ...)` (eligible + windowOptions) |
| `stats_page.dart` | Refactor στα ίδια `ReportSelection`/`filterSets`: νέοι λογαριασμοί/κατηγορίες ξεκινούν ξετσεκαρισμένοι (`defaultSelected: false`), νέα υποκατηγορία παίρνει `wasFullySelected` (AUD-060) |
| `stats4_policy.dart` | `Stats4Policy.exclusionsLabel(labels, max: 3)`: `Εξαιρούνται: …` με `+N ακόμη`· εμφάνιση σε αποτελέσματα, διάλογο αποθήκευσης, Excel/PDF (`max: 10`) και ρητή προειδοποίηση στον διάλογο ότι παλιοί προϋπολογισμοί εξαιρούμενων κατηγοριών διαγράφονται και δεν επανέρχονται |
| `options_page.dart` | Η διαδρομή stats4 παρέχει το υπάρχον `ChangeNotifierProvider<AccountsProvider>.value(value: context.read<AccountsProvider>())` |

**Φρουροί:** `test/unit/core/utils/report_selection_test.dart`, `stats4_policy_test.dart`, `stats4_budget_page_test.dart`.

### 5.20 Κύκλος ζωής κατηγοριών/υποκατηγοριών (E150)

| Στοιχείο | Ρόλος |
|---|---|
| `CategoryLifecyclePolicy` (`core/utils/category_lifecycle_policy.dart`, καθαρό Dart) | Ένα σημείο αλήθειας για όνομα/σειρά/απορρίψεις: `CategoryNameValidation` (trim, κενό, max **200 UTF-16 code units** (`.length`) — ίδιο με `strMax(name, 200)`), `CategoryLifecyclePolicy.nameKey` (delegate στο `GreekCollationPolicy.sortKey`: trim + σύμπτυξη κενών + lowercase + τελικό `ς`→`σ` + τόνοι/διαλυτικά), `nextDisplayOrder` (max+1 από raw docs· κενό → 1), typed `CategoryWriteRejection` (`emptyName`/`nameTooLong`/`duplicateCategoryName`/`duplicateSubcategoryName`/`blockedTransactions`/`blockedBudgets`/`checkUnknown`) και `CategoryDeleteDecision` (`CategoryDeleteOutcome`: `allowed`/`blockedTransactions`/`blockedBudgets`/`unknown`· `canDelete`/`message`/`rejection`) |
| `CategoryBudgetUsage` (`core/utils/category_budget_usage.dart`, καθαρό Dart) | Μέτρηση **ενεργών** budgets για το gate διαγραφής: strict `deleted == false && is_active == true` (legacy χωρίς `is_active` ή ανενεργά δεν μπλοκάρουν)· match **πάντα** `category_id` και, για υποκατηγορία, **και** `subcategory_id` (τα `sub-1…n` επαναλαμβάνονται ανά κατηγορία) |
| `CategoriesProvider` | Όλα τα reads/writes μέσω lazy `_db` (`FirebaseFirestore? db` προαιρετικό στον constructor). `checkCanDelete`: `Source.server` + timeout **5″**· transactions `category_id`+`deleted:false` (+`subcategory_id`), μετά budgets `category_id`+`deleted:false`+`is_active:true` (+`subcategory_id`), `limit(1)`· κάθε σφάλμα/timeout/offline → `unknown` (καμία διαγραφή). Τα `deleteCategory`/`deleteSubcategory` **επαναλαμβάνουν** τον έλεγχο πριν το write. Writes μόνο επιτρεπτά πεδία: update `name`/`icon_index`/`updated_at`, delete `deleted`/`updated_at`· create πλήρες doc με `display_order` από το policy· client-side μοναδικότητα ονομάτων (L52). **E166:** `updateCategory`/`updateSubcategory` παραλείπουν τον duplicate check όταν το `nameKey` του νέου ονόματος ταιριάζει με το `existing` (`findCategoryByUuid`/`findSubcategoryByUuid`) — edit μόνο εικονιδίου/άλλων πεδίων δεν μπλοκάρεται από legacy ζεύγη που διαφέρουν μόνο σε τόνους/διαλυτικά· πραγματική μετονομασία ελέγχεται κανονικά. `CategoryWriteResult` κρατά **είτε** `WriteOutcome` **είτε** typed rejection — ποτέ μετάφραση rejection σε `failed`. Tests-only hooks: `readQuery`/`readTimeout` |
| `expense_categories_page.dart` / `income_categories_page.dart` | `Set<String> _checkingIds` ανά σελίδα (κλειδί `cat:<uuid>` / `sub:<cat>:<uuid>`): προσθήκη πριν το `checkCanDelete`, αφαίρεση σε `finally`, αγνόηση διπλού tap (χωρίς spinner/νέο widget). Οι handlers παίρνουν τον provider από το `Consumer` (όχι `context.read<CategoriesProvider>()` — το `State.context` είναι πάνω από το `ChangeNotifierProvider` της σελίδας). Το `CategoryActionsDialog` παίρνει `deleteDecision` και δείχνει πρώτα το ελληνικό policy μήνυμα· μετά από πραγματική εγγραφή καλείται `AppMessenger.showWriteOutcome`· σε rejection εμφανίζεται μόνο το μήνυμα χωρίς `showWriteOutcome` |
| `edit_category_dialog.dart` / `category_actions_dialog.dart` | `EditCategoryDialog`: `maxLength: 200` + policy validation/trim, διατηρεί **ακριβώς** `errorText: _nameError` (E81 / `l11_guard_test.dart`). `CategoryActionsDialog`: δυναμικό policy μήνυμα για blocked/unknown, κρύβει το κουμπί διαγραφής όταν `!deleteDecision.canDelete` και δείχνει banner warning |
| `category_writes_guard_test.dart` | Architecture guard: απαγορεύει απευθείας writes σε `categories`/`subcategories` εκτός allowlist (`onboarding_service`, `scheduled_transactions_service`, `database_cleanup_service`, `categories_provider`) και στενής εξαίρεσης μόνο στο chunk του `transactions_actions_service.dart` με `'type': 'transfer'` + `'is_system': true` + `SetOptions(merge: true)`· ελέγχει checklist markers σελίδων/dialog και απαγορεύει `FirebaseFirestore`/`ConnectivityService`/`MessagePolicy`/`context.read<CategoriesProvider>` στις σελίδες |

**Φρουροί:** `test/unit/core/utils/category_lifecycle_policy_test.dart`, `category_budget_usage_test.dart`, `test/unit/providers/categories_provider_test.dart`, `test/unit/presentation/dialogs/category_dialogs_test.dart`, `category_writes_guard_test.dart`.

> **Advisory (L51):** ο έλεγχος διαγραφής δεν είναι atomic guarantee· κίνηση/budget από άλλη συσκευή ή εκκρεμής offline εγγραφή μπορεί να περάσει μετά τον έλεγχο. Γι' αυτό ο έλεγχος επαναλαμβάνεται μέσα στη διαγραφή, αλλά το read→write παράθυρο παραμένει ανοιχτό. **L52:** μοναδικότητα ονόματος μόνο client-side (χωρίς server constraint). **L53:** stale ids σε `included_subcategory_ids` (διαγραμμένη/άγνωστη υποκατηγορία) μένουν ως έχουν· δεν ταιριάζουν σε καμία κίνηση.

### 5.21 Αναφορές & Στατιστικά από Tags — collation/ομαδοποίηση (E125, E126, E152, E153, E155–E159)

| Στοιχείο | Ρόλος |
|---|---|
| `GreekCollationPolicy` (`core/utils/greek_collation_policy.dart`, καθαρό Dart, 0 deps) | `sortKey`: trim + σύμπτυξη κενών (`\s+`, συμπ. NBSP) + lowercase + τελικό `ς`→`σ` + αφαίρεση τόνων/διαλυτικών (precomposed χάρτης + combining marks U+0300–U+036F)· `comparePrepared`/`compare` με raw tie-break. Γνωστό όριο: τα πολυτονικά (U+1F00–U+1FFF) δεν αποσυντίθενται. Χρήση: `StatsReportPolicy.sortRows`, `StatsTagReportPolicy.sortRows`, `TagsProvider.tags`, `stats2_averages_page` ταξινόμηση υποκατηγοριών, E154/E166 duplicate checks (`TagsProvider`, `AccountDuplicateService`, early-exit edit λογαριασμού/κατηγοριών/υποκατηγοριών) και `CategoryLifecyclePolicy.nameKey` (delegate)· decorate-sort-undecorate με προϋπολογισμένα κλειδιά |
| `StatsReportPolicy` (`core/utils/stats_report_policy.dart`, καθαρό Dart) | `StatsReportRow` φέρει `accountId`/`categoryId`/`subcategoryId` + flags `categoryOrphan`/`subcategoryOrphan`· `StatsReportGroup<T>{key,label,rows}`· `groupRows` → `List<StatsReportGroup>` σε σειρά πρώτης εμφάνισης με σταθερά κλειδιά: category → `categoryId` / `orphanGroupKey` (`__orphan__`) / `noneGroupKey` (`SubcategoryPolicy.withoutSubcategoryKey`), subcategory → `categoryKey\u0000subKey`, account → `accountId` / `__orphan__`, day/month → label, none → `allMovementsGroupLabel` (`Όλες οι Κινήσεις`)· `subtotals(List<StatsReportGroup>)` ανά `group.key`. Ομώνυμες οντότητες με διαφορετικά IDs μένουν ξεχωριστές ομάδες (ίδιες ετικέτες)· ορφανά ίδιου τύπου ενώνονται σε κοινή ομάδα· κενή κατηγορία → κενή ετικέτα. Δημόσιο `sortRows(List<StatsReportRow>, StatsSortOption)` αναλλοίωτο |
| `StatsTagReportPolicy` (στο ίδιο policy) | `StatsTagReportRow` με `List<StatsTagRef>{id,name,color}` (χωρίς split σε `, `) + IDs/flags, `StatsTagSortOption`/`StatsTagGroupOption` (ίδια labels/order με τα πρώην private enums του `tag_stats_page`)· grouping tag με ταξινομημένα unique tag IDs (dedupe, ομώνυμα tags ξεχωριστά)· χωρίς tags → `__none__`/`Χωρίς Tag`· `total`/`subtotals`/`groupRows` όπως το report· E155/E156/E159: `StatsTagReportRow.tagNames` = `StatsTagReportPolicy.formatTagNames(tags)` (unique + collation, `late final` μία φορά ανά γραμμή — ίδια μορφοποίηση και στο `stats_page`)· sort Tag με προϋπολογισμένα `names`/`key` στον decorated comparator |
| `TransactionReferencePolicy.resolveReportReferences` + `report_reference_lookups.dart` | E157/E159: κοινή επίλυση αναφορών γραμμής report από providers (`buildReportReferenceResolver` → `accountLookup`/`categoryNameLookup`/`subcategoryLookup` μία φορά ανά αναφορά, χωρίς provider deps στο policy)· `TransactionReportReferenceFields`: normalized ids, `orphanCategoryLabel`/`orphanSubcategoryLabel` + flags, `withoutSubcategoryLabel`· null κατηγορία → κενή ετικέτα· E158: ετικέτα ομάδας υποκατηγορίας χωρίς κενά μέρη/βέλη (`_subcategoryGroupLabel`: μόνο το διαθέσιμο μέρος) |
| `stats_page.dart` / `tag_stats_page.dart` | Rows με IDs/flags μέσω `buildReportReferenceResolver` (κοινός adapter, E157/E159· ορφανά από τους καταλόγους, `deleted/hidden`)· preview/DataTable/Excel/PDF ανά `StatsReportGroup` με `subtotals[group.key]`· chips από `row.tags` (E152)· `stats_page` tagNames μέσω `StatsTagReportPolicy.formatTagNames` (E156/E159)· guards `_groupBy != none` διατηρούνται |
| `stats2_averages_page.dart` | E153: κοινές ετικέτες `TransactionReferencePolicy.orphanCategoryLabel`/`orphanSubcategoryLabel` αντί hardcoded «Άγνωστη …»· E125: ταξινόμηση υποκαταστηριών με `GreekCollationPolicy` |

**Φρουροί:** `test/unit/core/utils/greek_collation_policy_test.dart`, `stats_report_policy_test.dart`.

### 5.22 Έλεγχοι διπλότυπων ονομάτων — κοινή ελληνική collation (E154, E166)

| Στοιχείο | Ρόλος |
|---|---|
| Κανόνας | Ένας κανόνας παντού: `GreekCollationPolicy.sortKey` (trim + σύμπτυξη κενών συμπ. NBSP + lowercase + τελικό `ς`→`σ` + αφαίρεση τόνων/διαλυτικών/combining marks). Χωρίς νέο policy/helper. |
| `TagsProvider` | `createTag`/`updateTag` ελέγχουν διπλότυπο με `sortKey` στους μη διαγραμμένους (το `updateTag` εξαιρεί το ίδιο uuid)· `updateTag` ελέγχει μόνο για μη κενό `name`. Lazy `_db` (`FirebaseFirestore? db` προαιρετικό, ίδιο πρότυπο με `CategoriesProvider`) για tests χωρίς Firebase singleton. |
| `AccountDuplicateService` | `activeAccountNameExists` συγκρίνει `AccountsProvider.accounts` (= ενεργοί, μη deleted — όχι αρχειοθετημένοι/legacy inactive) με `sortKey`, εξαιρώντας `excludeUuid`· `findDeletedAccountByName` συγκρίνει μόνο `deleted == true` docs με `sortKey` (κενό όνομα → `null`) και δέχεται προαιρετικό `db` για tests (όπως `AccountRestoreService`). |
| `accounts_page.dart` | Το early-exit «δεν άλλαξε το όνομα» πριν το `checkForEditAccount` χρησιμοποιεί `sortKey(newName) == sortKey(account.name)`: αλλαγή μόνο τόνων/διαλυτικών/τελικού σίγμα/κενών/πεζών-κεφαλαίων θεωρείται ίδιο όνομα (δεν τρέχει duplicate check). Ο πραγματικός έλεγχος γίνεται στο service. |
| `CategoriesProvider` (E166) | `updateCategory`/`updateSubcategory`: αν το `nameKey` του νέου ονόματος ταιριάζει με το `existing` (`findCategoryByUuid`/`findSubcategoryByUuid`) → παράλειψη duplicate check (ίδιο early-exit με accounts· edit μόνο εικονιδίου δεν μπλοκάρεται από ζεύγη που διαφέρουν μόνο σε τόνους/διαλυτικά)· αλλιώς κανονικός έλεγχος με `exceptUuid`· η `CategoryNameValidation` προηγείται πάντα. |
| `CategoryLifecyclePolicy.nameKey` | Delegate στο `GreekCollationPolicy.sortKey` — ένας κανόνας και για duplicate checks κατηγοριών/υποκατηγοριών και για την εύρεση default υποκατηγορίας (χωρίς migration δεδομένων, μόνο συγκρίσεις). |

**Φρουροί:** `test/unit/providers/tags_provider_test.dart`, `test/unit/services/account_duplicate_service_test.dart`, `test/unit/core/utils/greek_collation_policy_test.dart`, `test/unit/core/utils/category_lifecycle_policy_test.dart`, `test/unit/providers/categories_provider_test.dart`.

> **L54:** οι έλεγχοι διπλότυπων tags/λογαριασμών είναι client-side (όπως L52 για κατηγορίες) — δεν υπάρχει server constraint· δύο συσκευές offline μπορούν να δημιουργήσουν ίδιο όνομα στο read→write παράθυρο.

---

## 6. Firestore μοντέλο

### 6.1 Συλλογές — ενεργές vs δηλωμένες

| Συλλογή | Χρήση στον κώδικα (`lib/`) |
|---|---|
| `users/{uid}` | ✅ σε όλη την εφαρμογή |
| `transactions` | ✅ |
| `categories` (+ `subcategories`) | ✅ |
| `accounts` | ✅ |
| `notifications` | ✅ |
| `budgets` | ✅ |
| `oil_purchases` | ✅ |
| `settings` (doc `oil_tank`) | ✅ |
| `tags` | ✅ |
| `exchange_rates` | ⚠️ **0** — μόνο `import-data.js` / `docs/` |
| `access_allowlist` | **6** — top-level, μόνο console/Admin SDK· φραγή SEC-008 ⏸️ **ανενεργή** |
| `account_snapshots` | ⚠️ **0** |
| `attachments` | ⚠️ **0** |
| `transaction_splits` | ⚠️ **0** |
| `transaction_tags` | ⚠️ **0** |

> Οι 5 τελευταίες υπάρχουν στους **κανόνες** και στα **legacy docs/**, αλλά η εφαρμογή δεν τις διαβάζει/γράφει. Τα tags αποθηκεύονται ως **array** πεδίο μέσα στο transaction (`'tags': [...]`), όχι σε `transaction_tags`.

### 6.2 Πεδία ανά συλλογή (βασικά, από `toMap`)

**accounts**

```
uuid (doc id), user_id, name, initial_balance, current_balance, currency,
account_type, icon_index, color, is_active, display_order,
created_at, updated_at, deleted, archived_at (nullable Timestamp — E26)
```

> `archived_at != null` ⇒ αρχειοθετημένος: `is_active=false` αλλά **μετράει** στο σύνολο (`countsInTotal`). Legacy docs με `is_active=false` **χωρίς** `archived_at` μένουν εκτός συνόλου (χωρίς migration).

**transactions**

```
uuid (doc id), user_id, account_id, category_id, subcategory_id,
date (Timestamp), amount (signed), currency, exchange_rate, notes,
attachment_path, transaction_type ('income'|'expense'|'transfer'), transfer_group_id,
transfer_peer_uuid, transfer_peer_account_id,
annulled_by_account_deleted (uuid — E11 marker, καθαρίζεται στην επαναφορά),
is_recurring, recurring_schedule_id, tags (array), location_lat, location_lng,
is_split, is_scheduled, is_executed, scheduled_for_date,
execution_failed, execution_failed_reason, execution_failed_at,
created_at, updated_at, last_modified_device_id, deleted
```

**categories / subcategories**

```
categories:    uuid, user_id, name, type, icon_index, color, is_system, hidden,
               display_order, created_at, updated_at, deleted
subcategories: uuid, user_id, category_id, name, icon_index, ...
```

> **E5:** τα docs που δημιουργεί το first-time onboarding έχουν **σταθερά** ids — `cat-income-1…6`, `cat-expense-1…8`, `sub-1…n` ανά γονέα, default λογαριασμός `default-account` και ειδική κατηγορία μεταφοράς `cat-transfer` (`lib/core/data/onboarding_defaults.dart`). Έτσι δύο συσκευές που τρέχουν onboarding με stale cache γράφουν το **ίδιο** document αντί για διπλότυπα. Τα υπόλοιπα docs της εφαρμογής παραμένουν uuid v4 / auto-id.

**budgets**

```
uuid, user_id, name, budget_type (total|category|subcategory),
category_id, subcategory_id, account_id, period_type,
start_date / end_date (YYYY-MM-DD strings), amount, currency,
alert_threshold, allow_overspend, is_active,
included_account_ids (string[], nullable — E149), included_subcategory_ids (string[], nullable — E149),
created_at, updated_at, last_modified_device_id, deleted
```

> **E135:** `budget_type: 'total'` παραμένει μόνο για legacy docs· η εφαρμογή δεν δημιουργεί πλέον τέτοια και τα κρύβει από λίστα/ενέργειες/αθροίσματα (§8.9).
> **E149:** `included_account_ids` / `included_subcategory_ids` = προαιρετικό scope επιλογής από το stats4 (`null` = χωρίς περιορισμό — και legacy docs χωρίς τα πεδία). `BudgetModel` κανονικοποιεί (ταξινόμηση, κενή → `null`, αφαίρεση `__none__`) και το `matchesTransaction` εφαρμόζει τομή με `account_id` και, για `category` budget, scope υποκατηγοριών μόνο με πραγματικό `subcategory_id` (νέα υποκατηγορία μετά την αποθήκευση δεν μετρά). `toMap` γράφει τα πεδία μόνο όταν δεν είναι `null`· λόγω `merge: true` + omit-null + `copyWith ??`, παλιό doc κρατά το scope του όταν δεν αλλάζει· στην επεξεργασία (`input_budget_page`/`BudgetEditPolicy`) το account scope διατηρείται μόνο αν μείνει ίδιος ο `account_id` και σβήνεται σε αλλαγή λογαριασμού (subcategory scope διατηρείται)· αλλαγή scope αλλάζει το fingerprint του `BudgetsProvider.syncSpentFromCache`. Το `AccountBudgetUsage` μετρά μόνο `account_id == uuid` — stale id σε scope είναι αθώο.

**notifications**

```
uuid, user_id, device_id, type, title, message, scheduled_for,
related_id, related_type, delivered_at, read_at, dismissed_at,
is_recurring, frequency (daily|weekly|monthly), frequency_interval,
skip_weekends, series_id, occurrence_index, recurring_end_at, max_occurrences,
created_at, updated_at, last_modified_device_id, deleted
```

**tags**

```
uuid, user_id, name, color, created_at, updated_at, deleted
```

**oil_purchases**

```
uuid, purchase_date (ISO string), price_per_liter, liters, created_at
```

**settings / `oil_tank`**

```
avg_cost_per_liter, liters_at_last_purchase, price_per_liter, dimensions_by_type, ...
```

**users/{uid}** (root doc)

```
uuid, user_id, username, email, display_name, is_guest, auth_provider,
default_currency, preferred_language, fingerprint_enabled,
biometric_mode ('always'|'on_demand' — legacy, δεν γράφεται πλέον),
onboarding_completed, last_sync_at, created_at, updated_at,
last_modified_device_id, deleted,
schema_version (int), schema_updated_at (Timestamp)
```

> **E4:** `schema_version` = έκδοση **δεδομένων** ανά χρήστη (`baseline = current = 1`). Αν το πεδίο λείπει ⇒ baseline. Το `schema_updated_at` είναι **πληροφοριακό** — καμία απόφαση δεν βασίζεται σε αυτό (μπορεί να είναι `null` μέχρι τον συγχρονισμό).
> **Δεν** υπάρχει αντίγραφο σε SharedPreferences: το root doc είναι διαθέσιμο offline σε Android/Windows (`FirestoreCachePolicy`, 100 MB — `main.dart:276–279`)· στο Web μόνο εντός της ανοιχτής καρτέλας (AUD-014).

### 6.3 Indexes (`firestore.indexes.json`)

| # | Πεδία | Χρήση (query) | Κατάσταση |
|---|---|---|---|
| D1 | `account_id ASC`, `deleted ASC`, `date ASC`, `__name__ ASC` | Budgets spent **ανά λογαριασμό** — in-memory (`budgets_provider.dart:205`, §5.6) | ✅ ενεργό |
| D2 | `account_id ASC`, `deleted ASC`, `date DESC`, `__name__ DESC` | Κινήσεις λογαριασμού (`transactions_show_page.dart:160-180`) | ✅ ενεργό |
| D3 | `category_id ASC`, `deleted ASC`, `date ASC`, `__name__ ASC` | — κανένα τρέχον query (equality-only → index merging) | ⚠️ legacy |
| D4 | `deleted ASC`, `date ASC`, `__name__ ASC` | Περίοδος: `TransactionsProvider.loadPeriod` (`transactions_provider.dart:312-325`) + budgets spent in-memory (`budgets_provider.dart:205`, §5.6) | ✅ ενεργό |
| D5 | `deleted ASC`, `date DESC`, `__name__ DESC` | — κανένα τρέχον query (Γράφημα 6 διαβάζει `TransactionsProvider`· §5.18) | ⚠️ legacy |
| D6 | `is_scheduled ASC`, `is_executed ASC`, `deleted ASC`, `scheduled_for_date ASC`, `__name__ ASC` | Προγραμματισμένες + executor (`scheduled_transactions_service.dart:403-411, 1259-1268`) | ✅ ενεργό |
| D7 | `user_id ASC`, `is_scheduled ASC`, `is_executed ASC`, `deleted ASC`, `scheduled_for_date ASC`, `__name__ ASC` | — κανένα query δεν φιλτράρει `user_id` | ⚠️ legacy |

Σύνολο: **7** composite indexes (**4 ενεργά + 3 legacy**), `fieldOverrides: []`, όλα `COLLECTION` / `SPARSE_ALL`.

> **E150:** τα queries του `CategoriesProvider.checkCanDelete` είναι **equality-only** (transactions: `category_id`, `deleted`, προαιρετικά `subcategory_id`· budgets: `category_id`, `deleted`, `is_active`, προαιρετικά `subcategory_id`) → index merging· **κανένα νέο composite index** (D3 παραμένει legacy).

> ⚠️ **Deploy:** το CLI διαγράφει indexes που λείπουν από το αρχείο. Ποτέ `--force` και ποτέ «Yes» σε prompt διαγραφής. Το αρχείο πρέπει να είναι **καθρέφτης** του deployed.
> ✅ **Guard:** `test/unit/core/data/firestore_indexes_test.dart` απαιτεί τα signatures **D1, D2, D4, D5, D6** — το D5 παραμένει στο αρχείο/guard παρότι legacy (χωρίς τρέχον query).

### 6.4 Δομικά χαρακτηριστικά

- Όλα τα δεδομένα χρήστη ζουν **κάτω από `users/{uid}`** (εκτός από το global `exchange_rates` και το admin-only `access_allowlist`).
- **Soft-delete παντού**: `deleted: boolean` αντί για πραγματική διαγραφή — εκατοντάδες αναφορές σε όλο το `lib/`.
- Sync πεδία: `uuid` (παντού ως doc id / αναφορά), `updated_at`, `last_modified_device_id`, `deleted` — από δεκάδες έως εκατοντάδες αναφορές.
- **Διαγραφή λογαριασμού χρήστη**: **client-side cascade** (SEC-005, `AccountDeletionService`) — marker `deleted:true` → 12 συλλογές (υποκατηγορίες πρώτα) → root doc → Auth user. Το Firestore δεν κάνει cascade από μόνο του· το `DatabaseCleanupService` παραμένει για επιλεκτικό καθαρισμό παλιών δεδομένων + αυτόματη εκκαθάριση tombstones (AUD-033).
- **Αυτόματη εκκαθάριση tombstones (AUD-033):** μόνο `deleted == true` σε `transactions`/`notifications`/`budgets`/`tags` με ηλικία `updated_at` > 180 ημ. (παλαιότερο από 180 ημέρες· 365 για `annulled_by_account_deleted`)· `accounts` χωρίς auto cleanup· `categories`/`subcategories` μόνο χειροκίνητα (E34).
- Αναφορές μεταξύ docs γίνονται με **uuid strings** (`account_id`, `category_id`, `transfer_group_id`), όχι με document references.

---

## 7. Κανόνες ασφάλειας & όρια

### 7.1 Πραγματικοί κανόνες (`firestore.rules`)

| Path | Επιτρεπτό |
|---|---|
| `users/{userId}` (root doc) | `read, create, update, delete` — μόνο ιδιοκτήτης |
| `users/{uid}/accounts` | `read, create, update, delete` — μόνο ιδιοκτήτης |
| `users/{uid}/tags` | ίδιο |
| `users/{uid}/transactions` | ίδιο |
| `users/{uid}/budgets` | ίδιο |
| `users/{uid}/notifications` | ίδιο |
| `users/{uid}/transaction_splits` | ίδιο |
| `users/{uid}/transaction_tags` | ίδιο |
| `users/{uid}/attachments` | ίδιο |
| `users/{uid}/account_snapshots` | ίδιο |
| `users/{uid}/settings` | `read, write` — μόνο ιδιοκτήτης |
| `users/{uid}/oil_purchases` | `read, create, update, delete` — μόνο ιδιοκτήτης |
| `users/{uid}/categories/{categoryId}` | `read, create, update, delete` — μόνο ιδιοκτήτης (explicit match) |
| `users/{uid}/categories/{categoryId}/subcategories/{subcategoryId}` | `read, create, update, delete` — μόνο ιδιοκτήτης (explicit match, χωρίς recursive wildcard) |
| `exchange_rates/{rateId}` | `read: true` (δημόσιο) · `write: false` |
| `access_allowlist/{email}` | `read, write: if false` — μόνο console/Admin SDK (SEC-008 — ⏸️ ανενεργό) |

Συνθήκη σε όλα: `isSignedIn() && request.auth.uid == userId && userId != ""`.

**SEC-006b — guard γονέα:** κάθε `create` σε υποσυλλογή απαιτεί επιπλέον `parentActive()` (και το `update` του `settings` — E107):

```
exists(/databases/$(database)/documents/users/$(userId))
  && get(/databases/$(database)/documents/users/$(userId))
       .data.get('deleted', false) != true
```

Το `Map.get(key, default)` είναι υποχρεωτικό — τα κανονικά docs δεν έχουν πεδίο `deleted`. Εφαρμόζεται σε όλα τα `create` και, ως εξαίρεση, στο `update` του `settings` (E107): (α) τα updates σε διαγραμμένα docs αποτυγχάνουν κατά κανόνα με not-found, αλλά το `settings/oil_tank` γράφεται με `set(merge)` και φράσσεται ρητά· (β) το cascade delete πρέπει να μείνει ελεύθερο (εκείνη τη στιγμή ο marker είναι `deleted:true`)· (γ) τα batched writes έχουν όριο **20 access calls** — ένα `get` ανά doc θα το έσπαγε στα chunks των 499· το `settings` γράφεται μόνο μεμονωμένα, άρα 2 access calls ανά update είναι ασφαλή. Το root doc και το `exchange_rates` δεν απέκτησαν `parentActive()`.

**SEC-007 — validation πεδίων:** το root create/update ελέγχει τύπους και όρια ανά πεδίο (`display_name`/`username` ≤ 120, `email` ≤ 254, `currency` ≤ 8, `language` ≤ 20, `biometric_mode` σε `['always','on_demand']` όταν υπάρχει, `created_at` timestamp, `updated_at` timestamp ή string ≤ 40 για παλιούς clients). Tier A (budgets/accounts/transactions) ελέγχει τα πεδία που γράφει ο client· Tier B (tags, notifications, splits, transaction_tags, attachments, account_snapshots, settings, oil_purchases, categories) μόνο καθολικούς ελέγχους: `user_id` (αν υπάρχει/άλλαξε), `keys().size() <= 60`, `parentActive()` στο create (και στο update του `settings`). `schema_version`/`schema_updated_at` μένουν εκτός ελέγχων. Εξαίρεση (E108): στα `transactions` επιτρέπεται και create-tombstone — μόνο `deleted:true`, `updated_at` (timestamp) και προαιρετικά `annulled_by_account_deleted` ≤128 — ώστε το offline-safe `set(merge)` σε σκέλος που λείπει να μη σπάει το batch· το `parentActive()` ισχύει κανονικά και τα πλήρη creates/updates δεν αλλάζουν. Κάθε create-tombstone κάνει 2 access calls (`exists` + `get`)· σε batches ισχύει το όριο των 20.

**AUD-009 — legacy `biometric_mode`:** η εφαρμογή δεν γράφει πλέον το πεδίο (ούτε στο create ούτε στο update)· υπάρχοντα docs το κρατούν ως έχει και οι κανόνες το δέχονται μόνο με τιμή (`['always','on_demand']`), οπότε **δεν** απαιτείται αλλαγή/deploy rules.

**SEC-008 — allow-list δημιουργίας (⏸️ ΑΝΕΝΕΡΓΟ από 29/11/2026, βλ. `oldsessions/61-sec008-deferred.md`):** όταν ενεργό, το πλήρες root create απαιτεί `exists(access_allowlist/{lower(email)})`· το marker create (`deleted`, `deleted_at`, `updated_at`) επιτρέπεται χωρίς allow-list (SEC-005b) και η έξοδος από `deleted` απαιτεί allow-list. Read/update υπαρχόντων docs δεν αλλάζουν.

**AUD-022 — ατομική εκτέλεση προγραμματισμένων:** στο `update` των `transactions` η μετάβαση `is_executed` false→true επιτρέπεται μόνο όταν το doc δεν είναι `deleted`/`execution_failed`, έχει `scheduled_for_date` και ισχύει `scheduled_for_date.toMillis() <= request.time.toMillis()`· η ημερομηνία δεν αλλάζει κατά την εκτέλεση και δεν επιτρέπεται οπισθοχώρηση `scheduled_for_date` σε κανένα update. Το `is_scheduled` επιτρέπεται μόνο true→false (ποτέ false→true)· το `is_executed` μόνο false→true (ποτέ true→false).

**AUD-039 — φραγή update σε διαγραμμένη κίνηση:** το `allow update` των `transactions` απαιτεί επιπλέον `deletedUpdateOk()`: αν `resource.deleted != true` ισχύουν οι υπάρχοντες έλεγχοι· αν είναι `true`, επιτρέπεται **μόνο** (α) un-delete (`deleted:false`, χωρίς marker, `affectedKeys` ⊆ `deleted`/`annulled_by_account_deleted`/`updated_at`) ή (β) καθαρισμός marker σε doc που παραμένει διαγραμμένο (`affectedKeys` ⊆ `annulled_by_account_deleted`/`updated_at`). Δεύτερο soft delete, επεξεργασία ποσού/ημερομηνίας/σημειώσεων ή un-delete που αφήνει marker → `permission-denied`.

**AUD-045 — επαναπρογραμματισμός αποτυχημένης προγραμματισμένης:** στο `update` των `transactions`, το `execution_failed` μπορεί να γίνει `true` μόνο από `false`/απών· η μετάβαση `true→false` επιτρέπεται μόνο μέσω `isRescheduleFailureClear()`: όχι `executed`/`deleted`, `is_scheduled == true`, αύξηση `scheduled_for_date` και μελλοντική τιμή (`> request.time`), `execution_failed_reason == null` και `execution_failed_at == null`. Επιπλέον `execution_failed_reason` (null ή ≤128) και `execution_failed_at` (null ή timestamp) επικυρώνονται όταν αγγίζονται.

**E120 — αναφορές κατηγορίας/υποκατηγορίας:** το `create` (πλήρες, όχι tombstone) και κάθε `update` που αλλάζει `category_id`/`subcategory_id` απαιτούν `categoryRefOk()`: αν υπάρχει `category_id`, πρέπει να υπάρχει το doc `categories/{category_id}` και `deleted != true`· αν υπάρχει `subcategory_id`, αντίστοιχα το nested `subcategories/{subcategory_id}` (ίδιοι έλεγχοι). Ελέγχεται **μόνο** το `deleted` — μια `hidden` αναφορά επιτρέπεται για παλιές κινήσεις· οι μεταφορές (`transaction_type == 'transfer'`) εξαιρούνται· αν το `category_id` λείπει/null, ο έλεγχος περνά (legacy). Το `categoryReferenceChanged()` περιορίζει τον έλεγχο στα updates που όντως αλλάζουν αναφορά, ώστε τα υπόλοιπα (π.χ. εκτέλεση scheduled) να μένουν φθηνά. Κόστος: 2 access calls ανά doc (έως 4 για κατηγορία+υποκατηγορία).

**E150 — κατηγορίες/υποκατηγορίες (χωρίς αλλαγή rules):** `name` ≤ 200 UTF-16 code units (`.length` — ίδιο με το `String.size()` των rules, όχι runes) σε create/update· explicit allowlists σε create/update (category update επιτρέπει μόνο `name`, `icon_index`, `color`, `is_system`, `hidden`, `display_order`, `updated_at`, `deleted`, `created_at` μόνο transfer, `last_modified_device_id`· subcategory update μόνο `name`, `icon_index`, `updated_at`, `deleted`) και `categoryActive(categoryId)` σε subcategory create/update. Δεν υπάρχει server-side name uniqueness (L52) ούτε server-side block διαγραφής (L51).

Emulator tests: `tools/rules_test/firestore.rules.test.js` → `npm run test:rules` (αποτελέσματα και αναλυτικές περιπτώσεις: `oldsessions/`).

### 7.2 Όρια της validation — τι **δεν** καλύπτεται

| Θέμα | Κατάσταση |
|---|---|
| Validation πεδίων (τύποι, όρια, υποχρεωτικά) | ⚠️ μερική (SEC-007): root + Tier A (budgets/accounts/transactions)· Tier B μόνο καθολικοί έλεγχοι |
| Όρια μεγέθους εγγράφων/ arrays | ⚠️ `keys().size() <= 60` ανά doc· όρια string ανά πεδίο σε root/Tier A |
| Διαχωρισμός ρόλων (admin/user) | ⚠️ allow-list δημιουργίας — ⏸️ ανενεργή (SEC-008)· ρόλοι στην εφαρμογή δεν υπάρχουν |
| Server-side έλεγχοι (Cloud Functions) | ❌ δεν υπάρχουν |
| Cascade διαγραφής | ❌ στους κανόνες — η εφαρμογή το κάνει **client-side** (SEC-005, `AccountDeletionService`) |
| Guard γονέα σε update/delete | ❌ σκόπιμα — μόνο στα `create` (SEC-006b), με εξαίρεση το `update` του `settings` (E107)· τα orphan updates απορρίπτονται από το not-found του Firestore |
| Αναφορές κατηγορίας (E120) | ✅ σε create/αλλαγή αναφοράς· όχι σε ίδιο-id legacy update· `hidden` επιτρέπεται· missing `category_id` περνά (legacy) |

### 7.3 Όρια ασφάλειας του μοντέλου

- Η απομόνωση βασίζεται **αποκλειστικά** στο `request.auth.uid == userId`.
- Η **δημιουργία** root doc δεν έχει φραγή (SEC-008 ⏸️ ανενεργό από 29/11/2026 — `oldsessions/61-sec008-deferred.md`)· η υποδομή `access_allowlist` (6 docs, id = πεζό email) παραμένει έτοιμη για επανενεργοποίηση.
- Ο client έχει πλήρη δικαιώματα **μέσα** στον δικό του χώρο, εντός των τύπων/ορίων των SEC-007 (συμπεριλαμβανομένης διαγραφής του root `users/{uid}`).
- Μετά τη διαγραφή, ο server αρνείται **νέα** docs σε υποσυλλογές (SEC-006b) και **updates** στο `settings` (E107)· τα υπόλοιπα υπάρχοντα μπορούν να διαβαστούν/ενημερωθούν/διαγραφούν μόνο όσο το root doc υπάρχει (μετά το root delete το Firestore επιστρέφει not-found).
- Το `exchange_rates` είναι **δημόσια αναγνώσιμο** και μη εγγράψιμο από clients.
- Το τοπικό cache του Firestore: Android/Windows persistent με όριο **100 MB**· Web **memory-only**. Android: FBE + app sandbox + `allowBackup=false`· Windows: at-rest μόνο με BitLocker/Device Encryption. Το `clearPersistence()` δεν είναι secure erase (AUD-014).
- **AUD-016:** σε αποσύνδεση/διαγραφή γράφεται `session_cleanup_pending_v1`· το cache καθαρίζεται στην **επόμενη ψυχρή εκκίνηση**, πριν από την πρώτη ανάγνωση Firestore (το `clearPersistence()` δεν επιτρέπεται όσο το instance τρέχει). Στη διαγραφή διαγράφονται και τα per-uid prefs· στην αποσύνδεση διατηρούνται (1Β). Αν το auth state δεν επιβεβαιωθεί σε 2s, η εκκαθάριση αναβάλλεται.
- Δεν υπάρχει διαδρομή διαχειριστή μέσα στην εφαρμογή (όλα μέσω client SDK).

## 8. Patterns & συμβάσεις

### 8.1 Transactions & μεταφορές

| Κανόνας | Υλοποίηση |
|---|---|
| Ποσό | `amount` **με πρόσημο** (income θετικό, expense αρνητικό) |
| Τύπος | `transaction_type`: `'income'` / `'expense'` (+ `isTransfer` από `transfer_group_id`) — **πηγή αλήθειας** για κάθε άθροισμα (`MovementSumPolicy.kindOf`· §5.18)· αν το πεδίο λείπει, το είδος κρίνεται από το πρόσημο |
| Μεταφορά | **2 docs** με κοινό `transfer_group_id` (πηγή αρνητική, προορισμός θετική) — δεκάδες αναφορές |
| Peer δείκτες | `transfer_peer_uuid` + `transfer_peer_account_id` σε κάθε σκέλος (νέα ζεύγη) → 0 reads για το άλλο σκέλος |
| Ακύρωση ζεύγους | Διαγραφή λογαριασμού → marker `annulled_by_account_deleted` + αντιστροφή και των 2 υπολοίπων (ολοκληρωμένο) ή 0 deltas (εκκρεμές) — §5.13 |
| Κατηγορία μεταφοράς | Cache-only (`Source.cache`)· αν λείπει, `cat-transfer` + δημιουργία στο ίδιο batch με τα σκέλη — κανένα `await` δικτύου πριν το commit (AUD-042) |
| Tags | Array πεδίο μέσα στο transaction (`'tags': [...]`), όχι ξεχωριστή συλλογή |
| Συνάλλαγμα | `currency` + `exchange_rate` (σήμερα πάντα `1.0`)· η αλλαγή `default_currency` δεν μετατρέπει ποσά — απαιτεί διάλογο επιβεβαίωσης (`CurrencyChangePolicy`, AUD-031)· πραγματική μετατροπή νομισμάτων/ισοτιμίες → Μελλοντικά Features `F1` (`error_list.md`) |

### 8.2 Soft-delete & συγχρονισμός

- Φυσική διαγραφή **μόνο** σε 3 ροές: (α) χειροκίνητος καθαρισμός βάσης (E34), (β) αυτόματη εκκαθάριση παλιών tombstones (`deleted == true` ≥180/365 ημ.) (AUD-033), (γ) πλήρης διαγραφή λογαριασμού (SEC-005 cascade). Κατά τα λοιπά soft-delete: `deleted: boolean` (εκατοντάδες αναφορές).
- Sync πεδία: `uuid`, `updated_at`, `last_modified_device_id`, `deleted`.
- `created_at` / `updated_at` ως Firestore `Timestamp`.

### 8.3 Optimistic updates & offline-first

- `notifyListeners()` σε **δεκάδες** σημεία σε providers/UI.
- Τοπική αλλαγή state → ενημέρωση UI → Firestore write στο background.
- `FirestoreCachePolicy`: Android/Windows persistent cache με όριο **100 MB**· Web **memory-only** (AUD-014) → offline writes επιτρέπονται παντού· στο Web ισχύουν **μόνο εντός της ανοιχτής καρτέλας** (memory queue, χάνονται με reload) και προειδοποιούν ειλικρινά (AUD-047).
- `ConnectivityService` (2s debounce) → ενημέρωση ένδειξης `OFFLINE` (`OfflineAppBarChip`)· κανένα μήνυμα συγχρονισμού (E15, E61).
- **Onboarding (E5, `2.3.11+18`): εξαίρεση από το offline-first.** Το `OnboardingService` διαβάζει πρώτα το root doc με `Source.server` (timeout 8s) και γράφει **μόνο** αν ο server επιβεβαιώσει `onboarding_completed: false`. Offline: καμία εγγραφή, ορατό μήνυμα (overlay + SnackBar) και η είσοδος συνεχίζει· η επανάληψη γίνεται στην επόμενη εκκίνηση (`AppStart`). Το `login_page`/`AppStart` κάνουν και fast gate με `ConnectivityService.isConfirmedOffline` πριν περιμένουν τον server.
- **User document (E64, `2.3.12+19`):** το `AuthService.ensureUserDocument` ακολουθεί cache → server (`Source.server`, timeout 8s) → create. Offline ή timeout: **καμία εγγραφή**· η είσοδος συνεχίζει με τα διαθέσιμα δεδομένα. Καταργήθηκαν το poll 15×500ms και η διπλή δημιουργία σε `login_page`/`AppStart`.
- **Βιομετρικό gate (E65, `2.3.13+20`):** το `AppStart` παίρνει `fingerprint_enabled` / `biometric_mode` από το doc του E64 (**0 επιπλέον reads**) αντί για δεύτερο `get()`. Αν το doc δεν είναι διαθέσιμο (offline + κενό cache), η είσοδος μπλοκάρει **fail-closed** με σαφές ελληνικό μήνυμα· δεν χρησιμοποιούνται defaults, για να μην παρακαμφθεί το βιομετρικό.
- **Offline journal (E120, `2.4.11+51`):** πριν από κάθε offline-capable εγγραφή κίνησης (create/edit/scheduled create/delete) γράφεται γραμμή στο `offline_tx_journal_{uid}` με doc id και αναφορές· μόνο αν το outcome είναι `queued` μένει εκεί. Στην επιστροφή δικτύου ο reconciler περιμένει την ουρά και επιβεβαιώνει με `Source.server`· οι εγγραφές που δεν εφαρμόστηκαν λόγω χαμένης αναφοράς εμφανίζονται ως «δεν καταχωρήθηκαν» — δεν ξαναγράφονται αυτόματα.

### 8.4 Συμβάσεις ονοματοδοσίας

| Επίπεδο | Σύμβαση | Παράδειγμα |
|---|---|---|
| Firestore πεδία | `snake_case` | `initial_balance`, `is_scheduled` |
| Dart κλάσεις/μέλη | `camelCase` / `PascalCase` | `BudgetModel`, `calculateSpentAmount` |
| Document id | `uuid` (παράγεται με `package:uuid`) — **εξαίρεση E5:** σταθερά ids στα default docs του onboarding | `transactions/{uuid}`, `accounts/default-account`, `categories/cat-income-1` |
| Συσχετίσεις | uuid strings, όχι DocumentReference | `account_id`, `category_id` |

### 8.5 Logging

- `DebugConfig._debug = false` (default OFF).
- `DebugConfig.print()` — κανονικά logs, `DebugConfig.startup()` — χρόνοι εκκίνησης.
- `if (!kIsWeb) FirebaseFirestore.setLoggingEnabled(DebugConfig.isDebug)` (`main.dart:301–303`, E133: στο Web αποφεύγεται το platform singleton πριν τα `Settings`).
- **E143:** αφαιρέθηκε το debug block «ΑΦΑΙΡΕΣΕ ΜΕΤΑ» από το `_moveGroupedBudget` (`budget_page.dart`) — κανένα print UUID/ποσών.

### 8.6 Theme & τοπικοποίηση

- Material 3, light/dark/system, αποθήκευση στο SharedPreferences (`theme_mode`).
- `supportedLocales`: `el-GR` (προεπιλογή) + `en-US` (fallback).
- Font: **Roboto** (πραγματικό) · NotoSans δηλωμένο αλλά ανενεργό.
- `TextScaler` clamp 0.85–1.45.
- **Χρώματα (E144):** το `lib/presentation` παίρνει χρώματα μόνο από tokens/helpers του `core/theme/ui_tokens.dart` (`context.c*`, `ColorsUI.get*` ανά `Brightness`) — όχι hardcoded `Colors.*`/`Color(0x…)`· νέες named palettes `graf2/3/5` (`graf2ColorsLight/Dark`, `graf3ColorsLight/Dark`, `graf5ColorsLight/Dark`) για τις πίτες με ίδιες τιμές. **E147 — ενοποίηση εκτός `presentation` (χωρίς αλλαγή `ui_tokens.dart`):** `OfflineAppBarChip` με tokens (`getOnPrimary` φόντο, `getPrimary` border/κείμενο, `getWarning` εικονίδιο)· `TagSelectorWidget`: αφαίρεση `_contrastColor`, αδιαφανές `Color.alphaBlend(tagColor @ 0.85/0.12 ή preview 0.15, getSurface(brightness))` ως φόντο και `getAccessibleTextColor(blended)` για κείμενο/check (palette check: `getAccessibleTextColor(color)`, δακτύλιος επιλογής: `getAccessibleTextColor(getSurface(brightness))`, ≥3:1 έναντι surface· `Colors.transparent` και δυναμικά borders/shadows μένουν)· `MessagePolicy.foregroundFor` με `ColorsUI.contrastRatio` (σύμβαση pure black/white, tie → white)· `StartupErrorView`/`ErrorApp` με tokens/themes του §4.4.
- **Foreground (E144):** `getOnPrimary`/`getOnError`/`getOnSecondary` σε σταθερές token surfaces· `getAccessibleTextColor` μόνο για δυναμικά χρώματα με τελικό αδιαφανές background (pie slices, tag/chip colors).
- **Εξαιρέσεις E144:** branding login/splash, `tank_visual`, `PdfColors`/PDF export, grid/skeleton/disabled neutral greys, shadows `black54`/`black45`, tooltip λευκά (`graf_1/4/7`), Excel brand `#217346`, `view_option` map/fallback, selected-tag border, `Colors.transparent`.
- **AppBar foreground (E145):** στα primary AppBar ορίζονται `foregroundColor`/`iconTheme` με `ColorsUI.getOnPrimary(brightness)` (π.χ. `stats2_averages_page.dart` `_buildAppBar`) — χωρίς κληρονόμηση `textPrimary` του `appBarTheme` πάνω σε primary surface.

### 8.7 Βιομετρικά

| Στοιχείο | Τιμή |
|---|---|
| Υλοποίηση | `local_auth` + `FlutterFragmentActivity` (Android) |
| Ρυθμίσεις ανά χρήστη | `fingerprint_enabled` μόνο ενεργό/ανενεργό· το legacy `biometric_mode` δεν γράφεται πλέον (AUD-009) |
| Πού ελέγχεται | `AppStart` όταν `enabled` → πριν το κύριο UI· `isAvailable()` = hardware **και** enrolled (Windows: αρκεί Windows Hello) |
| Χωρίς βιομετρικό | fallback κωδικού **μία φορά ανά συσκευή** (`trusted_device_{uid}`, χωρίς λήξη)· χωρίς σημάδι → fail-closed· καθαρισμός σε αλλαγή κωδικού/διαγραφή (AUD-009) |
| Κλείδωμα σε resume (E109) | `SessionLockService` + `LockGate`: `enabled`, χρήστης συνδεδεμένος, **διαθέσιμο** βιομετρικό, απουσία ≥ **5″**· Web/Windows χωρίς βιομετρικό δεν κλειδώνουν |
| Ροή ξεκλειδώματος | Αυτόματο prompt μετά το πρώτο frame· ακύρωση/σφάλμα → παραμένει κλειδωμένο + «Ξεκλείδωμα»/«Αποσύνδεση»· `markAuthenticated()` μετά από επιτυχές prompt εκτός lock (Ρυθμίσεις) |
| Κάλυμμα ιδιωτικότητας (AUD-017) | Πάντα ενεργό, χωρίς ρύθμιση: Android `FLAG_SECURE` (`MainActivity.onCreate`, debug + release)· Windows `SetWindowDisplayAffinity` (`WDA_EXCLUDEFROMCAPTURE`, fallback `WDA_MONITOR`)· `PrivacyShield` + `SessionLockService.obscured` (`hidden`/`paused` → κάλυμμα, `resumed` → αφαίρεση, `inactive`/`detached` αμετάβλητο) |

### 8.8 Ειδοποιήσεις & scheduled

- Notifications: offline-first (local schedule → Firestore write)· recurring με `series_id`, `occurrence_index`, `recurring_end_at` / `max_occurrences`.
- Scheduled: `is_scheduled` + `is_executed` + `scheduled_for_date`· έλεγχος σε κάθε εκκίνηση, timer 1h, resume (throttle 30″) και επανασύνδεση (AUD-046)· διάλογοι αποτυχημένων μόνο σε ασφαλή στιγμή (`ScheduledCheckPolicy`: resumed/ξεκλείδωτο/ορατό/Home current/tab «Αρχική») και μετά από κάθε online έλεγχο.

### 8.9 Budgets

- `budget_type`: `total` / `category` / `subcategory`. **E135:** νέοι `total` δεν δημιουργούνται (`stats4` γράφει μόνο category/subcategory)· τα legacy `total` κρύβονται από λίστα/ενέργειες/αθροίσματα και εμφανίζονται μόνο σε banner με πλήθος και ρητό καθαρισμό (επιβεβαίωση → `deleteBudgetBatch`). Το `groupActionMembers` εξαιρεί legacy `total`· **follow-up E135:** το legacy `total` εξαιρείται και από `BudgetEditPolicy.buildPlan`/`carryPreservedToGroup` (δεν μπαίνει σε preserved/carried/deletes, μένει άθικτο).
- `matchesTransaction(...)` αποφασίζει αν μια συναλλαγή «πέφτει» στο budget· **E140:** τα όρια ημερομηνιών είναι ημερολογιακά (`CalendarDatePolicy.dayAfter`), χωρίς `+24h`/DST.
- Spent: **μία** διαδρομή — `BudgetsProvider.syncSpentFromCache(...)` από το cache των κινήσεων (E101, βλ. §5.6).
- **E106/E135–E136 — επεξεργασία χωρίς σιωπηλή διαγραφή.** Η φόρμα δεν αποφασίζει μόνη της: `core/utils/budget_edit_policy.dart` (καθαρό Dart) παράγει το prefill και το πλάνο αποθήκευσης.
  - `buildPrefill`: ποσό κατηγορίας διατηρείται (`manualCategories`) όταν δεν υπάρχουν ποσά υποκατηγοριών· αλλιώς η κατηγορία δείχνει το άθροισμά τους· μηδενικά/αρνητικά δεν σβήνουν θετικό αποθηκευμένο ποσό.
  - `buildPlan`: επαναχρήση uuid για ίδιο `(categoryId, subcategoryId)` — νέο id μόνο για νέες γραμμές· `created_at`/`last_modified_device_id` διατηρούνται.
  - Κενή φόρμα → `isBlocked` + `budgetNothingToSave` (καμία κλήση `saveBudgetBatch`).
  - Αφαίρεση ποσών → `AlertDialog` επιβεβαίωσης με πλήθος πριν από το batch (`deleteUuids`).
  - Εγγραφές που η φόρμα δεν αναπαριστά (ανενεργές, κατηγορίες/υποκατηγορίες εκτός λίστας — **όχι** legacy `total`, E135) **δεν** διαγράφονται· **E136:** `carryPreservedToGroup`/`BudgetModel.withGroupIdentity` τις μεταφέρει στη νέα ταυτότητα ομάδας (νέο όνομα/λογαριασμός/ημερομηνίες/`period_type`/`updated_at`, ίδιο uuid/ποσό/τύπος/κατηγορία) στο ίδιο batch.
  - **E137:** κανένας αυτόματος cleanup ορφανών budgets· `deleteBudgetBatch` μόνο από ρητές ενέργειες χρήστη.
- **E138:** `BudgetEditPolicy.totalUsedCents`/`totalUsed` — «χρησιμοποιημένο» είναι μόνο το άθροισμα των ποσών κατηγοριών (όχι και των υποκατηγοριών)· ίδια πηγή για warning ορίου και pie.
- **E139:** `saveBudgetBatch`/`deleteBudgetBatch`/`updateBudgetDates` επιστρέφουν `WriteOutcomeResult` (`confirmed`/`queued`/`denied`/`failed`, partial)· `BudgetBatchPolicy` chunks ≤499· **follow-up:** ενιαία σειρά ops (saves πρώτα, deletes μετά) σε chunks ≤499 με ένα `WriteBatch` ανά chunk — όταν το σύνολο ops ≤499 ένα atomic commit· optimistic updates με guarded rollback/denied banners· `AppMessenger.showWriteOutcome` για ειλικρινή μηνύματα (Web queued warning 8″ χωρίς persist)· κανένα νέο budget journal (L49).
- **E140 follow-up:** `_getBudgetDateRange` στο stats4 χρησιμοποιεί `CalendarDatePolicy.addDays` (6/29/364 ημέρες) και `dateOnly` για custom εύρος.
- **E141:** «Εβδομάδα» Δευτέρα–Κυριακή με τοπικά μεσάνυχτα μέσω `CalendarDatePolicy.startOfWeek`/`endOfWeek` (όχι ώρα/DST).
- **E142:** theme-aware χρώματα στις σελίδες budget (chart/legend, διάλογοι, error banner, κουμπιά, progress, borders/shadows).
- **E143:** αφαιρέθηκαν debug prints UUID/ποσών από `_moveGroupedBudget`.
- **E148:** «Στόχος Εξοικονόμησης»: εξαιρέσεις λογαριασμών/κατηγοριών/υποκατηγοριών πριν από Μ.Ο./πρόταση (`ReportSelection` + `MovementSumPolicy.optionsFor(MovementSurface.stats4, ...)`), snapshot επιλογής/σημειώσεων στο `_CalcInput`, σημείωση «Εξαιρούνται: …» σε αποτελέσματα/διάλογο/εξαγωγές, loading guard και validation, προειδοποίηση για διαγραφή παλιών budgets εξαιρούμενων κατηγοριών.
- **E149 (follow-up E148):** τα budgets του stats4 αποθηκεύουν προαιρετικό scope επιλογών (`included_account_ids` / `included_subcategory_ids`, βλ. §6.2): `Stats4Policy.budgetScope(...)` υπολογίζεται στο `_computeOutcome` από το snapshot επιλογής και τους καταλόγους (πλήρης επιλογή → `null`, μερική → ταξινομημένη λίστα, ανά κατηγορία subcategory scopes), φυλάσσεται στο `_CalcOutcome.scope`/`_lastScope` και περνά στον `_saveBudgets`· ο διάλογος εξηγεί ότι θα μετρά μόνο τις επιλεγμένες κινήσεις· το `matchesTransaction` εφαρμόζει τομή με `account_id` και, για category budgets, subcategory scope· στην επεξεργασία (`input_budget_page`, `BudgetEditPolicy.carryPreservedToGroup`) διατηρείται το scope του `existing` (account scope μόνο αν μείνει ίδιος ο λογαριασμός, αλλιώς καθαρίζεται· subcategory scope διατηρείται)· `_budgetKey` του `budget_spent_sync_policy` περιλαμβάνει το scope ώστε αλλαγή scope να επανυπολογίζει το Spent· `firestore.rules` ελέγχει προαιρετικά `optionalIdListOk` (list ≤ 100) στα budgets.
- **E150/L53:** stale ids σε `included_subcategory_ids` (διαγραμμένη/άγνωστη υποκατηγορία) δεν καθαρίζονται αυτόματα· παραμένουν στο budget και απλώς δεν ταιριάζουν σε καμία κίνηση.
- **E151:** ενιαίο κλειδί ομάδας προϋπολογισμών `BudgetEditPolicy.groupKey` = όνομα (`name ?? ''`, null/κενό ίσο — χωρίς fallback «Προϋπολογισμός») + `accountId ?? ''` (`null` = όλοι, χωριστό από ορφανό accountId) + ημερολογιακές ημερομηνίες έναρξης/λήξης (`CalendarDatePolicy.dateOnly`)· ποτέ εμφανιζόμενα ονόματα λογαριασμού ή ώρα ISO. Χρησιμοποιείται και από τη λίστα (`budget_page._groupBudgets`) και από τις ενέργειες ομάδας (`groupActionMembers`), ενώ αφαιρέθηκε ο νεκρός δεύτερος κανόνας `BudgetsProvider.groupedBudgets`.
- `BudgetsProvider` έχει `_disposed` guard σε listeners/`notifyListeners()`.

### 8.10 Accessibility

- `AccessibilityService` σε 59 αρχεία (semantics, ανακοινώσεις).
- **SPoT helpers κουμπιών (E160):** `semanticButton` / `semanticIconButton` / `semanticMaterialButton` → `Semantics(container: true, button: true, enabled: onPressed != null, label, hint, excludeSemantics: true, onTap: onPressed, child: …)`. Για `selected` καταστάσεις (chips/περίοδοι) χειροκίνητο `Semantics(container/button/selected/enabled/excludeSemantics/onTap)` χωρίς «(επιλεγμένο)» στο label· checkboxes με custom label + ανακοίνωση (`semanticButton`) αντί προεπιλεγμένου label· εξωτερικό node σε μη-clickable κάρτα χωρίς `button: true`/hint.
- `AnnouncementOverlay` τυλίγει όλο το app.
- `ColorsUI.getAccessibleTextColor` (`ui_tokens.dart:424`) εγγυάται αντίθεση **≥ 4.5:1** (WCAG AA) για δυναμικά χρώματα με τελικό αδιαφανές background — tokens του theme, με fallback black/white σε μεσαία φωτεινότητα (E67, `2.3.15+22`)· όχι για σταθερές token surfaces (εκεί `getOnPrimary`/`getOnError`/`getOnSecondary`, E144).

### 8.11 Password policy (E93)

- Ο κωδικός χρησιμοποιείται **πάντα ως έχει** (raw) σε `signIn` / `register` / `reauthenticate` / `updatePassword` — ποτέ `trim()`.
- Το `trim()` επιτρέπεται **μόνο** για τον έλεγχο «μόνο κενά»· το μήκος ≥6 μετριέται στο raw.
- Ενιαίοι κανόνες/μηνύματα: `PasswordChangePolicy` (`core/utils/password_change_policy.dart`, καθαρό Dart) για login, εγγραφή και αλλαγή κωδικού.

### 8.12 Αριθμοί & ποσά (AUD-034…037)

- **Είσοδος:** κόμμα δεκαδικών, τελεία χιλιάδων. Το `1.5` είναι **μη έγκυρο**
  (μήνυμα «Χρησιμοποιήστε κόμμα»)· το `1.500` στην είσοδο σημαίνει 1500.
- **Αποθηκευμένα:** machine-first (`1.500` → 1,5), αλλιώς ελληνική γραμματική.
  Τιμή εκτός ορίου 1 δισ. ή μη αναγνώσιμη → `null` — ποτέ σιωπηλό `0.0`.
- **Τριπλή κατάσταση:** `AmountValid` / `AmountEmpty` / `AmountInvalid` με
  `AmountError` (required/format/decimals/negative/zero/min/max) και ενιαία
  μηνύματα από `MessagePolicy`.
- **Policies:** moneyRequired (>0), budget (κενό/μηδέν = αφαίρεση), initialBalance,
  pricePerLiter/liters (έως 3 δεκαδικά), dimension (έως 2), percentage (ακέραιο
  1–50), converter (χωρίς όριο 1 δισ., έως 10 δεκαδικά).
- **Εμφάνιση:** `NumberDisplay` (`decimal`/`percent`/`quantity`/`rate`/`compact`)
  και `CurrencyFormatter.format`/`formatForInput`· απαγορεύεται τοπικό
  `toStringAsFixed` ή εκθετική μορφή σε ποσά/ποσοστά.
- **Αποθήκευση:** καμία ροή δεν γράφει πριν ελέγξει την policy· το restore/
  duplicate ματαιώνεται ολόκληρο αν έστω ένα αποθηκευμένο ποσό είναι μη
  αναγνώσιμο.

---

## 10. Tooling & repo hygiene

> **Σημείωση αρίθμησης:** η `10.2` δεν υπάρχει (καταργημένο snapshot «Κατάσταση repository»)· τα 10.3–10.5 διατηρούν τους αριθμούς τους για συμβατότητα με αναφορές παλιών κεφαλαίων.

### 10.1 Αρχεία στη ρίζα

| Αρχείο | Ρόλος |
|---|---|
| `pubspec.yaml` / `pubspec.lock` | Dependencies (constraints / resolved) |
| `analysis_options.yaml` | Lints + εξαιρέσεις native φακέλων |
| `firebase.json`, `.firebaserc` | Firebase CLI config · default project `family-economy-d1b4d` |
| `firestore.rules`, `firestore.indexes.json` | Κανόνες + 7 indexes (5 ενεργά + 2 legacy· deploy μέσω CLI) |
| `fam_eco_new.iss` | Inno Setup installer (σχετικές διαδρομές, έκδοση από `/D`) |
| `build_and_setup_final.bat` | Build + packaging script (version από pubspec, logs σε `build_logs/`) |
| `import-data.js` + `package.json` + `package-lock.json` | Node.js import script (`firebase-admin`) + `npm run test:rules` (emulator tests κανόνων) |
| `tools/rules_test/firestore.rules.test.js` | Emulator tests των κανόνων (`@firebase/rules-unit-testing`) |
| `data/*.json` (14) | Δεδομένα εισαγωγής |
| `docs/` (15) | Legacy τεκμηρίωση schema |
| `backups/` | Τοπικά αντίγραφα — **ignored** (0 tracked) |
| `Dependencies/VC_redist.x64.exe` | Εξάρτηση installer (17,7 MB) |

### 10.3 `import-data.js` (script εισαγωγής)

| Στοιχείο | Τιμή |
|---|---|
| Σκοπός | Μαζική εισαγωγή από `data/*.json` |
| Τεχνολογία | Node.js + `firebase-admin` |
| Εισαγωγή | `importCollection(file, collection)` — doc id από `uuid`, αλλιώς auto-id |
| Προορισμός | **root** collections (ίδια ονόματα με `docs/tables/`) |
| Credentials | Απαιτούνται (δεν περιλαμβάνονται στο repo) — προτεινόμενο: Application Default Credentials |
| Σχέση με app | **Καμία** — δεν εκτελείται από την εφαρμογή |

### 10.4 Σημεία προσοχής (hygiene)

1. `backups/` είναι **ignored** (0 tracked) → τοπικά αντίγραφα, ποτέ credentials (τα credentials μένουν εκτός repo).
2. `Dependencies/VC_redist.x64.exe` (17,7 MB) στο repo — απαραίτητο για τον installer.
3. Το `.iss` χρησιμοποιεί **σχετικές** διαδρομές → μεταφέρεται σε άλλο PC. Απαιτεί `/DMyAppVersion` (αλλιώς `#error`).
4. `build/` και `build_logs/` είναι ignored (δεν μπαίνουν σε commits).
5. `node_modules/` είναι **ignored**· υπάρχει τοπικά μόνο μετά από `npm install` / `npm run test:rules` (όχι σε καθαρό clone).
6. `InstallerOutput/` είναι **ignored** (38,6 MB setup exe — δεν ανεβαίνει ποτέ).
7. `symbols/` είναι **ignored** — `.symbols` + `mapping.txt` ανά έκδοση (AUD-026)· μόνο τοπικά, απαραίτητα για `flutter symbolize`/retrace obfuscated crashes. Το release `.bat` **αποτυγχάνει** (fail-fast) αν λείπει το `mapping.txt` ή αν το APK δεν έχει `TypeToken<...NotificationDetails;>` και στις δύο anonymous classes του `flutter_local_notifications` (έλεγχος με `apkanalyzer`).

### 10.5 Επαλήθευση indexes & rules (read-only)

```powershell
# 1) Repo ↔ deployed (no-op αν είναι ίδια· ΠΟΤΕ --force)
firebase deploy --only firestore:indexes --project family-economy-d1b4d --non-interactive

# 2) Deployed indexes (Admin API)
$tok = gcloud auth print-access-token
Invoke-RestMethod -Uri "https://firestore.googleapis.com/v1/projects/family-economy-d1b4d/databases/(default)/collectionGroups/-/indexes" `
  -Headers @{ Authorization = "Bearer $tok"; "x-goog-user-project" = "family-economy-d1b4d" }

# 3) Ενεργό ruleset
Invoke-RestMethod -Uri "https://firebaserules.googleapis.com/v1/projects/family-economy-d1b4d/releases" `
  -Headers @{ Authorization = "Bearer $tok"; "x-goog-user-project" = "family-economy-d1b4d" }
```

> Το `gcloud` default project μπορεί να είναι άλλο (π.χ. `nearme-eu`) → πάντα `--project` και header `x-goog-user-project`.
> Αναμενόμενο: **7 indexes `READY`** και **0 creations/deletions**.

---

## 11. Γνωστοί τεχνικοί περιορισμοί

> Εμφανίζονται **μόνο οι ενεργοί** περιορισμοί· το ιστορικό τους (προσθήκη/κλείσιμο) βρίσκεται στο `error_list.md` και στο `oldsessions/`. Οι αριθμοί `L` είναι σταθερά αναγνωριστικά και **δεν** επαναχρησιμοποιούνται.

| # | Περιορισμός | Στοιχείο |
|---|---|---|
| L1 | Το layering δεν επιβάλλεται: 40 άμεσες κλήσεις Firestore σε 29 αρχεία (15 σε UI) | §5.1 |
| L2 | Τα υπόλοιπα γράφονται από **6** διαφορετικά αρχεία | §5.4 |
| L3 | 5 συλλογές υπάρχουν στους κανόνες αλλά δεν χρησιμοποιούνται | §6.1 |
| L4 | Validation πεδίων **μερική** (Tier A/B, SEC-007) — όχι πλήρης σε όλα τα πεδία | §7.2 |
| L5 | Cascade διαγραφή **μόνο** για τα ζεύγη μεταφορών κατά τη διαγραφή λογαριασμού (E11)· καμία άλλη cascade δεδομένων χρήστη | §5.13 |
| L7 | 3 πακέτα με 0 χρήση + πακέτα με νεότερες εκδόσεις εκτός constraints (πλήθη: §1.2) | §1.2, §1.3 |
| L8 | iOS/macOS χωρίς `Podfile` → builds ανεπιβεβαίωτα | §2.3 |
| L9 | Καμία CI (analyze/test/build χειροκίνητα) | §2.6 |
| L15 | `assets/images/` άδειος — εξαρτάται από `.gitkeep` | §1.4 |
| L19 | Web: **memory-only cache** (AUD-014)· κάθε tab ανεξάρτητο· offline μόνο εντός της ανοιχτής καρτέλας — μετά από reload δεν υπάρχει cache (χωρίς service worker) | §2.4, §8.3 |
| L20 | `schema_version` χωρίς field validation στους rules (γράφεται μόνο από την εφαρμογή, στον δικό της λογαριασμό) | §7.2 |
| L21 | Φραγή διαγραφής **μόνο τοπικά**: δύο συσκευές μπορούν να διαγράψουν ταυτόχρονα τους δύο τελευταίους λογαριασμούς → 0 ενεργοί (καλύπτεται από κενή κατάσταση + CTA, χωρίς server-side guard) | §5.13 |
| L22 | Offline διαγραφή λογαριασμού με **ατελή cache** θα άφηνε ορφανές κινήσεις (και peer leg) → η διαγραφή **μπλοκάρεται** offline (E24) | §5.13 |
| L25 | Αρχειοθέτηση **offline**: ο έλεγχος εκκρεμών είναι best-effort από cache — αν εκκρεμεί κίνηση άλλης συσκευής, θα εκτελεστεί σε αρχειοθετημένο λογαριασμό (υπόλοιπο/σύνολο μένουν σωστά· καμία απώλεια) | §5.13 |
| L27 | Επανυπολογισμός υπολοίπου (E20): παράθυρο read→write — κίνηση που γράφεται **ανάμεσα** στην ανάγνωση και την εγγραφή δεν μετριέται· χειροκίνητη ενέργεια, χωρίς transaction (θα απαιτούσε εκατοντάδες reads) | §5.4 |
| L28 | Εξαιρέσεις λογαριασμών (E27): **τοπική** προτίμηση ανά συσκευή (δεν συγχρονίζεται)· αρχειοθετημένος + εξαιρεμένος λογαριασμός δεν έχει checkbox επανένταξης (μόνο «Επαναφορά») | §5.2, §5.8 |
| L29 | Επαναφορά λογαριασμού (E19): ίδιο παράθυρο read→write με L27 — μετριάζεται με **επανέλεγχο** πριν τη γραφή (ματαίωση σε drift), όχι με transaction | §5.13 |
| L30 | Επαναφορά: τα legs παίρνουν νέο `updated_at` → νέο παράθυρο 30 ημερών για τον cleanup (η αρχική `date` μένει) — βλ. E14/E34 | §5.13 |
| L31 | Καθαρισμός (E34): αν χαθεί η σύνδεση **μέσα** στην εκτέλεση, με persistence ON τα writes μπαίνουν σε **ουρά** — η αναφορά μπορεί να δείξει μερικό αποτέλεσμα ενώ οι διαγραφές εφαρμόζονται αργότερα | §5.14 |
| L32 | Καθαρισμός (E34): hard delete κατηγορίας → μόνο το `ScheduledTransactionsService.getCategoryName/getSubcategoryName` δείχνει «Άγνωστη Κατηγορία/Υποκατηγορία» (οι κινήσεις δείχνουν ήδη «Χωρίς κατηγορία») | §5.14 |
| L33 | **Windows build:** με VS 2022 17.10.1 + Windows SDK 10.0.22621.0 το link αποτυγχάνει (LNK2019/LNK1120: `__std_*`, `_Cnd_timedwait_for_unchecked`, `_Avx2WmemEnabled` από Firebase C++ SDK 13.13.1). Απαιτείται VS 2026 18.1.1 + SDK 10.0.26100 (flutterfire #17270) | §2.5 |
| L34 | **KGP:** `file_picker`, `firebase_auth`, `firebase_core`, `package_info_plus`, `shared_preferences_android` εφαρμόζουν ακόμα Kotlin Gradle Plugin· μελλοντική Flutter θα αποτύχει μέχρι να υιοθετήσουν Built-in Kotlin | §2.1 |
| L36 | `ConnectivityService`: το `dispose()` (ακύρωση debounce timer + stream subscription, `connectivity_service.dart:168-173`) **δεν καλείται** πουθενά — ο provider χρησιμοποιεί `.value` (`main.dart:364-366`) και το `MyApp` είναι πλέον `StatelessWidget` (χωρίς `dispose`). Σκόπιμο singleton που ζει όσο η διεργασία· επίπτωση μόνο σε hot-restart, καμία στη λειτουργία | §4.1, §5.9 |
| L37 | **Κάλυμμα ιδιωτικότητας (AUD-017):** Android `FLAG_SECURE` σε όλα τα builds → screenshots, screen recording και «Πρόσφατα» χωρίς περιεχόμενο· Windows `SetWindowDisplayAffinity` (`WDA_EXCLUDEFROMCAPTURE`, fallback `WDA_MONITOR`, αλλιώς μόνο debug log)· Dart `PrivacyShield` με `obscured` (`hidden`/`paused`). **Δεν** αποτρέπεται φωτογράφιση με δεύτερη συσκευή ούτε OS-level screenshot στο Web (χωρίς API)· σε Windows minimized η εγγύηση είναι το affinity, όχι το frame | §8.7 |
| L38 | **Offline + κενό cache (E109):** αν στο login το `ensureUserDocument` δεν επιστρέψει `data`, δεν γίνεται `SessionLockService.attach` → κανένα κλείδωμα σε resume μέχρι την επόμενη εκκίνηση (ίδια φιλοσοφία με E65· καταγράφεται, δεν μπλοκάρει την είσοδο) | §4.3, §8.7 |
| L39 | **Windows at-rest (AUD-014, AUD-016):** το Firestore cache είναι unencrypted at rest· προστασία μόνο με BitLocker/Device Encryption. Το cache καθαρίζεται στην επόμενη ψυχρή εκκίνηση (deferred) και το `clearPersistence()` δεν είναι secure erase | §7.3 |
| L40 | **Scheduled execution (AUD-022):** offline δεν εκτελείται ούτε ακυρώνεται καμία προγραμματισμένη κίνηση — αναβάλλεται στον επόμενο online έλεγχο (χωρίς offline ουρά)· η ημερομηνία εκτέλεσης επικυρώνεται με `request.time` στον server | §5.11 |
| L41 | **Έλεγχος υπολοίπου (AUD-023):** η απόφαση «επαρκεί;» γίνεται με φρέσκια ανάγνωση πριν το batch, αλλά το παράθυρο read→write παραμένει (κίνηση άλλης συσκευής ανάμεσα στην ανάγνωση και το commit)· offline/cache/timeout → `unavailable` → η κίνηση επιτρέπεται· Web memory-only cache· **δεν** υπάρχει server-side κανόνας `current_balance >= 0` (απόφαση 4Α) | §5.3, §5.4 |
| L42 | **Ποσά (AUD-034…037):** η γραμματική εισόδου είναι αυστηρή (`1.5` μη έγκυρο)· τα αποθηκευμένα ≥1 δισ. ή μη αναγνώσιμα γίνονται `null` και ματαιώνουν restore/duplicate· δεν υπάρχει server-side έλεγχος μορφής πέρα από τα όρια των `firestore.rules` | §5.16, §8.12 |
| L43 | **Offline journal (E120):** το journal αποθηκεύει μόνο IDs/κατάσταση (όχι ποσά), άρα για `edit` η επιβεβαίωση βασίζεται στις αναφορές του server doc· αλλαγή μόνο ποσού χωρίς αλλαγή αναφοράς δεν διακρίνεται από επιτυχημένη εγγραφή. Το `waitForPendingWrites` έχει όριο 10s και σε timeout/offline το reconciliation αναβάλλεται (το journal μένει). Δεν ακυρώνεται η εσωτερική ουρά του Firestore — ο έλεγχος γίνεται με rules + reconciliation. Καλύπτονται create/scheduledCreate/edit/delete κινήσεων με αναφορές· οι μεταφορές (create/scheduled/edit) δεν γράφουν journal· >50 pending χάνει το παλαιότερο pending· παλιό build αγνοεί το kind `delete`· το `_notifyRejected` δεν έχει unit test και το timeout 3s είναι άμυνα | §5.17, §8.3 |
| L44 | **Obfuscated release (AUD-026):** τα `.symbols`/`mapping.txt` είναι τοπικά και gitignored — χωρίς αυτά ένα obfuscated crash δεν διαβάζεται. Το `flutter symbolize` δέχεται stack trace με `virt` addresses (Dart 3.14 / native_stack_traces 0.6.1: πλήρες header `_kDartIsolateSnapshotInstructions+offset` αποτυγχάνει)· απαιτείται build-id match symbols ↔ `libapp.so` | §2.1, §10.4 |
| L45 | **R8/Gson (AUD-026):** το `-keep com.google.gson.reflect.TypeToken` είναι εμπειρικός κανόνας για τον R8 9.3.16· αν μελλοντικό plugin χρησιμοποιεί Gson `TypeToken` με άλλες κλάσεις, πιθανόν χρειαστούν πρόσθετα keep rules (το APK build 52 απέτυχε πριν το fix) | §2.1 |
| L46 | **AUD-047 UI χωρίς widget tests:** `transactions_show_page`, `home_page`, `transaction_entry_details_step` δεν έχουν widget tests· οι αλλαγές τους καλύπτονται μόνο από `analyze` + χειροκίνητο smoke (το νέο layout `Column` + `Expanded` ελέγχεται σε στενή οθόνη/desktop/μεγάλο text scale) | §5.17 |
| L47 | **AUD-047 reconcile race:** reconcile που ξεκίνησε πριν προστεθεί νέα γραμμή journal επιστρέφει το τρέχον future· η νέα γραμμή ελέγχεται στην επόμενη επαναφορά δικτύου ή εκκίνηση (όχι σιωπηλή απώλεια) | §5.17 |
| L48 | **AUD-047 «Κατάλαβα» = όλα:** καθαρίζει όλα τα rejected, όχι μόνο τα 3 που φαίνονται· η υπόδειξη το δηλώνει ρητά | §5.17 |
| L49 | **Budget offline (E139):** δεν υπάρχει persistent budget journal· στο Web (memory-only cache) queued budget writes χάνονται με reload — μόνο μη-persistent warning 8″· σε Android/Windows μένουν στην τοπική ουρά Firestore | §8.3, §8.9 |
| L50 | **Διάλογοι αποτυχημένων (AUD-046):** η ροή δεν ξεκινά όταν η εφαρμογή είναι background/locked/obscured/άλλη διαδρομή/άλλο tab — μένει εκκρεμής και ξαναδοκιμάζει σε resume/unlock/obscure-off/online/tab «Αρχική»/rebuild· το resume check έχει throttle 30″ (`shouldRunResumeCheck`)· offline το startup/resume ανοίγει τους διαλόγους (η διαγραφή και ο επαναπρογραμματισμός είναι online-only· offline εμφανίζεται μήνυμα σύνδεσης πριν το date picker)· σε mid-swipe ο timer μπορεί να δει `_selectedIndex == 0` πριν ολοκληρωθεί η αλλαγή· χωρίς widget tests HomePage (L46) | §5.11, §8.8 |
| L51 | **Advisory delete check (E150):** ο έλεγχος διαγραφής κατηγορίας/υποκατηγορίας (`Source.server` + 5″ timeout) δεν είναι atomic με το write· κίνηση/budget από άλλη συσκευή ή εκκρεμής offline εγγραφή μπορεί να περάσει μετά τον έλεγχο (offline/timeout → `unknown`, καμία διαγραφή)· ο έλεγχος επαναλαμβάνεται μέσα στη διαγραφή αλλά το read→write παράθυρο μένει | §5.20, §8.9 |
| L52 | **Name uniqueness client-side (E150/E154):** η μοναδικότητα ονόματος κατηγορίας/υποκατηγορίας ελέγχεται μόνο στον client από τον τοπικό κατάλογο (`nameKey`: trim/κενά/lowercase/τελικό σίγμα/τόνοι/διαλυτικά μέσω `GreekCollationPolicy.sortKey`)· δύο συσκευές offline μπορούν να δημιουργήσουν ίδιο όνομα — δεν υπάρχει server constraint | §5.20, §5.22 |
| L53 | **Stale `included_subcategory_ids` (E150):** ids υποκατηγοριών που διαγράφηκαν/λείπουν μένουν στα budgets χωρίς αυτόματο καθαρισμό· απλώς δεν ταιριάζουν σε καμία κίνηση | §8.9 |
| L54 | **Duplicate checks client-side (E154):** τα tags/accounts ελέγχουν μοναδικότητα ονόματος μόνο στον client (`GreekCollationPolicy.sortKey`)· ίδιο read→write παράθυρο με L52 | §5.22 |
| L55 | **Auto cleanup tombstones (AUD-033):** μόνο `transactions`/`notifications`/`budgets`/`tags` με `deleted == true` (180 ημ./365 annulled)· `accounts` χωρίς cleanup, `categories`/`subcategories` μόνο χειροκίνητα· τρέχει μετά από confirmed online + reconcile· skip αν token clock εκτός ανοχής 10′ / εκκρεμεί session cleanup ή διαγραφή λογαριασμού· throttle 7 ημ. ανά χρήστη σε SharedPreferences (νέα συσκευή → ξανά)· μερική αποτυχία γράφει throttle και ξαναδοκιμάζει σε 7 ημ. | §5.14 |
| L56 | **Μετά από auto purge (AUD-033):** μετά το restore window (365 ημ.) τα annulled legs δεν επιστρέφονται· offline transfer edit fast-path `set(merge:true)` χωρίς `deleted` σε λείπον purged doc απορρίπτεται από τα create rules (`isTombstoneCreate`/`isFullCreate`) και το batch αποτυγχάνει ολόκληρο (μαζί με τα increments υπολοίπων)· offline non-transfer edit σε purged doc (`batch.update` σε λείπον doc) απορρίπτεται από τον reconciler. | §5.8, §5.14, §5.17 |
| L57 | **Auth session watcher (AUD-013):** το post-frame retry της πλοήγησης δεν έχει όριο (ο navigator υπάρχει μετά το `runApp`· το `stop()` το ακυρώνει με generation guard)· ο watcher δεν κάνει resume `getIdToken(true)` (Φάση 3 deferred — ανάκληση/λήξη εκτός ενεργού session ανιχνεύεται όταν αλλάξει το auth state)· σε διαγραφή από άλλη συσκευή, αν το Auth προλάβει τον `DeletionGuardService`, μένουν οι per-uid προτιμήσεις και εμφανίζεται «Η συνεδρία έληξε». | §4.1, §5.7 |
| L58 | **Offline υπενθυμίσεις (E171):** το atomic spawn/`skipRecurringOccurrence` ελέγχει μόνο το τοπικό snapshot (`delivered_at == null`, `!deleted`) — δύο συσκευές ταυτόχρονα offline μπορούν να παράγουν διπλή επόμενη εμφάνιση της ίδιας σειράς· δεν υπάρχει server-side uniqueness/transaction (τα `series_id`/`occurrence_index` δεν βλέπουν διαγραμμένες εμφανίσεις) | §5.2 |

---

## 12. Χάρτης τεκμηρίωσης

### 12.1 Αρχεία και ρόλοι

| Αρχείο | Ρόλος | Επιτρεπόμενο περιεχόμενο |
|---|---|---|
| `DESIGN.md` | **Τεχνική αλήθεια** | Μόνο αρχιτεκτονική, τεχνολογίες, δομή, schema, build — **καμία** πρόοδος/tests/device tests |
| `AGENTS.md` | Κανόνες agent | Διαδικασία + παραπομπή εδώ |
| `oldsessions.md` | Ευρετήριο ιστορικού | Πίνακας κεφαλαίων + τρέχουσα κατάσταση |
| `oldsessions/` | Ιστορικό ανά φάση | 1 αρχείο ανά κεφάλαιο, ποτέ επανάχρηση νούμερου, ≤150 γραμμές· μόνο για ουσιαστική αλλαγή· device tests: **1 γραμμή μόνο για passed** |
| `error_list.md` | **Ευρήματα & εκκρεμότητες** | Προβλήματα που βρέθηκαν, κατάσταση, σειρά διόρθωσης |
| `new_material_fix.md` | **Οδηγός migration `material_ui`** | Βήματα + παγίδες + checklist για εφαρμογή σε άλλα Flutter projects (E56) |
| `README.md` | Παρουσίαση για χρήστες | Μόνο γενική περιγραφή λειτουργιών & πλατφορμών· ενημέρωση μόνο με νέα λειτουργία |
| `docs/` | Legacy λεπτομέρειες | Πίνακες schema (import script) |
| `data/*.json` | Datasets | Δεδομένα εισαγωγής |
| `backups/` | Τοπικά αντίγραφα (**ignored**, εκτός git) | Μόνο μη-ευαίσθητα αρχεία |

### 12.2 `docs/` — legacy χάρτης

| Αρχείο | Αντιστοιχεί σε |
|---|---|
| `docs/tables/users.md` | Root `users` |
| `docs/tables/accounts.md` | `users/{uid}/accounts` |
| `docs/tables/account_snapshots.md` | (ανενεργή συλλογή) |
| `docs/tables/attachments.md` | (ανενεργή) |
| `docs/tables/budgets.md` | `users/{uid}/budgets` |
| `docs/tables/categories.md` | `categories` + `subcategories` |
| `docs/tables/subcategories.md` | `subcategories` |
| `docs/tables/transactions.md` | `users/{uid}/transactions` |
| `docs/tables/transaction_splits.md` | (ανενεργή) |
| `docs/tables/transaction_tags.md` | (ανενεργή — tags ως array) |
| `docs/tables/exchange_rates.md` | (ανενεργή) |
| `docs/tables/notifications.md` | `users/{uid}/notifications` |
| `docs/tables/recurring_schedules.md` | (δεν υπάρχει ως συλλογή — recurring μέσα στο notification) |
| `docs/tables/tags.md` | `users/{uid}/tags` |
| `docs/rules/firestore.rules.md` | Περιγραφή κανόνων |

> Τα `docs/tables/*` περιγράφουν το **schema του import script** (root collections), όχι απαραίτητα τη runtime δομή (`users/{uid}/...`). Σε ασυμφωνία, **υπερισχύει το §6**.

### 12.3 Κανόνας συντήρησης

1. Αλλαγή σε stack/δομή/schema/τεχνολογία → **μόνο** `DESIGN.md` (αρχιτεκτονική αλήθεια).
2. Αλλαγή σε κανόνες λειτουργίας → `AGENTS.md`.
3. Διόρθωση σφάλματος ή νέα λειτουργία/αλλαγή με **ουσιαστική επίπτωση στην εφαρμογή** → νέο κεφάλαιο `oldsessions/NN-slug.md` + γραμμή στο ευρετήριο `oldsessions.md`· ψιλοδιορθώσεις docs → μόνο `error_list.md`.
4. Κάθε νέο εύρημα/διόρθωση → `error_list.md` (μόνο εκεί η λίστα εκκρεμοτήτων).
5. Καμία αντιγραφή τεχνικών ενοτήτων σε άλλα αρχεία.
6. Πρόοδος, tests και ημερομηνίες επαλήθευσης → **μόνο** `oldsessions/`· device tests: **1 γραμμή μόνο μετά από επιτυχή ολοκλήρωση** (`Device test: <device> ✅ (build X)`), χωρίς ανάλυση/ιστορικό.
