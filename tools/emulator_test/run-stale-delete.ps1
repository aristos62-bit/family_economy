# ============================================================
# FILE: run-stale-delete.ps1
# Path: tools/emulator_test/run-stale-delete.ps1
# Ρόλος: Τρέχει το integration test stale-delete (AUD-039) σε τοπικό
#        Firestore emulator (demo project + test-only open rules).
# Χρήση: powershell -ExecutionPolicy Bypass -File tools/emulator_test/run-stale-delete.ps1
# ============================================================

$ErrorActionPreference = 'Stop'
$projectRoot = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Push-Location $projectRoot
try {
    firebase emulators:exec --only firestore --project demo-family-economy --config tools/emulator_test/firebase.json "flutter test integration_test/stale_delete_emulator_test.dart -d windows"
}
finally {
    Pop-Location
}
exit $LASTEXITCODE
