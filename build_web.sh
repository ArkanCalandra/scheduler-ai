#!/usr/bin/env bash
# Build Flutter web di Vercel (Vercel tidak menyediakan Flutter SDK).
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.41.7}"
CACHE_DIR="/tmp/flutter-cache"
SDK_DIR="$CACHE_DIR/flutter-$FLUTTER_VERSION"

if [ ! -d "$SDK_DIR" ]; then
  mkdir -p "$CACHE_DIR"
  ARCHIVE="$CACHE_DIR/flutter.tar.xz"
  URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
  echo "Downloading Flutter $FLUTTER_VERSION ..."
  curl -fsSL "$URL" -o "$ARCHIVE"
  tar -xJf "$ARCHIVE" -C "$CACHE_DIR"
  mv "$CACHE_DIR/flutter" "$SDK_DIR"
  rm -f "$ARCHIVE"
fi

export PATH="$SDK_DIR/bin:$PATH"
git config --global --add safe.directory "$SDK_DIR" || true

flutter config --no-analytics
flutter pub get
flutter build web --release --dart-define=API_BASE_URL="${API_BASE_URL:-http://localhost:4000/api}"
