@echo off
setlocal EnableDelayedExpansion
title Family Economy - Final Build Tool

:: ==========================================================
:: Family Economy - Final Build Tool
:: ----------------------------------------------------------
:: Merges build_and_setup.bat + build_and_setup_new.bat
::   - reads version from pubspec.yaml (source of truth)
::   - names the APK with the real version
::   - names the installer with the real version (FamilyBudgetSetup_vX.Y.Z.exe)
::   - passes AppVersion + build number to Inno Setup (2.0.1+2 -> 2.0.1.2)
::   - verifies the produced setup.exe really carries that version
::   - detects build failures (no infinite spinner)
::   - writes a log per step in build_logs\
::   - cleans build\ + windows\flutter\ephemeral
::   - verifies the bundled Firebase C++ SDK version
:: Usage:
::   build_and_setup_final.bat          full (clean + apk + win + setup)
::   build_and_setup_final.bat fast     skip clean
::   set NO_PAUSE=1                     no pause at the end
:: ==========================================================

:: ---------------- Settings ----------------
set "PROJECT_DIR=%~dp0"
cd /d "%PROJECT_DIR%"

set "INNO_PATH=C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
set "ISS_PATH=%PROJECT_DIR%fam_eco_new.iss"
set "LOG_DIR=%PROJECT_DIR%build_logs"

set "APK_DIR=build\app\outputs\flutter-apk"
set "WIN_DIR=build\windows\x64\runner\Release"
set "INST_DIR=InstallerOutput"
:: INST_NAME ορίζεται μετά την ανάγνωση της έκδοσης (STEP 0) - περιέχει την έκδοση

:: AUD-025: pinned release certificate SHA-256 (public fingerprint, single source of truth)
set "RELEASE_CERT_SHA256=e29943dfd137121f20bbd286272d3dc22019df0d17b387939063f89dc700d194"

set "DO_CLEAN=1"
if /i "%~1"=="fast" set "DO_CLEAN=0"

for /f %%a in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMddHHmmss"') do set "STAMP=%%a"
if not defined STAMP set "STAMP=build"

if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
set "PUB_LOG=%LOG_DIR%\pubget_!STAMP!.log"
set "APK_LOG=%LOG_DIR%\apk_!STAMP!.log"
set "WIN_LOG=%LOG_DIR%\windows_!STAMP!.log"
set "INNO_LOG=%LOG_DIR%\inno_!STAMP!.log"

:: ---------------- STEP 0: version from pubspec ----------------
set "FULL_VER="
for /f "tokens=2 delims=: " %%v in ('findstr /b /c:"version:" "pubspec.yaml"') do if not defined FULL_VER set "FULL_VER=%%v"

if not defined FULL_VER (
    echo [ERROR] Could not read "version:" from pubspec.yaml
    goto failed
)

for /f "tokens=1,2 delims=+" %%a in ("!FULL_VER!") do (
    set "APP_VER=%%a"
    set "BUILD_NO=%%b"
)
if not defined APP_VER goto ver_fail
if not defined BUILD_NO set "BUILD_NO=0"
set "APK_NAME=FamilyBudget_v!APP_VER!.apk"

:: Installer: όνομα με έκδοση + αναμενόμενη έκδοση αρχείου (4 μέρη)
set "INST_BASE=FamilyBudgetSetup_v!APP_VER!"
set "INST_NAME=!INST_BASE!.exe"
set "SETUP_VER=!APP_VER!.!BUILD_NO!"

echo ========================================================
echo   FAMILY ECONOMY - FINAL BUILD
echo   Version : !APP_VER!+!BUILD_NO!
echo   APK     : !APK_NAME!
echo   Setup   : %INST_DIR%\!INST_NAME!
echo   Mode    : !DO_CLEAN!  ^(1 = full clean, 0 = fast^)
echo ========================================================

:: ---------------- STEP 0.5: release signing pre-flight (AUD-025) ----------------
echo.
echo --------------------------------------------------------
echo  STEP 0.5/5  Release signing pre-flight
echo --------------------------------------------------------

set "KEY_PROPS=android\key.properties"
if not exist "!KEY_PROPS!" (
    echo  [ERROR] Missing !KEY_PROPS! - a release APK would be unsigned or debug-signed
    echo  [ERROR] Create it with storeFile, storePassword, keyAlias and keyPassword
    goto failed
)

set "RELEASE_STORE_FILE="
for /f "usebackq tokens=1,* delims==" %%a in ("!KEY_PROPS!") do (
    if /i "%%a"=="storeFile" set "RELEASE_STORE_FILE=%%b"
)
if not defined RELEASE_STORE_FILE (
    echo  [ERROR] storeFile not found in !KEY_PROPS!
    goto failed
)
set "RELEASE_STORE_FILE=!RELEASE_STORE_FILE:/=\!"
if not exist "!RELEASE_STORE_FILE!" (
    echo  [ERROR] Release keystore not found: !RELEASE_STORE_FILE!
    goto failed
)
echo  [OK] Release keystore found

set "SDK_DIR="
for /f "usebackq tokens=1,* delims==" %%a in ("android\local.properties") do (
    if /i "%%a"=="sdk.dir" set "SDK_DIR=%%b"
)
if not defined SDK_DIR (
    echo  [ERROR] sdk.dir not found in android\local.properties
    goto failed
)
set "SDK_DIR=!SDK_DIR:/=\!"
set "APKSIGNER=!SDK_DIR!\build-tools\36.0.0\apksigner.bat"
if not exist "!APKSIGNER!" (
    echo  [ERROR] apksigner not found: !APKSIGNER!
    goto failed
)
echo  [OK] apksigner: !APKSIGNER!

:: AUD-026: apkanalyzer (cmdline-tools) - Gson TypeToken signature gate
set "APKANALYZER=!SDK_DIR!\cmdline-tools\latest\bin\apkanalyzer.bat"
if not exist "!APKANALYZER!" (
    echo  [ERROR] apkanalyzer not found: !APKANALYZER!
    goto failed
)
echo  [OK] apkanalyzer: !APKANALYZER!

:: ---------------- STEP 1: clean + dependencies ----------------
echo.
echo --------------------------------------------------------
echo  STEP 1/5  Clean and dependencies
echo --------------------------------------------------------

if "!DO_CLEAN!"=="1" (
    echo  [INFO] Removing build folder and windows ephemeral...
    if exist "build" rmdir /s /q "build" >nul 2>&1
    if exist "windows\flutter\ephemeral" rmdir /s /q "windows\flutter\ephemeral" >nul 2>&1

    if exist "build" (
        echo  [INFO] Build folder locked - stopping Gradle / Dart / ADB...
        call :kill_locks
        rmdir /s /q "build" >nul 2>&1
    )

    call flutter clean >nul 2>&1

    if exist "build" (
        echo  [WARN] build folder could not be fully removed
    ) else (
        echo  [OK] Clean complete
    )
) else (
    echo  [INFO] Fast mode - clean skipped
)

call flutter pub get > "!PUB_LOG!" 2>&1
if errorlevel 1 (
    echo  [ERROR] flutter pub get failed - see !PUB_LOG!
    goto failed
)
echo  [OK] Dependencies ready

:: ---------------- STEP 2: Android APK ----------------
echo.
echo --------------------------------------------------------
echo  STEP 2/5  Android APK ^(release^)
echo --------------------------------------------------------
echo  [INFO] Log: !APK_LOG!

:: AUD-026: Dart symbols ανά έκδοση (τοπικά, gitignored)
if not exist "symbols" mkdir "symbols" >nul 2>&1
if not exist "symbols\!APP_VER!+!BUILD_NO!" mkdir "symbols\!APP_VER!+!BUILD_NO!" >nul 2>&1

powershell -NoProfile -Command "flutter build apk --release --obfuscate --split-debug-info=symbols/!APP_VER!+!BUILD_NO! 2>&1 | Tee-Object -FilePath '!APK_LOG!'; exit $LASTEXITCODE"
if errorlevel 1 goto apk_failed

if not exist "%APK_DIR%\app-release.apk" (
    echo  [ERROR] app-release.apk not found after build
    goto failed
)

:: AUD-026: R8 mapping.txt is required for retrace of obfuscated crashes
set "MAPPING=build\app\outputs\mapping\release\mapping.txt"
if not exist "!MAPPING!" (
    echo  [ERROR] mapping.txt not found at !MAPPING!
    echo  [ERROR] Release without R8 mapping cannot be retraced - aborting
    goto failed
)
copy /y "!MAPPING!" "symbols\!APP_VER!+!BUILD_NO!\mapping.txt" >nul
if errorlevel 1 (
    echo  [ERROR] Failed to copy mapping.txt to symbols\!APP_VER!+!BUILD_NO!
    goto failed
)
echo  [OK] mapping.txt -^> symbols\!APP_VER!+!BUILD_NO!

:: AUD-026: fail if R8 dropped the Gson TypeToken generic signature (scheduled notifications)
echo  [INFO] Verifying Gson TypeToken signatures...
powershell -NoProfile -Command "$aa='!APKANALYZER!'; $apk='%APK_DIR%\app-release.apk'; $classes=@('com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver$1','com.dexterous.flutterlocalnotifications.FlutterLocalNotificationsPlugin$1'); $ok=$true; foreach ($c in $classes) { $o = & $aa dex code --class $c $apk 2>&1 | Out-String; $hasSig = ($o -match 'Ldalvik/annotation/Signature;') -and ($o -match 'TypeToken<') -and ($o -match 'NotificationDetails;'); if (-not $hasSig) { Write-Host ('[ERROR] Gson TypeToken signature missing/raw in ' + $c); Write-Host '[ERROR] Check -keep com.google.gson.reflect.TypeToken in proguard-rules.pro'; $ok=$false } else { Write-Host ('[OK] TypeToken signature: ' + $c) } }; if (-not $ok) { exit 1 }"
if errorlevel 1 goto gson_failed

:: AUD-025: verify the release certificate before the APK is renamed/published
echo  [INFO] Verifying APK signature...
powershell -NoProfile -Command "$apk='%APK_DIR%\app-release.apk'; $o = & '!APKSIGNER!' verify --print-certs $apk 2>&1; if ($LASTEXITCODE -ne 0) { $o | ForEach-Object { Write-Host $_ }; Write-Host '[ERROR] apksigner verify failed'; exit 1 }; $dn = ($o | Select-String 'certificate DN:' | Select-Object -First 1).Line; if (-not $dn -or $dn -match 'CN=Android Debug') { Write-Host ('[ERROR] APK is debug-signed or unsigned: ' + $dn); exit 1 }; $shaLine = ($o | Select-String 'certificate SHA-256 digest:' | Select-Object -First 1).Line; if (-not ($shaLine -match '([0-9a-fA-F]{64})')) { Write-Host '[ERROR] Could not parse certificate SHA-256'; exit 1 }; $sha = $matches[1].ToLower(); if ($sha -ne '!RELEASE_CERT_SHA256!') { Write-Host ('[ERROR] Certificate SHA-256 mismatch: ' + $sha); exit 1 }; Write-Host ('[OK] Release signature verified: ' + $sha)"
if errorlevel 1 (
    echo  [ERROR] Signature verification failed - APK was not renamed
    goto failed
)

move /y "%APK_DIR%\app-release.apk" "%APK_DIR%\!APK_NAME!" >nul
echo  [OK] APK: %APK_DIR%\!APK_NAME!

:: ---------------- STEP 3: Windows release ----------------
echo.
echo --------------------------------------------------------
echo  STEP 3/5  Windows release
echo --------------------------------------------------------
echo  [INFO] Log: !WIN_LOG!

powershell -NoProfile -Command "flutter build windows --release 2>&1 | Tee-Object -FilePath '!WIN_LOG!'; exit $LASTEXITCODE"
if errorlevel 1 goto win_failed

if not exist "%WIN_DIR%\family_economy.exe" (
    echo  [ERROR] family_economy.exe not found after build
    goto failed
)
echo  [OK] EXE: %WIN_DIR%\family_economy.exe

:: ---------------- STEP 4: bundled Firebase C++ SDK check ----------------
echo.
echo --------------------------------------------------------
echo  STEP 4/5  Verify bundled Firebase C++ SDK
echo --------------------------------------------------------
set "FB_VER=unknown"
set "FB_VH=build\windows\x64\extracted\firebase_cpp_sdk_windows\include\firebase\version.h"

if exist "!FB_VH!" (
    set "FB_M="
    set "FB_m="
    set "FB_r="
    for /f "tokens=3" %%a in ('findstr /c:"#define FIREBASE_VERSION_MAJOR" "!FB_VH!"') do set "FB_M=%%a"
    for /f "tokens=3" %%a in ('findstr /c:"#define FIREBASE_VERSION_MINOR" "!FB_VH!"') do set "FB_m=%%a"
    for /f "tokens=3" %%a in ('findstr /c:"#define FIREBASE_VERSION_REVISION" "!FB_VH!"') do set "FB_r=%%a"
    set "FB_VER=!FB_M!.!FB_m!.!FB_r!"
    echo  [OK] Firebase C++ SDK: !FB_VER!
) else (
    echo  [WARN] version.h not found - could not verify Firebase C++ SDK
)

:: ---------------- STEP 4.5: VC_redist integrity (AUD-029) ----------------
echo.
echo --------------------------------------------------------
echo  STEP 4.5/5  VC_redist integrity check
echo --------------------------------------------------------
set "VCREDIST=%PROJECT_DIR%Dependencies\VC_redist.x64.exe"
set "VCREDIST_SHA256=8995548dfffcde7c49987029c764355612ba6850ee09a7b6f0fddc85bdc5c280"
if not exist "!VCREDIST!" (
    echo  [ERROR] Missing VC_redist: !VCREDIST!
    goto failed
)
powershell -NoProfile -Command "$p='!VCREDIST!'; $h=(Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash.ToLower(); if ($h -ne '!VCREDIST_SHA256!') { Write-Host ('[ERROR] VC_redist SHA256 mismatch: ' + $h); exit 1 }"
if errorlevel 1 goto failed
echo  [OK] VC_redist SHA256 verified

:: ---------------- STEP 5: Windows installer ----------------
echo.
echo --------------------------------------------------------
echo  STEP 5/5  Windows installer ^(Inno Setup^)
echo --------------------------------------------------------

if not exist "!INNO_PATH!" (
    echo  [WARN] Inno Setup not found: !INNO_PATH!
    goto summary
)
if not exist "!ISS_PATH!" (
    echo  [ERROR] Missing installer script: !ISS_PATH!
    goto failed
)

"%INNO_PATH%" /DMyAppVersion=!APP_VER! /DMyBuildNo=!BUILD_NO! /DMyOutputBase=!INST_BASE! "!ISS_PATH!" > "!INNO_LOG!" 2>&1
if errorlevel 1 (
    echo  [ERROR] Inno Setup failed - see !INNO_LOG!
    goto failed
)
if not exist "%INST_DIR%\%INST_NAME%" (
    echo  [ERROR] %INST_DIR%\%INST_NAME% was not created
    goto failed
)
echo  [OK] Setup: %INST_DIR%\%INST_NAME%

:: Έλεγχος ότι το setup.exe φέρει την έκδοση που ζητήθηκε (αποτρέπει stale/λάθος build)
:: ΣΗΜΕΙΩΣΗ: το ProductVersion επιστρέφεται με κενά στο τέλος -> πάντα .Trim()
powershell -NoProfile -Command "$i='%INST_DIR%\%INST_NAME%'; $want='!SETUP_VER!'.Trim(); $got=((Get-Item $i).VersionInfo.ProductVersion).Trim(); if ($got -ne $want) { Write-Host ('[ERROR] Setup ProductVersion is [' + $got + '] but expected [' + $want + ']'); exit 1 }"
if errorlevel 1 (
    echo  [ERROR] Installer version mismatch - see !INNO_LOG!
    goto failed
)

:: ---------------- Summary ----------------
:summary
echo.
echo ========================================================
echo   BUILD SUMMARY
echo ========================================================
echo   App version  : !APP_VER!+!BUILD_NO!
echo   Firebase C++ : !FB_VER!
echo   APK          : %APK_DIR%\!APK_NAME!
echo   Windows EXE  : %WIN_DIR%\family_economy.exe
echo   Installer    : %INST_DIR%\%INST_NAME%
echo   Setup ver.   : !SETUP_VER!
echo   Logs         : %LOG_DIR%
echo ========================================================

powershell -NoProfile -Command "$a='%APK_DIR%\!APK_NAME!'; if (Test-Path $a) { 'APK size     : ' + [math]::Round((Get-Item $a).Length/1MB,1) + ' MB' }"
powershell -NoProfile -Command "$e='%WIN_DIR%\family_economy.exe'; if (Test-Path $e) { 'EXE version  : ' + (Get-Item $e).VersionInfo.ProductVersion }"
powershell -NoProfile -Command "$i='%INST_DIR%\%INST_NAME%'; if (Test-Path $i) { 'Setup version: ' + ((Get-Item $i).VersionInfo.ProductVersion).Trim() + '  (' + [math]::Round((Get-Item $i).Length/1MB,1) + ' MB)' }"

echo.
echo [DONE] Build finished successfully.
if not defined NO_PAUSE pause
exit /b 0

:: ---------------- Failure paths ----------------
:apk_failed
echo  [ERROR] Android build FAILED - see !APK_LOG!
goto failed

:gson_failed
echo  [ERROR] Gson TypeToken signature check FAILED - scheduled notifications would break
goto failed

:win_failed
echo  [ERROR] Windows build FAILED - see !WIN_LOG!
goto failed

:ver_fail
echo  [ERROR] Could not parse version from pubspec.yaml ^(expected: version: X.Y.Z+N^)
goto failed

:failed
echo.
echo ========================================================
echo   BUILD ABORTED - see logs in %LOG_DIR%
echo ========================================================
if not defined NO_PAUSE pause
exit /b 1

:: ---------------- Subroutines ----------------
:kill_locks
taskkill /F /IM java.exe >nul 2>&1
taskkill /F /IM dart.exe >nul 2>&1
taskkill /F /IM adb.exe >nul 2>&1
timeout /t 1 >nul
exit /b
