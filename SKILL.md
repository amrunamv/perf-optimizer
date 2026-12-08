---
name: perf-optimizer
description: >-
  Comprehensive full-stack performance, memory, payload, and bundle-size optimization
  skill for Node.js/Express/PostgreSQL backends and Flutter/Web frontends, featuring
  Before-vs-After comparison matrices, trade-off analysis, and benchmark reporting.
  Triggers on: perf-optimizer, optimasi backend, optimasi frontend, aplikasi lebih ringan,
  performance audit, optimize apk size, reduce memory.
---

# Perf Optimizer — Full-Stack Performance, Footprint & Comparison Playbook

Skill ini memandu audit dan optimasi mendalam pada **Backend (Node.js/Express/PostgreSQL/Redis)** dan **Frontend (Flutter/Dart & Web/Vite)** dengan pendekatan **terukur berbasis perbandingan (Before vs After)**.

Detail contoh kode *Before vs After* tersedia di [before-after-patterns.md](./references/before-after-patterns.md).

---

## Alur Eksekusi (5 Fase)

```text
1. Diagnostic & Baseline Scan     ──► Jalankan scripts/perf-scan.sh + catat metrik awal
2. Recommendations & Confirm Gate ──► Sajikan temuan bernomor & KONFIRMASI ke user sebelum edit
3. Backend Optimization           ──► Network/Cache, PostgreSQL, Sync I/O, Event-Loop, Memory
4. Frontend Optimization          ──► Render Isolation, Parallel Sync, GPU RAM, APK/Web Bundle
5. Verification & Comparison Gate ──► Uji build/test + sajikan tabel perbandingan Before vs After
```

---

## Aturan Konfirmasi Perbaikan (Wajib)

1. **Mode Default (Audit / Cek / Uji):** Jika pengguna hanya meminta audit, pengecekan, atau uji skill tanpa instruksi eksplisit untuk mengedit kode:
   - Jalankan **Fase 1** (`scripts/perf-scan.sh` + cek build baseline).
   - Sajikan daftar **Rekomendasi Perbaikan Bernomor** (`[HIGH]` / `[MEDIUM]` / `[LOW]`) beserta lokasi dan estimasi dampaknya.
   - **Wajib berhenti dan tanyakan konfirmasi kepada pengguna:** apakah ingin menerapkan **semua rekomendasi**, memilih **nomor tertentu** saja, atau **cukup laporan audit** (tanpa mengubah file apa pun).
2. **Mode Eksekusi Langsung:** Hanya jalankan Fase 3–4 (pengeditan kode) jika pengguna secara eksplisit menyetujui perbaikan atau sejak awal meminta optimasi/perbaikan langsung (mis. *"optimasi sekarang"*, *"fix semua temuan"*, *"terapkan nomor 1 dan 5"*).

---

## Fase 1: Diagnostic & Baseline Scan

Jalankan skrip diagnostik bawaan terlebih dahulu (gunakan path relatif `./scripts/perf-scan.sh` dari folder skill ini, atau path instalasi aktif seperti `~/.agents/skills/perf-optimizer/scripts/perf-scan.sh` / `~/.gemini/config/skills/perf-optimizer/scripts/perf-scan.sh`) untuk mendapatkan peta bottleneck secara deterministik:

```bash
bash ./scripts/perf-scan.sh <TARGET_PATH>
```

Selain skrip di atas, periksa juga metrik baseline:
- **Backend:** `cd backend && npm run build` + ukuran `backend/src/` & `pg.Pool` config (`max`, `idleTimeoutMillis`, `statement_timeout`).
- **Frontend Flutter:** `cd frontend && flutter analyze --no-pub`, ukuran `frontend/assets/`, dan ukuran `app-release.apk` (jika ada).
- **Frontend Web:** `cd web && npm run build` (perhatikan chunk > 500KB dari output Vite).

---

## Checklist Pengecekan Lengkap

### A. Backend Checks (Node.js / Express / PostgreSQL / WebSocket)
1. **Sync I/O & Blocking Calls:** Cek `fs.readFileSync`, `fs.existsSync`, `fs.statSync`, `bcrypt.hashSync`, `pbkdf2Sync` di dalam handler HTTP atau hot path.
2. **Query & Payload PostgreSQL:**
   - Cek `SELECT *` tanpa `LIMIT` pada endpoint daftar (feed, orders, transactions, users).
   - Cek N+1 query atau load seluruh tabel anak (`getAllComments`, `getAllFollowers`) di memori padahal output sudah dipaginasi; ganti dengan `WHERE id = ANY($1)`.
   - Cek ukuran payload JSON: hindari mengembalikan kolom base64 besar pada endpoint list jika tidak diperlukan.
3. **Database Pool & Redis:** Pastikan `pg.Pool` memiliki `max`, `idleTimeoutMillis`, `connectionTimeoutMillis`, dan `statement_timeout`.
4. **HTTP Compression & Cache Safety:**
   - Pastikan `compression({ threshold: 1024 })` aktif.
   - Pastikan endpoint GET publik memakai `Cache-Control: public, max-age=..., stale-while-revalidate=...`, dan endpoint terautentikasi (`/admin`, `/wallet`, `/auth/profile`, header `Authorization`) wajib memakai `Cache-Control: private, no-store`.
5. **Production Logging & Event-Loop:**
   - Gunakan `morgan('combined')` di production dan skip `/health`, `/healthz`, `/v1/health`.
   - Cek `setInterval` yang memanggil `JSON.stringify` atau memindai array besar; tambahkan `setImmediate` yield tiap ~100 item atau dirty-set tracking, serta `.unref()` untuk timer background.
6. **Memory Leaks & Lazy Init:**
   - Cek `Map`/`Set`/array in-memory global tanpa batas ukuran maksimal atau pembersihan TTL.
   - Pastikan library berat (`tesseract.js`, `sharp`, `puppeteer`) di-import secara lazy (`await import(...)`), bukan eager saat server boot.
7. **WebSocket (`ws`):** Cek `maxPayload`, interval heartbeat ping/pong, dan cleanup client mati agar koneksi zombie tidak menumpuk.

### B. Frontend Flutter Checks (Dart / Rendering / Network / APK)
1. **Root & Tree Rebuilds:** Cek `main.dart` dan layar utama (`Home`) apakah `MaterialApp` atau `Scaffold` dibungkus `ListenableBuilder(AppState)` yang terlalu luas; pecah ke `ValueListenableBuilder` atau listener terarah.
2. **Startup & Sync Waterfalls:** Cek `syncWithBackend()` atau `initState()` yang menjalankan banyak `await ApiClient.get(...)` berurutan; ubah ke `Future.wait([...])` paralel dengan deduplikasi `_syncInFlight`.
3. **GPU Texture RAM (`cacheWidth` / `cacheHeight`):**
   - Cek seluruh `Image.asset`, `Image.network`, `Image.memory`, dan `Image.file`.
   - Pastikan ikon/thumbnail/banner memiliki `cacheWidth` (rumus: `(logicalWidth * 3).round().clamp(48, 1200)`).
4. **Dekode Berat di `build()`:** Cek `base64Decode(...)`, `jsonDecode(...)`, atau `RegExp(...)` di dalam `build()`; pindahkan ke cache LRU terbatas (`Map` maks 24–40 entri) atau `initState`.
5. **List & Render Pass Cost:**
   - Cek daftar panjang yang memakai `SingleChildScrollView` + `Column` + `.map()` dan rekomendasikan `ListView.builder` / `SliverList` agar item off-screen tidak dibangun sekaligus.
   - Cek widget `Opacity(...)` yang membungkus subtree kompleks/animasi (memicu offscreen `saveLayer`); gunakan `FadeTransition` atau alpha warna langsung.
6. **Resource Leaks & Battery:**
   - Cek `Timer.periodic`, `StreamSubscription`, `AnimationController`, dan `TextEditingController` tanpa `.cancel()` / `.dispose()` di `dispose()`.
   - Cek polling agresif (interval < 15 detik, mis. cek DNS `8.8.8.8` tiap 8 detik); naikkan ke 25–30 detik atau event-driven.
7. **APK Size & Packaging:**
   - Cek aset > 50KB, format duplikat (`.gif` + `.webp`), dan dependensi `pubspec.yaml` yang tidak terpakai.
   - Verifikasi `android/app/build.gradle.kts` mengaktifkan `isMinifyEnabled = true`, `isShrinkResources = true`, dan `excludes` ABI `x86`/`x86_64` jika tidak diperlukan.

### C. Frontend Web Checks (React / Vite / TypeScript)
1. **Bundle Splitting:** Cek `React.lazy` / dynamic `import()` pada modul admin/dashboard besar agar chunk awal tidak > 500KB.
2. **Lifecycle & Assets:** Cek `setInterval` / event listener tanpa cleanup di `useEffect`, serta gambar besar di `web/public` tanpa `loading="lazy"` atau kompresi WebP.

---

## Fase 2: Matriks Perbandingan Teknik Optimasi (Impact vs Trade-off)

| Layer | Masalah (Before) | Solusi (After) | Dampak Utama | Trade-off / Risiko |
|---|---|---|---|---|
| **Backend HTTP** | Tanpa `Cache-Control` pada endpoint referensi publik | `public, max-age=..., stale-while-revalidate=...` + `private, no-store` pada rute auth | Turunkan beban origin & latency ~60–90% | Risiko **Web Cache Deception** jika rute privat ikut ter-cache publik |
| **Backend Logging** | `morgan('dev')` di production untuk semua route | `morgan('combined')` + `skip` pada `/health*` | Kurangi I/O & CPU string formatting di event loop | Log healthcheck tidak muncul di stdout |
| **Backend DB** | Load semua row anak (`getAllComments`, `getAllFollowers`) lalu slice di JS | Query ter-filter `WHERE post_id = ANY($1)` setelah paginasi | RAM & waktu query turun dari O(N) ke O(page_size) | Perlu indeks PostgreSQL pada foreign key (`post_id`, `user_id`) |
| **Backend Worker** | `setInterval` 5s melakukan `JSON.stringify` seluruh array user sinkron | Interval 15s + `setImmediate` yield tiap 100 item / dirty-set | Mencegah event-loop blocking saat user >1.000 | Jeda sinkronisasi background bertambah hingga 15s |
| **Flutter Rebuild** | `ListenableBuilder(AppState)` membungkus `MaterialApp` | `ValueListenableBuilder<bool>` khusus properti root (`highReadabilityNotifier`) | Menghilangkan rebuild seluruh widget tree saat state berubah | Perlu menjaga sinkronisasi `ValueNotifier` saat setter dipanggil |
| **Flutter Network** | 15–20+ `await ApiClient.get()` berurutan di `syncWithBackend()` | `Future.wait([...])` paralel + `_syncInFlight` deduplication | Waktu startup sync turun ~4–6x lipat | Lonjakan koneksi simultan (dikontrol oleh `maxConnectionsPerHost = 6`) |
| **Flutter GPU RAM** | `Image.*` tanpa `cacheWidth` + `base64Decode` di `build()` | `cacheWidth: size * 3` + bounded LRU `Map` (maks 24–40 entri) + `gaplessPlayback` | RAM tekstur GPU turun hingga ~10–20x per gambar | Jika `cacheWidth` terlalu kecil, gambar tampak lunak pada zoom ekstrem |
| **Flutter Battery** | `Timer.periodic(8s)` untuk DNS lookup `8.8.8.8` | Interval 30s (atau event-driven saat resume / error) | Hemat baterai & radio wakeup di jaringan seluler | Deteksi status offline pasif sedikit lebih lambat (maks 30s) |
| **APK / Bundle** | Aset PNG besar + file duplikat (`.gif` & `.webp`) + tanpa R8/shrink | Hapus aset duplikat, konversi ke WebP, `isMinifyEnabled = true`, `isShrinkResources = true` | Ukuran APK lebih kecil & install lebih cepat di HP low-end | Perlu verifikasi ProGuard rules agar refleksi/plugin native tidak terhapus |

---

## Fase 3–4: Aturan Eksekusi

1. **Prioritas:** Mulai dari perbaikan berdampak tinggi dan berisiko rendah (caching aman, query scoping, `Future.wait`, `cacheWidth`, `ValueListenableBuilder`, hapus aset duplikat).
2. **Jangan Korbankan Keamanan:** Jangan pernah menaruh `Cache-Control: public` pada endpoint ber-`Authorization` atau data personal pengguna.
3. **Preservasi Fungsionalitas:** Pastikan ProGuard/R8, `gaplessPlayback`, dan fallback error builder tetap utuh.

---

## Fase 5: Verification, Rekomendasi Perbaikan & Comparison Gate

Setiap audit atau perubahan optimasi **wajib** menghasilkan dua keluaran terstruktur berikut:

1. **Verifikasi Aktual:**
   - `cd backend && npm run build`
   - `cd frontend && flutter analyze --no-pub && flutter test --no-pub`
   - `cd web && npm run build` (jika mengubah `web/`)
2. **Daftar Rekomendasi Perbaikan Bernomor (Wajib Ada):**
   Ambil seluruh temuan dari `=== ACTIONABLE RECOMMENDATIONS ===` di `perf-scan.sh` plus temuan inspeksi manual, lalu sajikan daftar bernomor berisi `[HIGH]` / `[MEDIUM]` / `[LOW]`, lokasi `File:Baris`, akar masalah, langkah perbaikan konkret, dan estimasi dampaknya agar pengguna bisa langsung memilih mana yang ingin diperbaiki.
3. **Tabel Perbandingan Before vs After:**

```markdown
### Perbandingan Before vs After
| Metrik / Area | Before | After | Peningkatan / Dampak |
|---|---|---|---|
| Backend `npm run build` | ... | ... | ... |
| Query Feed Comments/Followers | Full table scan | Scoped `ANY($1)` & `user_id` | ... |
| Startup Sync Round-Trips | N serial awaits | Parallel `Future.wait` | ... |
| Root `MaterialApp` Rebuild | Setiap `AppState` notify | Hanya saat flag berubah | ... |
| Dekode Tekstur Ikon/Feed | Full resolution | `cacheWidth` + LRU cache | ... |
| Ukuran APK / Aset | ... bytes | ... bytes | -... KB/MB |
| `flutter analyze` / `flutter test` | ... | ... | ... |
```
