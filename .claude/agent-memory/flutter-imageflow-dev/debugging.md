# Debugging Notes

## ML Kit Face Detection Returns Empty (RESOLVED - Round 2)

**Symptom:** Face detection always returns 0 faces, even for clear face photos. All images routed to document flow, then document flow throws `NoTextDetectedException` ("No Text Found").

**Root Cause (Original, Incomplete):** `InputImage.fromFilePath` on iOS does not reliably convey EXIF orientation to ML Kit's face detector. The initial fix created `ImageOrientation` utility to normalize EXIF orientation.

**Root Cause (Actual):** The `ImageOrientation._normalizeBytes()` function checked `decoded.exif.imageIfd.hasOrientation` AFTER decoding with the `image` package v4. However, **the `image` package v4 automatically bakes EXIF orientation into the pixel data during JPEG decoding AND clears the orientation tag** (sets it to null). This happens in `getImageFromJpeg()` inside `_jpeg_quantize_io.dart`. Therefore `hasOrientation` was ALWAYS `false` after `decodeImage()`, making `_normalizeBytes()` always return `null` (no normalization needed), which meant `normalize()` always returned the ORIGINAL file path unchanged to ML Kit.

**The Fix:** Read raw EXIF from the file bytes BEFORE full image decoding using `img.decodeJpgExif(bytes)` (which parses only the EXIF APP1 segment without decoding pixels). If the raw EXIF orientation is non-trivial (not 1, not absent), then do a full `decodeImage()` (which auto-rotates pixels) and re-encode as upright JPEG.

**Key Details:**
- `image` package v4 `getImageFromJpeg()` (in `_jpeg_quantize_io.dart` line ~209): reads EXIF orientation, flips width/height if needed, places pixels in correct positions based on orientation, then sets `exif.imageIfd.orientation = null`
- `img.decodeJpgExif(bytes)` reads raw EXIF from JPEG bytes without full decode -- this is the correct way to check orientation
- `img.decodeImage(bytes)` returns already-rotated pixels with orientation tag cleared
- `img.bakeOrientation(decoded)` is therefore a no-op after `decodeImage` (orientation already baked)
- Simple re-encode after `decodeImage` produces an upright JPEG suitable for ML Kit

**Files Changed:**
- `lib/core/utils/image_orientation.dart` -- Fixed `_normalizeBytes()` to use `decodeJpgExif` for EXIF check
- `lib/features/face_flow/domain/usecases/detect_faces_usecase.dart` -- Added debug logging
- `lib/features/processing/data/services/content_detector.dart` -- Added debug logging

**Lesson:** When using the `image` package v4, never check EXIF properties on a decoded `Image` object -- the decoder may have already consumed and cleared them. Always read raw EXIF from the original bytes.
