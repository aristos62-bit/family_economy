# ============================================================
# FILE: run-aud042-transfer.ps1
# Path: tools/emulator_test/run-aud042-transfer.ps1
# Ρόλος: Τρέχει το integration test πρώτης offline μεταφοράς (AUD-042)
#        σε τοπικό Firestore emulator (demo project + test-only open rules).
# Χρήση: powershell -ExecutionPolicy Bypass -File tools/emulator_test/run-aud042-transfer.ps1
# ============================================================

$ErrorActionPreference = 'Stop'
$projectRoot = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Push-Location $projectRoot
try {
    firebase emulators:exec --only firestore --project demo-family-economy --config tools/emulator_test/firebase.json "flutter test integration_test/aud042_transfer_offline_emulator_test.dart -d windows"
}
finally {
    Pop-Location
}
exit $LASTEXITCODE
