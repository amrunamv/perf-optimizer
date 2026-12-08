---
name: perf-optimizer
description: >-
  Universal, polyglot full-stack performance, memory, payload, and bundle-size
  optimization skill for any programming language or framework (Node.js, Python,
  Go, Rust, Java/Kotlin, PHP, C#/.NET, Flutter/Dart, React/Vue/Next.js), featuring
  automated scanning, confirmation gates, Before-vs-After matrices, and benchmarks.
  Triggers on: perf-optimizer, optimasi backend, optimasi frontend, aplikasi lebih ringan,
  performance audit, optimize apk size, reduce memory, optimize performance.
---

# Perf Optimizer — Universal Polyglot Performance & Footprint Playbook

Skill ini memandu audit dan optimasi terukur pada **semua bahasa pemrograman dan stack** (Backend, Frontend Web, Mobile, CLI, maupun Database) dengan pendekatan **berbasis perbandingan (Before vs After)**.

Detail contoh pola kode lintas bahasa tersedia di [before-after-patterns.md](./references/before-after-patterns.md).

---

## Alur Eksekusi (5 Fase)

```text
1. Diagnostic & Baseline Scan     ──► Jalankan scripts/perf-scan.sh + deteksi stack & metrik awal
2. Recommendations & Confirm Gate ──► Sajikan temuan bernomor & KONFIRMASI ke user sebelum edit
3. Backend / Core Optimization    ──► DB/Query, Concurrency/Async, Caching, Memory, I/O
4. Frontend / Binary Optimization ──► Render Isolation, Code-Splitting, GPU RAM, Asset/Binary Size
5. Verification & Comparison Gate ──► Uji build/test sesuai bahasa + sajikan tabel Before vs After
```

---

## Aturan Konfirmasi Perbaikan (Wajib)

1. **Mode Default (Audit / Cek / Uji):** Jika pengguna hanya meminta audit, pengecekan, atau uji skill tanpa instruksi eksplisit untuk mengedit kode:
   - Jalankan **Fase 1** (`bash ./scripts/perf-scan.sh <TARGET_PATH>` + cek build baseline).
   - Sajikan daftar **Rekomendasi Perbaikan Bernomor** (`[HIGH]` / `[MEDIUM]` / `[LOW]`) beserta lokasi dan estimasi dampaknya.
   - **Wajib berhenti dan tanyakan konfirmasi kepada pengguna:** apakah ingin menerapkan **semua rekomendasi**, memilih **nomor tertentu** saja, atau **cukup laporan audit** (tanpa mengubah file apa pun).
2. **Mode Eksekusi Langsung:** Hanya jalankan Fase 3–4 (pengeditan kode) jika pengguna secara eksplisit menyetujui perbaikan atau sejak awal meminta optimasi/perbaikan langsung (mis. *"optimasi sekarang"*, *"fix semua temuan"*, *"terapkan nomor 1 dan 5"*).

---

## Fase 1: Diagnostic & Baseline Scan

Jalankan skrip diagnostik polyglot bawaan (mendeteksi Node.js, Python, Go, Rust, Java/Kotlin, PHP, Ruby, C#/.NET, dan Flutter/Dart secara otomatis):

```bash
bash ./scripts/perf-scan.sh <TARGET_PATH>
```

Catat baseline sesuai stack proyek:
- **Node.js / Web:** `npm run build`, ukuran `dist/` / bundle JS.
- **Flutter / Dart:** `flutter analyze --no-pub`, ukuran `assets/` dan `app-release.apk`.
- **Python:** `pytest` / `ruff check` / waktu startup & ukuran venv/dependencies.
- **Go:** `go build ./...`, `go test ./...`, ukuran binary.
- **Rust:** `cargo check` / `cargo build --release`, ukuran binary.
- **Java / Kotlin:** `./gradlew build` / `mvn test`, ukuran JAR/APK.
- **PHP / Ruby / .NET:** `php -l` / `composer`, `bundle exec rspec`, `dotnet build -c Release`.

---

## Checklist Optimasi Lintas Bahasa

### A. Prinsip Universal Backend & Systems (Semua Bahasa)
1. **Database & Query Scoping:**
   - Hindari `SELECT *` tanpa `LIMIT`/paginasi pada endpoint daftar.
   - Hindari N+1 query di dalam loop: gunakan batch query (`WHERE id = ANY($1)` / `WHERE id IN (...)` / `JOIN` / DataLoader).
   - Pastikan connection pool (`pg.Pool`, `sql.DB`, `SQLAlchemy`, `HikariCP`, `deadpool`) memiliki batas koneksi, idle timeout, dan query timeout.
2. **Async, Concurrency & Event-Loop Safety:**
   - **Node.js/JS:** Hindari `fs.*Sync` dan `crypto.pbkdf2Sync`/`bcrypt.hashSync` di request path; gunakan versi async + `setImmediate` yield pada worker besar.
   - **Python:** Hindari `time.sleep()` atau `requests` sinkron di dalam `async def` (gunakan `asyncio.sleep`, `httpx`/`aiohttp` dengan `timeout=`).
   - **Go:** Jangan gunakan `http.DefaultClient` tanpa `Timeout`; batasi goroutine worker pool pada fan-out besar dan hindari `defer` di dalam loop panjang.
   - **Rust:** Hindari `std::thread::sleep` di async runtime (`tokio::time::sleep`), kurangi `.clone()` berlebih di hot loop (pakai `&str`/`&[T]`/`Cow`).
   - **Java/Kotlin/C#:** Hindari `Thread.sleep()` di thread request; gunakan non-blocking/reactive I/O atau `CompletableFuture`/`Task`/`coroutines` dengan bounded dispatcher.
3. **HTTP Compression, Caching & Edge Safety:**
   - Aktifkan `gzip`/`brotli` compression dan `Cache-Control: public, max-age=..., stale-while-revalidate=...` hanya untuk GET publik statis.
   - Wajib pasang `Cache-Control: private, no-store` untuk endpoint terautentikasi/sensitif agar tidak bocor di CDN/proxy.
4. **Memory Leaks & Lazy Initialization:**
   - Beri batas ukuran (`LRU`/max entries) atau TTL eviction pada cache `Map`/`dict` in-memory.
   - Muat library berat (OCR, ML, PDF/Chromium headless) secara lazy saat dibutuhkan.

### B. Prinsip Universal Frontend & Mobile (Web / Flutter / Native)
1. **Render & State Isolation:**
   - **Flutter:** Isolasi state root memakai `ValueListenableBuilder`, hindari `Opacity(...)` pada subtree kompleks, dan gunakan `ListView.builder`/`SliverList` untuk daftar panjang.
   - **Web (React/Vue/Svelte):** Gunakan `React.lazy` / dynamic `import()` untuk route/dashboard berat, memoize komputasi mahal, dan bersihkan timer/listener saat unmount.
2. **Parallel Network & Caching:**
   - Gabungkan request independen saat startup dengan `Future.wait` (Dart) / `Promise.all` (JS) / `async.gather` (Python).
   - Cegah request ganda bersamaan dengan *in-flight deduplication*.
3. **Gambar, Tekstur GPU & Ukuran Rilis:**
   - Resize aset ikon/thumbnail ke dimensi 2x–3x ukuran tampil (hindari menaruh ikon 512px–1024px untuk slot 48px) dan konversi ke WebP/AVIF.
   - Di Flutter, tambahkan `cacheWidth` / `cacheHeight` pada `Image.*` dan cache hasil `base64Decode` di LRU terbatas.
   - Aktifkan minifier/tree-shaking (`R8`/`ProGuard` di Android, `vite`/`esbuild` di Web, `strip` / LTO di Rust/Go).

---

## Fase 2: Matriks Perbandingan Teknik (Impact vs Trade-off)

| Kategori | Pola Lambat (Before) | Pola Optimal (After) | Dampak | Trade-off |
|---|---|---|---|---|
| **DB / SQL** | `SELECT *` + query di dalam loop (N+1) | Kolom spesifik + `LIMIT` + batch `IN`/`ANY($1)` | Latency & RAM turun drastis | Perlu indeks pada kolom filter/FK |
| **Network** | Request serial (`await` satu per satu) | Paralel (`Promise.all` / `Future.wait` / `goroutine`) | Startup/load time turun 3–8x | Perlu batasi concurrency max |
| **HTTP Cache** | Tanpa `Cache-Control` | `public, max-age` (publik) + `private, no-store` (auth) | Beban origin & TTFB turun | Hati-hati cache data user |
| **Runtime CPU** | Sync I/O / crypto blocking di main thread | Async I/O + threadpool / worker pool | Event-loop / thread bebas macet | Kode async perlu error handling rapi |
| **UI / GPU** | Rebuild root + dekode gambar resolusi penuh | State terisolasi + `cacheWidth` + LRU cache | FPS stabil & RAM GPU turun | Sedikit memori untuk cache LRU |
| **Bundle/APK** | Aset uncompressed + tanpa code-splitting | WebP/resize + lazy chunk + R8/strip/LTO | Ukuran unduhan lebih kecil | Waktu build release sedikit bertambah |

---

## Fase 5: Verification, Rekomendasi Perbaikan & Comparison Gate

1. Jalankan build/test sesuai bahasa proyek.
2. Sajikan **Daftar Rekomendasi Perbaikan Bernomor** (`[HIGH]`/`[MEDIUM]`/`[LOW]`).
3. Jika perbaikan diterapkan, sajikan tabel **Perbandingan Before vs After**:

```markdown
### Perbandingan Before vs After
| Metrik / Area | Before | After | Peningkatan / Dampak |
|---|---|---|---|
| Query / Network | ... | ... | ... |
| CPU / Event-Loop / Concurrency | ... | ... | ... |
| Memori / GPU / Bundle Size | ... | ... | ... |
| Build & Test Verification | ... | ... | ... |
```
