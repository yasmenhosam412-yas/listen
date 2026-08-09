# Prints Android signing fingerprints needed for Google Sign-In / Firebase.
# Run: powershell -ExecutionPolicy Bypass -File .\scripts\print_google_signin_sha.ps1

$ErrorActionPreference = "Stop"
$keytool = @(
  "$env:JAVA_HOME\bin\keytool.exe",
  "C:\Program Files\Java\jdk-17\bin\keytool.exe",
  "C:\Program Files\Java\jdk-21.0.10\bin\keytool.exe"
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

if (-not $keytool) { throw "keytool.exe not found. Install a JDK or set JAVA_HOME." }

$keystore = Join-Path $PSScriptRoot "..\android\app\release-key.jks" | Resolve-Path
Write-Host "Upload / local release keystore: $keystore"
Write-Host ""
& $keytool -list -v -keystore $keystore -alias mykey -storepass 123456789 |
  Select-String -Pattern "SHA1:|SHA256:|Alias name"

Write-Host ""
Write-Host "Firebase already needs this upload-key SHA-1 (colon form or hex without colons)."
Write-Host ""
Write-Host "If Google login fails ONLY for Play Store / app bundle installs:"
Write-Host "  1. Play Console → Your app → Setup → App signing"
Write-Host "  2. Copy 'App signing key certificate' SHA-1 (and SHA-256)"
Write-Host "  3. Firebase Console → Project settings → Your Android app → Add fingerprint"
Write-Host "  4. Download a fresh google-services.json into android/app/"
Write-Host "  5. Wait a few minutes, then rebuild/upload the AAB"
Write-Host ""
Write-Host "Package name must stay: com.yasmen.liste"
Write-Host "Web client ID (serverClientId) must stay type-3 / Web."
