#!/usr/bin/env bash
set -euo pipefail

if [ ! -d "flutter" ]; then
  echo "Cloning Flutter stable SDK..."
  git clone https://github.com/flutter/flutter.git -b stable --depth 1
fi

git config --global --add safe.directory "$PWD/flutter" || true
export PATH="$PWD/flutter/bin:$PATH"
flutter --suppress-analytics --version
flutter config --no-analytics --enable-web
flutter pub get

if [ -n "${API_BASE_URL:-}" ]; then
  echo "Building Flutter Web with API_BASE_URL=${API_BASE_URL}"
  flutter build web --release --dart-define="API_BASE_URL=${API_BASE_URL}"
else
  echo "Warning: API_BASE_URL is not set; using default ApiConfig.host"
  flutter build web --release
fi
