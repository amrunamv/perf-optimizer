#!/usr/bin/env bash
set -euo pipefail

ROOT="${1:-.}"

echo "=== PERF-OPTIMIZER DIAGNOSTIC SCAN: $ROOT ==="

if [ -d "$ROOT/backend/src" ]; then
  echo ""
  echo "[BACKEND] 1. Sync I/O & blocking calls on request/module paths:"
  grep -rnE "readFileSync|writeFileSync|existsSync|statSync|hashSync|pbkdf2Sync" "$ROOT/backend/src" | head -n 20 || true

  echo ""
  echo "[BACKEND] 2. Unbounded SELECT * or missing LIMIT:"
  grep -rn "SELECT \*" "$ROOT/backend/src" | grep -v "LIMIT" | head -n 20 || true

  echo ""
  echo "[BACKEND] 3. Timers & background intervals:"
  grep -rnE "setInterval|setTimeout" "$ROOT/backend/src" | head -n 20 || true

  echo ""
  echo "[BACKEND] 4. Heavy eager imports & logging:"
  grep -rnE "tesseract|puppeteer|sharp|morgan\(" "$ROOT/backend/src" | head -n 15 || true

  echo ""
  echo "[BACKEND] 5. Cache-Control & compression usage:"
  grep -rnE "Cache-Control|compression\(" "$ROOT/backend/src" | head -n 20 || true
fi

if [ -d "$ROOT/frontend/lib" ]; then
  echo ""
  echo "[FLUTTER] 1. Large assets (>50KB):"
  if [ -d "$ROOT/frontend/assets" ]; then
    find "$ROOT/frontend/assets" -type f -size +50k -exec ls -lh {} + 2>/dev/null | sort -k5 -hr | head -n 20 || true
  fi

  echo ""
  echo "[FLUTTER] 2. Image widgets without cacheWidth:"
  grep -rnE "Image\.(asset|network|memory|file)\(" "$ROOT/frontend/lib" | head -n 25 || true
  echo "Total Image.* calls: $(grep -rnE 'Image\.(asset|network|memory|file)\(' "$ROOT/frontend/lib" | wc -l)"
  echo "Total cacheWidth usages: $(grep -rn 'cacheWidth' "$ROOT/frontend/lib" | wc -l)"

  echo ""
  echo "[FLUTTER] 3. Inline base64Decode / jsonDecode / RegExp:"
  grep -rnE "base64Decode|jsonDecode|json\.decode" "$ROOT/frontend/lib" | head -n 20 || true

  echo ""
  echo "[FLUTTER] 4. Timers & periodic polling:"
  grep -rn "Timer\.periodic" "$ROOT/frontend/lib" | head -n 20 || true

  echo ""
  echo "[FLUTTER] 5. Expensive Opacity widgets & SingleChildScrollView+Column:"
  echo "Opacity widgets: $(grep -rn 'Opacity(' "$ROOT/frontend/lib" | wc -l)"
  echo "SingleChildScrollView usages: $(grep -rn 'SingleChildScrollView(' "$ROOT/frontend/lib" | wc -l)"

  echo ""
  echo "[FLUTTER] 6. Root rebuilds & Android R8 config:"
  grep -rn "ListenableBuilder" "$ROOT/frontend/lib/main.dart" || true
  grep -rnE "isMinifyEnabled|isShrinkResources" "$ROOT/frontend/android" 2>/dev/null || true
fi

if [ -d "$ROOT/web/src" ]; then
  echo ""
  echo "[WEB] 1. Large public/dist assets (>100KB):"
  find "$ROOT/web/public" -maxdepth 3 -type f -size +100k ! -name "*.apk" -exec ls -lh {} + 2>/dev/null | head -n 15 || true

  echo ""
  echo "[WEB] 2. Lazy loading & intervals:"
  echo "React.lazy usages: $(grep -rn 'React\.lazy' "$ROOT/web/src" | wc -l)"
  echo "setInterval usages: $(grep -rn 'setInterval' "$ROOT/web/src" | wc -l)"
fi

echo ""
echo "=== SCAN COMPLETE ==="
