
#!/usr/bin/env bash
set -euo pipefail

FLUTTER_VERSION="3.47.2"
FLUTTER_HOME="$HOME/flutter"

echo "Installing Flutter $FLUTTER_VERSION..."

if [ ! -x "$FLUTTER_HOME/bin/flutter" ]; then
  curl -fL --retry 3 \
    "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
    -o /tmp/flutter.tar.xz

  tar -xf /tmp/flutter.tar.xz -C "$HOME"
  rm -f /tmp/flutter.tar.xz
fi

export PATH="$FLUTTER_HOME/bin:$PATH"

echo "Fixing Git safe directories..."
git config --global --add safe.directory "$FLUTTER_HOME" || true

echo "Checking Flutter version..."
flutter --version

echo "Getting dependencies..."
flutter pub get

echo "Building Richtrieve for web..."
flutter build web --release --no-wasm-dry-run

echo "Flutter web build completed!"
