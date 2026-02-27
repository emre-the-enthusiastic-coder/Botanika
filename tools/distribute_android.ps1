param(
  [string]$FirebaseAppId = "1:868458108400:android:87426372d3c22001e63935",
  [string]$Groups = "testers",
  [string]$ReleaseNotes = "Automated tester build"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Push-Location "$PSScriptRoot\.."
try {
  Write-Host "[1/3] Building Android release APK..."
  # Kotlin incremental cache warnings may cause exit code 1 even on success.
  # We check for the APK file instead of relying on exit code.
  $ErrorActionPreference = "Continue"
  flutter build apk --release
  $ErrorActionPreference = "Stop"

  $apkPath = "build\app\outputs\flutter-apk\app-release.apk"
  if (-not (Test-Path $apkPath)) {
    throw "APK not found at $apkPath - build likely failed. Check output above."
  }

  Write-Host "[2/3] Uploading to Firebase App Distribution..."
  firebase appdistribution:distribute $apkPath --app $FirebaseAppId --groups $Groups --release-notes $ReleaseNotes

  Write-Host "[3/3] Distribution completed successfully."
}
finally {
  Pop-Location
}
