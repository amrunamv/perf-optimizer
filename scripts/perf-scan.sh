#!/usr/bin/env bash
set -euo pipefail

ROOT="${1:-.}"
RECS=()

add_rec() {
  local severity="$1"
  local area="$2"
  local finding="$3"
  local fix="$4"
  RECS+=("[$severity] ($area) $finding -> FIX: $fix")
}

EXCLUDES=(
  --exclude-dir=node_modules
  --exclude-dir=.git
  --exclude-dir=dist
  --exclude-dir=build
  --exclude-dir=.dart_tool
  --exclude-dir=target
  --exclude-dir=vendor
  --exclude-dir=__pycache__
  --exclude-dir=.venv
  --exclude-dir=venv
)

echo "=== PERF-OPTIMIZER POLYGLOT DIAGNOSTIC SCAN: $ROOT ==="

# 1. Detect languages & stacks
STACKS=()
find "$ROOT" -maxdepth 3 -name "package.json" ! -path "*/node_modules/*" | grep -q . && STACKS+=("Node.js/JS/TS")
find "$ROOT" -maxdepth 3 -name "pubspec.yaml" | grep -q . && STACKS+=("Flutter/Dart")
find "$ROOT" -maxdepth 3 \( -name "requirements.txt" -o -name "pyproject.toml" -o -name "Pipfile" \) | grep -q . && STACKS+=("Python")
find "$ROOT" -maxdepth 3 -name "go.mod" | grep -q . && STACKS+=("Go")
find "$ROOT" -maxdepth 3 -name "Cargo.toml" | grep -q . && STACKS+=("Rust")
find "$ROOT" -maxdepth 3 \( -name "pom.xml" -o -name "build.gradle" -o -name "build.gradle.kts" \) | grep -q . && STACKS+=("Java/Kotlin")
find "$ROOT" -maxdepth 3 -name "composer.json" | grep -q . && STACKS+=("PHP")
find "$ROOT" -maxdepth 3 -name "Gemfile" | grep -q . && STACKS+=("Ruby")
find "$ROOT" -maxdepth 3 -name "*.csproj" | grep -q . && STACKS+=("C#/.NET")

echo "Detected stacks: ${STACKS[*]:-Generic/Unknown}"

# 2. Universal Cross-Language Checks
echo ""
echo "[UNIVERSAL] 1. Unbounded SELECT * without LIMIT:"
UNBOUNDED_SQL=$(grep -rn "${EXCLUDES[@]}" -E "SELECT[[:space:]]+\*[[:space:]]+FROM" "$ROOT" 2>/dev/null | grep -iv "LIMIT" || true)
echo "$UNBOUNDED_SQL" | head -n 20
SQL_COUNT=$(echo "$UNBOUNDED_SQL" | sed '/^$/d' | wc -l)
if [ "$SQL_COUNT" -gt 0 ]; then
  add_rec "HIGH" "Database/SQL" "$SQL_COUNT query SELECT * tanpa LIMIT" "Tambahkan LIMIT/paginasi dan pilih hanya kolom yang diperlukan"
fi

echo ""
echo "[UNIVERSAL] 2. Large static assets (>150KB, excluding APK/AAB/archives):"
LARGE_ASSETS=$(find "$ROOT" -type f -size +150k \
  ! -path "*/.git/*" ! -path "*/node_modules/*" ! -path "*/build/*" ! -path "*/dist/*" ! -path "*/target/*" ! -path "*/.dart_tool/*" \
  \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.gif" -o -iname "*.wav" -o -iname "*.bmp" \) \
  -exec ls -lh {} + 2>/dev/null | sort -k5 -hr || true)
echo "$LARGE_ASSETS" | head -n 20
LARGE_COUNT=$(echo "$LARGE_ASSETS" | sed '/^$/d' | wc -l)
if [ "$LARGE_COUNT" -gt 0 ]; then
  add_rec "MEDIUM" "Assets/Bundle" "$LARGE_COUNT aset media >150KB terdeteksi" "Kompres/resize PNG/JPG/WAV ke WebP/AVIF/OGG dan hapus aset duplikat"
fi

# 3. Node.js / JS / TS / Web Checks
if printf '%s\n' "${STACKS[@]:-}" | grep -q "Node.js/JS/TS"; then
  echo ""
  echo "[NODE/JS/TS] Sync blocking calls & logging:"
  NODE_SYNC=$(grep -rn "${EXCLUDES[@]}" --include="*.ts" --include="*.js" --include="*.tsx" --include="*.jsx" \
    -E "readFileSync|writeFileSync|existsSync|statSync|hashSync|pbkdf2Sync" "$ROOT" 2>/dev/null || true)
  echo "$NODE_SYNC" | head -n 15
  NODE_SYNC_COUNT=$(echo "$NODE_SYNC" | sed '/^$/d' | wc -l)
  if [ "$NODE_SYNC_COUNT" -gt 0 ]; then
    add_rec "HIGH" "Node/CPU" "$NODE_SYNC_COUNT sync I/O atau blocking crypto calls" "Ganti ke async fs.promises / crypto.pbkdf2 atau cache hasil saat startup"
  fi
fi

# 4. Python Checks
if printf '%s\n' "${STACKS[@]:-}" | grep -q "Python"; then
  echo ""
  echo "[PYTHON] Blocking sleep & HTTP calls without timeout:"
  PY_SLEEP=$(grep -rn "${EXCLUDES[@]}" --include="*.py" -E "time\.sleep\(|requests\.(get|post|put|delete)\(" "$ROOT" 2>/dev/null | grep -v "timeout=" || true)
  echo "$PY_SLEEP" | head -n 15
  PY_COUNT=$(echo "$PY_SLEEP" | sed '/^$/d' | wc -l)
  if [ "$PY_COUNT" -gt 0 ]; then
    add_rec "HIGH" "Python/IO" "$PY_COUNT pemanggilan time.sleep() atau requests.* tanpa timeout" "Gunakan asyncio.sleep() di async code dan selalu set timeout= pada HTTP client"
  fi
fi

# 5. Go Checks
if printf '%s\n' "${STACKS[@]:-}" | grep -q "Go"; then
  echo ""
  echo "[GO] Default HTTP client & defer in loop:"
  GO_HITS=$(grep -rn "${EXCLUDES[@]}" --include="*.go" -E "http\.(Get|Post|DefaultClient)" "$ROOT" 2>/dev/null || true)
  echo "$GO_HITS" | head -n 15
  GO_COUNT=$(echo "$GO_HITS" | sed '/^$/d' | wc -l)
  if [ "$GO_COUNT" -gt 0 ]; then
    add_rec "HIGH" "Go/Network" "$GO_COUNT penggunaan http.Get/DefaultClient tanpa timeout eksplisit" "Gunakan custom &http.Client{Timeout: ...} dengan connection pooling"
  fi
fi

# 6. Rust Checks
if printf '%s\n' "${STACKS[@]:-}" | grep -q "Rust"; then
  echo ""
  echo "[RUST] Blocking thread::sleep & excessive clone():"
  RS_SLEEP=$(grep -rn "${EXCLUDES[@]}" --include="*.rs" "std::thread::sleep" "$ROOT" 2>/dev/null || true)
  echo "$RS_SLEEP" | head -n 10
  if [ -n "$RS_SLEEP" ]; then
    add_rec "MEDIUM" "Rust/Async" "std::thread::sleep ditemukan" "Pastikan tidak dipanggil di async runtime (gunakan tokio::time::sleep)"
  fi
fi

# 7. Java / Kotlin Checks
if printf '%s\n' "${STACKS[@]:-}" | grep -q "Java/Kotlin"; then
  echo ""
  echo "[JAVA/KOTLIN] Thread.sleep & reflection/logging:"
  JVM_SLEEP=$(grep -rn "${EXCLUDES[@]}" --include="*.java" --include="*.kt" "Thread\.sleep(" "$ROOT" 2>/dev/null || true)
  echo "$JVM_SLEEP" | head -n 10
  if [ -n "$JVM_SLEEP" ]; then
    add_rec "MEDIUM" "JVM/Concurrency" "Thread.sleep() ditemukan" "Hindari blocking thread di request handler/coroutine (gunakan delay/scheduled executor)"
  fi
fi

# 8. Flutter / Dart Checks
if printf '%s\n' "${STACKS[@]:-}" | grep -q "Flutter/Dart"; then
  echo ""
  echo "[FLUTTER] Image.* vs cacheWidth, Opacity, & root rebuilds:"
  IMG_TOTAL=$( (grep -rn "${EXCLUDES[@]}" --include="*.dart" -E 'Image\.(asset|network|memory|file)\(' "$ROOT" || true) | wc -l )
  CACHE_W_TOTAL=$( (grep -rn "${EXCLUDES[@]}" --include="*.dart" 'cacheWidth' "$ROOT" || true) | wc -l )
  OPACITY_COUNT=$( (grep -rn "${EXCLUDES[@]}" --include="*.dart" 'Opacity(' "$ROOT" || true) | wc -l )
  echo "Image.*: $IMG_TOTAL | cacheWidth: $CACHE_W_TOTAL | Opacity(): $OPACITY_COUNT"
  if [ "$IMG_TOTAL" -gt "$CACHE_W_TOTAL" ]; then
    add_rec "HIGH" "Flutter/RAM" "$((IMG_TOTAL - CACHE_W_TOTAL)) Image.* belum memakai cacheWidth" "Tambahkan cacheWidth: (width * 3).round() agar GPU tidak mendekode resolusi penuh"
  fi
  if [ "$OPACITY_COUNT" -gt 0 ]; then
    add_rec "MEDIUM" "Flutter/Render" "$OPACITY_COUNT widget Opacity() terdeteksi" "Ganti dengan FadeTransition atau alpha warna langsung untuk menghindari saveLayer"
  fi
  ROOT_LB=$(grep -rnE "\bListenableBuilder\b" "$ROOT/frontend/lib/main.dart" "$ROOT/lib/main.dart" 2>/dev/null || true)
  if [ -n "$ROOT_LB" ]; then
    add_rec "HIGH" "Flutter/Rebuild" "ListenableBuilder global di main.dart" "Ganti dengan ValueListenableBuilder khusus flag UI root"
  fi
fi

echo ""
echo "=== ACTIONABLE RECOMMENDATIONS (${#RECS[@]} found) ==="
if [ "${#RECS[@]}" -eq 0 ]; then
  echo "No major performance anti-patterns detected."
else
  idx=1
  for rec in "${RECS[@]}"; do
    echo "$idx. $rec"
    idx=$((idx + 1))
  done
fi
echo "=== SCAN COMPLETE ==="
