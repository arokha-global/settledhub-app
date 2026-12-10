#!/usr/bin/env bash
# Release build. Pass a different API with: API_BASE_URL=https://staging.example/api scripts/build_apk.sh
set -euo pipefail
cd "$(dirname "$0")/.."

API_BASE_URL="${API_BASE_URL:-https://settledhub.com/api}"

flutter build apk --release \
  --dart-define=ENV=production \
  --dart-define=API_BASE_URL="$API_BASE_URL"

echo "APK: build/app/outputs/flutter-apk/app-release.apk"
