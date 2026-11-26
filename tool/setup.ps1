# Windows (PowerShell) version of tool/setup.sh — Android only.
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
flutter create --platforms=android,ios --org com.chessverse --project-name chessverse .
flutter pub get
dart run flutter_launcher_icons
$manifest = "android/app/src/main/AndroidManifest.xml"
if (Test-Path $manifest) {
  (Get-Content $manifest) -replace 'android:label="chessverse"', 'android:label="ChessVerse"' | Set-Content $manifest
}
Write-Host "Done. Run: flutter run"
