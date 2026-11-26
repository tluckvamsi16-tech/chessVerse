#!/usr/bin/env bash
# One-time setup: generates the Android/iOS platform folders, fetches
# packages and creates launcher icons. Safe to re-run.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "▶ Generating platform folders (existing files are kept)…"
flutter create --platforms=android,ios --org com.chessverse --project-name chessverse .

echo "▶ Fetching packages…"
flutter pub get

echo "▶ Generating launcher icons…"
dart run flutter_launcher_icons || echo "  (icon generation skipped)"

echo "▶ Setting the display name to ChessVerse…"
if [ -f android/app/src/main/AndroidManifest.xml ]; then
  perl -pi -e 's/android:label="chessverse"/android:label="ChessVerse"/' android/app/src/main/AndroidManifest.xml
fi
if [ -f ios/Runner/Info.plist ]; then
  perl -0pi -e 's#(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)#${1}ChessVerse${2}#' ios/Runner/Info.plist
fi

echo "▶ Making sure iOS targets 13.0+ (required by the Stockfish plugin)…"
if [ -f ios/Podfile ]; then
  perl -pi -e "s/^# platform :ios, '[0-9.]+'/platform :ios, '13.0'/" ios/Podfile
fi

echo "✔ Done. Run:  flutter run"
