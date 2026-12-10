#!/usr/bin/env bash
# One-time setup after cloning: generates the android/ and ios/ platform folders
# (kept out of the first commit so they are created by your installed Flutter
# version), fetches packages, generates localizations and runs the checks.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -d android ] || [ ! -d ios ]; then
  flutter create . \
    --org com.settledhub \
    --project-name settledhub_app \
    --platforms android,ios \
    --no-overwrite
  # flutter create adds a default counter test; ours live in test/*.
  git checkout -- test 2>/dev/null || true
fi

flutter pub get
flutter gen-l10n
flutter analyze
flutter test
echo "Ready. Run: flutter run --dart-define=API_BASE_URL=https://settledhub.com/api"
