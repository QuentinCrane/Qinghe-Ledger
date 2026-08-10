#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project_root="$(cd -- "${script_dir}/../.." && pwd)"
cd "${project_root}"

if ! command -v flutter >/dev/null 2>&1; then
  echo "ERROR: flutter is not on PATH. Use the same Flutter installation that builds Valora." >&2
  exit 1
fi
if ! command -v java >/dev/null 2>&1; then
  echo "ERROR: Java is not on PATH. Valora's baseline uses JDK 17." >&2
  exit 1
fi

flutter --version
java -version
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --debug --no-pub

echo
printf 'APK: %s\n' "$(pwd)/build/app/outputs/flutter-apk/app-debug.apk"
