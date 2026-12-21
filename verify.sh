#!/usr/bin/env bash
# Single verification command for Flutter/Dart projects.
set -euo pipefail

bash scripts/check-suppressions.sh
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test
