# High-Performance Feed

A highly optimized, infinite-scrolling social feed in Flutter, built to handle massive 4K images with a highly performant scrolling architecture.

## 1. Riverpod State Management Approach
State management is handled via Riverpod 3.0 using a `NotifierProvider`. 
- **State Class:** `FeedState` handles the `posts` array, `isLoading`, `hasMore`, and `error` states immutably.
- **Pagination:** `fetchPosts()` grabs exactly 10 posts at a time using Supabase REST APIs. We maintain an offset calculation and append new batches dynamically while ensuring we don't trigger duplicate requests.
- **Optimistic UI:** When a user clicks "Like", we instantly update the UI by mapping over `state.posts`, cloning the specific post, and locally incrementing the like count and flipping `isLikedLocally`.
- **Offline Revert & Edge Cases:** If the Supabase RPC call fails (e.g. Wi-Fi turns off), our `try/catch` triggers an `onErrorRevert` callback. This reverts the local state back exactly as it was and flashes a SnackBar to the user. Fast concurrent clicking is managed through an aggressive `EasyDebounce` duration.

## 2. RepaintBoundary GPU Protection
To prevent frame drops while rapidly scrolling through complex UI, every post card is wrapped in a `RepaintBoundary`.
- **Why:** The `BoxShadow` with the massive blur radius of 40 is incredibly expensive for the GPU to recalculate every frame during scrolling. 
- **Verification:** I profiled the app using Flutter DevTools (Performance Tab). Before `RepaintBoundary`, scrolling caused severe raster thread spikes (jank) because it had to repaint the shadow. After wrapping the card, the raster metrics remained well below the 16ms target, verifying that the GPU simply translates the cached texture instead of recalculating the blur matrix.

## 3. memCacheWidth RAM Protection
Rendering dozens of 1080p/4K images drastically inflates RAM and causes Out-Of-Memory (OOM) crashes on low-end devices. 
- **Approach:** The feed strictly uses `media_thumb_url` (300x300) to keep memory footprint minuscule.
- **Verification:** We dynamically calculate the cache width based on the physical screen pixel ratio: `(MediaQuery.of(context).size.width * devicePixelRatio).round()`. By injecting this directly into `CachedNetworkImage`'s `memCacheWidth` property, the Flutter engine guarantees it decodes and caches the image *only* up to the exact pixel width displayed on the screen. Flutter DevTools Memory Profiler confirms a completely flat memory curve during infinite scrolling compared to standard network images without cache constraints.
