#!/usr/bin/env bash
set -e

# Clone Flutter stable if not already cached
if [ ! -d "$HOME/flutter" ]; then
  git clone https://github.com --depth 1 -b stable "$HOME/flutter"
fi

export PATH="$PATH:$HOME/flutter/bin"

flutter --version
flutter pub get
flutter build web --release \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_PUBLISHABLE_KEY="$SUPABASE_PUBLISHABLE_KEY"
