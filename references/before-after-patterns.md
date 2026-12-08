# Reference: Before vs After Optimization Patterns

## 1. Backend — Scoped Pagination vs Full-Table Fetch

### Before (O(N) memory & query)
```ts
const [allPosts, allComments, allFollowers] = await Promise.all([
  FeedRepository.getAllPosts(),
  FeedRepository.getAllComments(),
  FeedRepository.getAllFollowers(),
]);
// Slice 10 posts after loading every comment in the database
const sliced = ranked.slice(startIndex, startIndex + safeLimit);
```

### After (Scoped to page + user)
```ts
const [allPosts, followedSet] = await Promise.all([
  FeedRepository.getAllPosts(),
  userId ? FeedRepository.getFollowedProviderIds(userId) : Promise.resolve(new Set<string>()),
]);
const sliced = ranked.slice(startIndex, startIndex + safeLimit);
const slicedComments = await FeedRepository.getCommentsByPostIds(sliced.map((p) => p.id));
```

---

## 2. Backend — Safe Edge Caching vs Web Cache Deception

### Before (Risky: caches authenticated `/my` route publicly)
```ts
app.use('/v1/promos', publicCache(60, 300), promosRoutes);
```

### After (Public only on non-auth paths; private routes locked down)
```ts
if (req.path.includes('/wallet') || req.path.includes('/admin') || Boolean(req.headers.authorization)) {
  res.setHeader('Cache-Control', 'private, no-store, no-cache, must-revalidate, proxy-revalidate');
}
// publicCache skips /admin and /my
```

---

## 3. Frontend — Root `MaterialApp` Rebuild Isolation

### Before (Rebuilds entire MaterialApp on any wallet/GPS/order change)
```dart
ListenableBuilder(
  listenable: AppState.instance,
  builder: (context, _) {
    return MaterialApp(...);
  },
)
```

### After (Rebuilds only when `highReadabilityNotifier` toggles)
```dart
ValueListenableBuilder<bool>(
  valueListenable: AppState.instance.highReadabilityNotifier,
  builder: (context, highReadability, _) {
    return MaterialApp(...);
  },
)
```

---

## 4. Frontend — Parallel Startup Sync vs Serial Waterfall

### Before (15+ serial network round-trips)
```dart
final walletRes = await ApiClient.instance.get('/wallet/balance');
final txRes = await ApiClient.instance.get('/wallet/transactions');
final storesRes = await ApiClient.instance.get('/merchants');
```

### After (Deduplicated parallel execution)
```dart
Future<void> syncWithBackend() {
  return _syncInFlight ??= _performSyncWithBackend().whenComplete(() {
    _syncInFlight = null;
  });
}
// Inside _performSyncWithBackend:
final walletF = ApiClient.instance.get('/wallet/balance');
final txF = ApiClient.instance.get('/wallet/transactions');
final storesF = ApiClient.instance.get('/merchants');
await Future.wait([walletF, txF, storesF]);
```

---

## 5. Frontend — Bounded Base64 Cache & `cacheWidth`

### Before (Decodes base64 on every scroll/rebuild at full resolution)
```dart
final bytes = base64Decode(media.substring(commaIdx + 1));
Image.memory(bytes, fit: BoxFit.cover);
```

### After (Bounded LRU cache + 3x DPR `cacheWidth`)
```dart
final bytes = _decodeFeedBase64(media); // capped Map (max 30 entries)
Image.memory(
  bytes,
  fit: BoxFit.cover,
  cacheWidth: 900,
  gaplessPlayback: true,
);
```
