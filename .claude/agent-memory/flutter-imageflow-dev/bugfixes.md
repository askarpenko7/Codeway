# Bug Fixes Reference

## iOS Sandbox UUID Rotation (File Path Persistence)
**Root cause**: iOS can change the app container UUID between launches, making stored absolute paths stale.
- `/var/mobile/Containers/Data/Application/<UUID>/Documents/` -- UUID portion changes
- Absolute paths stored in Hive become invalid after UUID rotation
- Files still exist on disk, just at a different absolute path

**Fix (applied)**: Store RELATIVE paths in Hive, resolve to absolute at runtime.
- `FilePaths.init()` called in `main.dart` before Hive init -- caches current docs dir
- `FilePaths.toRelative(abs)` strips docs dir prefix -> e.g. `imageflow/originals/abc.jpg`
- `FilePaths.toAbsolute(rel)` prepends current docs dir
- `HistoryItemMapper.toModel()` converts absolute->relative before Hive write
- `HistoryItemMapper.toEntity()` converts relative->absolute on Hive read
- **Backwards compat**: `toAbsolute()` detects stale absolute paths (file missing + contains `/imageflow/`) and reconstructs with current docs dir

## Share Loading Indicator
**Problem**: First share sheet invocation has noticeable delay (system loads share extensions).
**Fix**: Added `RxBool isSharing` to FaceResultController, DocumentResultController, HistoryDetailController.
- Set true before `ShareHelper.shareFile()`, false in `finally` block
- Guard: early return if `isSharing.value` already true (prevent double-tap)
- Screens show `_SharingOverlay` (semi-transparent black + CircularProgressIndicator) in a Stack when `isSharing` is true

## Bottom Sheet Navigator Pop Issue
**Root cause**: `showModalBottomSheet` uses `useRootNavigator: true` by default, but button callbacks inside the sheet called `Navigator.of(context).pop()` where `context` resolved to GetX's nested navigator instead of the root navigator. The sheet never received the return value.
**Fix**: Use `Navigator.of(context, rootNavigator: true)` for pop calls inside bottom sheets.
**Key pattern**: Always obtain root navigator BEFORE showing the bottom sheet and use that reference for all pop calls inside.

## watchAll() Listener Leak + Delete Race Condition (Home Screen) -- FINAL FIX v4
**Symptoms**: First delete works. Second delete (after add->delete->add->delete cycle) shows blank screen instead of empty state AND deletion may not persist to Hive.

**Root causes**:
1. **watchAll() created per-subscriber StreamControllers with manual listener counting** -- When `fenix: true` recreated the HomeController, the old onClose cancelled one subscription while a new onInit created another. The manual `_listenerCount` and `_activeControllers` list got out of sync, leading to orphaned `box.watch()` subscriptions and duplicate event emissions.
2. **_deletingIds was instance state lost on controller re-creation** -- The `_deletingIds` set that guarded against race conditions was local to each controller instance. When GetX recreated the controller via `fenix: true`, the new instance had an empty set, making the guard ineffective.
3. **Timing: new controller's stream hadn't emitted initial data when deleteItem was called** -- The dismiss callback captured the old item reference but ran against the new controller instance whose `items` list was still empty.

**Fix (v4) -- two-layer approach**:

**`HistoryRepositoryImpl.watchAll()`** -- rewritten with broadcast pattern:
- Single shared `StreamController.broadcast` created lazily, reused across all callers
- `onListen` (first subscriber) sets up ONE `box.watch()` subscription
- `onCancel` (last subscriber) tears down `box.watch()` AND closes/nulls the broadcast controller
- Each `watchAll()` call returns a per-subscriber wrapper stream that: (a) subscribes to broadcast, (b) seeds initial snapshot via `_emitInitialSnapshot`, (c) on cancel, unsubscribes from broadcast and closes itself
- `_emitCurrentState()` pushes to broadcast controller (which fans out to all wrappers)
- No manual listener counting, no `_activeControllers` list, no sync issues

**`HomeController`** -- simplified:
- Removed `_deletingIds` set entirely (no longer needed)
- Removed `_safeRefresh()` method
- `deleteItem()`: repo.delete() first (in try/catch), then `items.removeWhere()` unconditionally
- No filtering logic in stream listener -- just `items.value = allItems`
- The stream will also fire after delete (via box.watch -> broadcast -> wrapper), but assigning the same empty list is idempotent

**Key insight**: The broadcast controller pattern is the correct way to implement `watchAll()` for Hive boxes. It cleanly handles multiple subscribe/cancel cycles without manual reference counting. The `onListen`/`onCancel` callbacks of `StreamController.broadcast` are called exactly when the first/last subscriber joins/leaves, making box.watch() lifecycle management trivial.

## Empty State Not Showing After Deleting Last Item
**Symptom**: After swiping to delete the last item, the EmptyState widget does not appear. The screen shows a blank area (the Dismissible shrinks the tile to zero height, but the ListView remains rendered because `items.isEmpty` is still `false`).

**Root cause**: In the race-condition-fix version of `deleteItem()`, `items.removeWhere()` was placed AFTER `await _repository.delete(id)`. Because `Dismissible.onDismissed` is a `VoidCallback` (the returned Future is discarded), the `deleteItem` async method yields at the first `await`. Flutter may render one or more frames during this gap. During those frames, the `Obx` still sees `items.isEmpty == false` (the item hasn't been removed from the reactive list yet), so it renders `_HistoryList` with `itemCount: 1`. But the `Dismissible` for that item has already completed its animation and renders as zero-size. The user sees a blank list area. The `items.removeWhere()` fires later (after the await), but by then the `Dismissible`/`ListView` state may be inconsistent, or the user has already perceived the blank state.

**Fix**: Use optimistic UI update pattern -- call `items.removeWhere()` **synchronously** BEFORE any `await`, so the `Obx` rebuilds in the same frame as the `onDismissed` callback and immediately shows `_EmptyState`. Then persist to Hive afterward. If Hive delete fails, roll back the optimistic update by re-inserting the item.

**Key insight**: When working with `Dismissible.onDismissed` (which is a `VoidCallback`, not a `Future`), any data mutations must happen synchronously to avoid blank-state flashes. The async persistence can follow as a background operation.

## Camera Not Re-initializing on Swipe-Back Navigation
**Symptom**: Navigate Camera -> Processing -> Result -> FullScreenPreview, then swipe-back (iOS gesture) to Camera. Camera stays stuck on "Initializing camera..." loading state forever.

**Root cause**: `AppCameraController.onInit()` initializes the camera hardware once. When routes are pushed on top of the camera screen, the controller stays alive (route is still in stack) but `onInit` is never called again on swipe-back. `WidgetsBindingObserver.didChangeAppLifecycleState` only handles app lifecycle (background/foreground), NOT route visibility changes. There was no mechanism to detect when the camera screen became the top visible route again.

**Fix**: Route-aware camera pause/resume using Flutter's `RouteObserver` pattern:
1. Global `RouteObserver<ModalRoute<void>>` registered in `GetMaterialApp.navigatorObservers` (in `app.dart`)
2. `CameraScreen` converted from `GetView` to `StatefulWidget` with `RouteAware` mixin
3. `didPushNext()` calls `controller.pauseCamera()` -- disposes camera hardware when covered
4. `didPopNext()` calls `controller.resumeCamera()` -- re-checks permission and re-inits camera when uncovered
5. New `_pausedByRoute` flag in controller prevents `didChangeAppLifecycleState.resumed` from re-initing camera while still covered by a route (edge case: app backgrounded while camera screen is not visible)

**Key files**: `app.dart`, `camera_controller.dart`, `camera_screen.dart`

## iOS Lock/Unlock Lifecycle Race (Camera Stuck Loading)
**Symptom**: On iOS lock/unlock, lifecycle emits `inactive -> hidden -> paused`. Camera disposes during this chain, but quick unlock can miss a clean re-init path and camera screen stays stuck in loading.

**Root cause**:
1. Treating `inactive` as immediate dispose trigger is too aggressive; `inactive` is often transient on iOS.
2. Re-init logic relied too strictly on a single pause flag, so edge timing could skip re-init when controller was disposed/disposal-adjacent.
3. UI sometimes attempted to read `CameraController.value` while controller was being disposed, causing disposed-controller exceptions.

**Fix (applied)**:
1. **Debounce `inactive`** in `AppCameraController`:
   - Add `_inactiveDisposeDebounce` (350ms)
   - Cancel debounce on `resumed` / `hidden` / `paused` / `detached`
   - Only dispose on debounce fire if lifecycle is still not `resumed`
2. **Dispose on true background states** (`hidden`, `paused`, `detached`) via `_handleAppPaused(trigger: ...)`
3. **Harden resume re-init**:
   - Re-init when screen is visible (`!_pausedByRoute`) and camera is not initialized, if camera was previously active OR permission is granted with null controller
   - If dispose is still in progress, set `_pendingResumeInit = true` and re-init after disposal
4. **Prevent disposed preview reads**:
   - In `camera_screen.dart`, guard all `cameraCtrl.value` reads with safe helper (`_readCameraValue`) and return empty widgets when unavailable

**Key pattern**:
- `inactive` is transient on iOS, not a reliable background signal.
- Prefer: debounce/cancel on `inactive`, immediate dispose on `paused/hidden/detached`, and explicit resume re-init checks with route visibility guard.

## Previous EXIF/Orientation Fixes (for reference)
- `ImageOrientation.normalize()` writes to `getApplicationCacheDirectory()/normalized/` (not temp)
- Processing services call `saveOriginal(normalizedPath)` to copy to persistent docs dir
- Both face and document services use the persistent copy path in ProcessingResult
