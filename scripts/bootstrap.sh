#!/usr/bin/env bash
# One-time setup after cloning: fetches packages, generates localizations and runs the checks.
# android/ and ios/ are committed (app id com.settledhub.app); icons and splash come from
# assets/icon via flutter_launcher_icons and flutter_native_splash (see pubspec.yaml).
set -euo pipefail
cd "$(dirname "$0")/.."

flutter pub get
flutter gen-l10n
flutter analyze
flutter test
echo "Ready. Run: flutter run --dart-define=API_BASE_URL=https://settledhub.com/api"
