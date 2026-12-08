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

echo "=== PERF-OPTIMIZER DIAGNOSTIC SCAN: $ROOT ==="

if [ -d "$ROOT/backend/src" ]; then
  echo ""
  echo "[BACKEND] 1. Sync I/O & blocking calls on request/module paths:"
  SYNC_HITS=$(grep -rnE "readFileSync|writeFileSync|existsSync|statSync|hashSync|pbkdf2Sync" "$ROOT/backend/src" || true)
  echo "$SYNC_HITS" | head -n 20
  SYNC_COUNT=$(echo "$SYNC_HITS" | sed '/^$/d' | wc -l)
  if [ "$SYNC_COUNT" -gt 0 ]; then
    add_rec "HIGH" "Backend/CPU" "$SYNC_COUNT sync I/O or blocking crypto calls (readFileSync/existsSync/pbkdf2Sync)" "Ganti ke async fs.promises / crypto.pbkdf2 atau cache hasil di memori saat startup"
  fi

  echo ""
  echo "[BACKEND] 2. Unbounded SELECT * or missing LIMIT:"
  UNBOUNDED_SQL=$(grep -rn "SELECT \*" "$ROOT/backend/src" | grep -v "LIMIT" || true)
  echo "$UNBOUNDED_SQL" | head -n 20
  SQL_COUNT=$(echo "$UNBOUNDED_SQL" | sed '/^$/d' | wc -l)
  if [ "$SQL_COUNT" -gt 0 ]; then
    add_rec "HIGH" "Backend/DB" "$SQL_COUNT query SELECT * tanpa LIMIT" "Tambahkan LIMIT/paginasi dan pilih hanya kolom yang diperlukan"
  fi

  echo ""
  echo "[BACKEND] 3. Timers & background intervals:"
  grep -rnE "setInterval|setTimeout" "$ROOT/backend/src" | head -n 20 || true

  echo ""
  echo "[BACKEND] 4. Heavy eager imports & logging:"
  MORGAN_DEV=$(grep -rn "morgan('dev')" "$ROOT/backend/src" || true)
  echo "$MORGAN_DEV" | head -n 10
  if [ -n "$MORGAN_DEV" ]; then
    add_rec "MEDIUM" "Backend/IO" "morgan('dev') aktif tanpa filter environment" "Gunakan morgan('combined') di production dan skip endpoint /health*"
  fi

  echo ""
  echo "[BACKEND] 5. Cache-Control & compression usage:"
  CACHE_HITS=$(grep -rn "Cache-Control" "$ROOT/backend/src/modules" 2>/dev/null || true)
  COMP_HITS=$(grep -rn "compression(" "$ROOT/backend/src" || true)
  echo "$COMP_HITS" | head -n 10
  if [ -z "$COMP_HITS" ]; then
    add_rec "HIGH" "Backend/Network" "Middleware compression() tidak ditemukan" "Pasang app.use(compression({ threshold: 1024 })) di Express"
  fi
  if [ -z "$CACHE_HITS" ]; then
    add_rec "MEDIUM" "Backend/Cache" "Tidak ada header Cache-Control di backend/src/modules" "Tambahkan publicCache pada GET publik statis dan private, no-store pada rute auth"
  fi
fi

if [ -d "$ROOT/frontend/lib" ]; then
  echo ""
  echo "[FLUTTER] 1. Large assets (>100KB):"
  if [ -d "$ROOT/frontend/assets" ]; then
    LARGE_ASSETS=$(find "$ROOT/frontend/assets" -type f -size +100k -exec ls -lh {} + 2>/dev/null | sort -k5 -hr || true)
    echo "$LARGE_ASSETS" | head -n 20
    LARGE_ASSET_COUNT=$(echo "$LARGE_ASSETS" | sed '/^$/d' | wc -l)
    if [ "$LARGE_ASSET_COUNT" -gt 0 ]; then
      add_rec "MEDIUM" "Flutter/APK" "$LARGE_ASSET_COUNT aset >100KB di frontend/assets" "Kompres PNG atau konversi ke WebP dan hapus aset duplikat yang tidak terpakai"
    fi
  fi

  echo ""
  echo "[FLUTTER] 2. Image widgets vs cacheWidth:"
  IMG_TOTAL=$( (grep -rnE 'Image\.(asset|network|memory|file)\(' "$ROOT/frontend/lib" || true) | wc -l )
  CACHE_W_TOTAL=$( (grep -rn 'cacheWidth' "$ROOT/frontend/lib" || true) | wc -l )
  echo "Total Image.* calls: $IMG_TOTAL | With cacheWidth: $CACHE_W_TOTAL"
  if [ "$IMG_TOTAL" -gt "$CACHE_W_TOTAL" ]; then
    MISSING_CW=$((IMG_TOTAL - CACHE_W_TOTAL))
    add_rec "HIGH" "Flutter/RAM" "$MISSING_CW pemanggilan Image.* belum memakai cacheWidth" "Tambahkan cacheWidth: (width * 3).round() agar GPU tidak mendekode resolusi penuh"
  fi

  echo ""
  echo "[FLUTTER] 3. Inline base64Decode:"
  B64_HITS=$(grep -rn "base64Decode" "$ROOT/frontend/lib" || true)
  echo "$B64_HITS" | head -n 15
  B64_COUNT=$(echo "$B64_HITS" | sed '/^$/d' | wc -l)
  if [ "$B64_COUNT" -gt 0 ]; then
    add_rec "MEDIUM" "Flutter/CPU" "$B64_COUNT pemanggilan base64Decode" "Pastikan base64Decode memakai cache Map terbatas (LRU) dan tidak dipanggil ulang tiap build()"
  fi

  echo ""
  echo "[FLUTTER] 4. Timers & periodic polling:"
  grep -rn "Timer\.periodic" "$ROOT/frontend/lib" | head -n 20 || true

  echo ""
  echo "[FLUTTER] 5. Expensive Opacity widgets & SingleChildScrollView:"
  OPACITY_COUNT=$( (grep -rn 'Opacity(' "$ROOT/frontend/lib" || true) | wc -l )
  SCSV_COUNT=$( (grep -rn 'SingleChildScrollView(' "$ROOT/frontend/lib" || true) | wc -l )
  echo "Opacity widgets: $OPACITY_COUNT | SingleChildScrollView usages: $SCSV_COUNT"
  if [ "$OPACITY_COUNT" -gt 0 ]; then
    add_rec "MEDIUM" "Flutter/Render" "$OPACITY_COUNT widget Opacity() terdeteksi" "Ganti dengan FadeTransition atau alpha warna langsung untuk menghindari offscreen saveLayer"
  fi

  echo ""
  echo "[FLUTTER] 6. Root rebuilds & Android R8 config:"
  ROOT_LB=$(grep -rnE "\bListenableBuilder\b" "$ROOT/frontend/lib/main.dart" || true)
  echo "$ROOT_LB"
  if [ -n "$ROOT_LB" ]; then
    add_rec "HIGH" "Flutter/Rebuild" "ListenableBuilder ditemukan di main.dart" "Ganti dengan ValueListenableBuilder khusus flag UI root agar MaterialApp tidak rebuild penuh"
  fi
fi

if [ -d "$ROOT/web/src" ]; then
  echo ""
  echo "[WEB] 1. Large public assets (>100KB):"
  WEB_LARGE=$(find "$ROOT/web/public" -maxdepth 3 -type f -size +100k ! -name "*.apk" -exec ls -lh {} + 2>/dev/null || true)
  echo "$WEB_LARGE" | head -n 15
  WEB_LARGE_COUNT=$(echo "$WEB_LARGE" | sed '/^$/d' | wc -l)
  if [ "$WEB_LARGE_COUNT" -gt 0 ]; then
    add_rec "MEDIUM" "Web/Assets" "$WEB_LARGE_COUNT aset non-APK >100KB di web/public" "Kompres PNG/WAV ke WebP/OGG atau muat secara lazy"
  fi

  echo ""
  echo "[WEB] 2. Lazy loading & intervals:"
  LAZY_COUNT=$( (grep -rn 'React\.lazy' "$ROOT/web/src" || true) | wc -l )
  echo "React.lazy usages: $LAZY_COUNT"
  if [ "$LAZY_COUNT" -eq 0 ]; then
    add_rec "MEDIUM" "Web/Bundle" "React.lazy tidak digunakan di web/src (0 usages)" "Gunakan React.lazy + Suspense untuk dashboard admin/mitra agar initial JS bundle lebih kecil"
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
