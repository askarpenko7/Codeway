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

## Previous EXIF/Orientation Fixes (for reference)
- `ImageOrientation.normalize()` writes to `getApplicationCacheDirectory()/normalized/` (not temp)
- Processing services call `saveOriginal(normalizedPath)` to copy to persistent docs dir
- Both face and document services use the persistent copy path in ProcessingResult
