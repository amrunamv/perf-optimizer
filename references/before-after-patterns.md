# Reference: Polyglot Before vs After Optimization Patterns

## 1. SQL / PostgreSQL / Any Backend — Scoped Batching vs N+1 / Full-Table Fetch

### Before (Loads all rows or queries inside a loop)
```sql
SELECT * FROM comments ORDER BY created_at ASC;
```

### After (Scoped to paginated parent IDs)
```sql
SELECT id, post_id, author_name, body, created_at
FROM comments
WHERE post_id = ANY($1)
ORDER BY created_at ASC;
```

---

## 2. Node.js / TypeScript — Async Crypto & Non-Blocking Worker

### Before (Blocks main event loop)
```ts
const derived = crypto.pbkdf2Sync(pin, salt, 10_000, 32, 'sha256');
```

### After (Offloaded to libuv threadpool)
```ts
const pbkdf2Async = promisify(crypto.pbkdf2);
const derived = await pbkdf2Async(pin, salt, 10_000, 32, 'sha256');
```

---

## 3. Python (FastAPI / Asyncio) — Non-Blocking Parallel I/O

### Before (Serial & blocks event loop)
```python
r1 = requests.get(url1)
r2 = requests.get(url2)
```

### After (Async parallel with explicit timeout)
```python
async with httpx.AsyncClient(timeout=5.0) as client:
    r1, r2 = await asyncio.gather(client.get(url1), client.get(url2))
```

---

## 4. Go — Pooled HTTP Client with Timeout

### Before (No timeout on DefaultClient)
```go
resp, err := http.Get(url)
```

### After (Reusable client with connection pooling & timeout)
```go
var httpClient = &http.Client{
    Timeout: 5 * time.Second,
    Transport: &http.Transport{MaxIdleConnsPerHost: 16},
}
resp, err := httpClient.Get(url)
```

---

## 5. Rust — Avoid Unnecessary Allocations & Blocking Sleep in Async

### Before (Allocates String & blocks executor)
```rust
std::thread::sleep(Duration::from_millis(50));
let s = input.to_string();
```

### After (Non-blocking sleep & borrowed slice)
```rust
tokio::time::sleep(Duration::from_millis(50)).await;
let s: &str = input.as_ref();
```

---

## 6. Flutter / Dart — Isolated Root State, Parallel Sync & `cacheWidth`

### Before
```dart
ListenableBuilder(
  listenable: AppState.instance,
  builder: (_, __) => MaterialApp(...),
);
// Image without cacheWidth
Image.memory(base64Decode(raw), fit: BoxFit.cover);
```

### After
```dart
ValueListenableBuilder<bool>(
  valueListenable: AppState.instance.highReadabilityNotifier,
  builder: (_, highReadability, __) => MaterialApp(...),
);
// Bounded LRU cache + 3x DPR cacheWidth
Image.memory(cachedBytes, fit: BoxFit.cover, cacheWidth: 900, gaplessPlayback: true);
```
