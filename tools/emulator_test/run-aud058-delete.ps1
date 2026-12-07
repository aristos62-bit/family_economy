# ============================================================
# FILE: run-aud058-delete.ps1
# Path: tools/emulator_test/run-aud058-delete.ps1
# Ρόλος: Τρέχει το regression test του AUD-058 σε τοπικούς Firestore + Auth
#        emulators με τα κανονικά firestore.rules.
# Χρήση: powershell -ExecutionPolicy Bypass -File tools/emulator_test/run-aud058-delete.ps1
# ============================================================

$ErrorActionPreference = 'Stop'
$projectRoot = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Push-Location $projectRoot
try {
    firebase emulators:exec --only firestore,auth --project demo-family-economy --config firebase.aud058.json "flutter test integration_test/aud058_delete_finalize_emulator_test.dart -d windows"
}
finally {
    Pop-Location
}
exit $LASTEXITCODE
