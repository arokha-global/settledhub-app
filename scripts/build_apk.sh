#!/usr/bin/env bash
# Release build. Pass a different API with: API_BASE_URL=https://staging.example/api scripts/build_apk.sh
set -euo pipefail
cd "$(dirname "$0")/.."

API_BASE_URL="${API_BASE_URL:-https://settledhub.com/api}"
GOOGLE_WEB_CLIENT_ID="${GOOGLE_WEB_CLIENT_ID:-649985390332-3oa5bl6e8aa1agrqfs4cnpqeue2u00bf.apps.googleusercontent.com}"

DEFINES=(
  --dart-define=ENV=production
  --dart-define=API_BASE_URL="$API_BASE_URL"
  --dart-define=GOOGLE_WEB_CLIENT_ID="$GOOGLE_WEB_CLIENT_ID"
)

flutter build apk --release "${DEFINES[@]}"
flutter build appbundle --release "${DEFINES[@]}"

echo "APK: build/app/outputs/flutter-apk/app-release.apk"
echo "AAB: build/app/outputs/bundle/release/app-release.aab"
