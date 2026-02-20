# M7: Document Flow Implementation Details

## Services (all under `lib/features/document_flow/data/services/`)

### EdgeDetectionService
- `detectEdges(textBlocks, imageWidth, imageHeight)` -> `List<Offset>` (4 corners)
- Computes axis-aligned bounding rect of all text block bounding boxes + 5% margin
- Falls back to full image with 2% inset when no text blocks
- Synchronous (no isolate needed -- just math)

### PerspectiveTransformService
- `transform(imageBytes, corners)` -> `Future<Uint8List>`
- Crops to axis-aligned bounding rect of corners (simplified; full warp noted in comments)
- Runs in `Isolate.run()` -- corners passed as flat `List<double>` (Offset not sendable)
- Returns JPEG quality 95

### ContrastEnhancementService
- `enhance(imageBytes)` -> `Future<Uint8List>`
- Pipeline: normalize -> contrast 1.3x -> brightness 1.05x
- Runs in `Isolate.run()`
- Returns JPEG quality 95

### PdfGenerationService
- `generatePdf(processedImageBytes, title)` -> `Future<String>` (path)
- Uses `pdf` package: `pw.Document` + `pw.Page(A4)` + `pw.Image(pw.MemoryImage(bytes))`
- Saves via `FileStorageService.savePdf()` with UUID filename
- Constructor takes `FileStorageService`

### DocumentProcessingService (orchestrator)
- `process(imagePath, onProgress)` -> `Future<ProcessingResult>`
- Pipeline: recognizeText(0.15) -> detectEdges(0.3) -> transform(0.5) -> enhance(0.65) -> generatePdf(0.8) -> thumbnail(0.9) -> saveFiles(1.0)
- Throws `NoTextDetectedException` (custom exception, same pattern as `NoFacesDetectedException`)
- `_deriveTitle()` extracts first non-empty line (max 60 chars) for PDF title
- `_generateThumbnail()` static isolate function (same pattern as face flow, max 200px)
- `_getImageDimensions()` static isolate function to decode image just for width/height
- `dispose()` cleans up `RecognizeTextUseCase`
- Metadata: `textLength`, `pageCount` (always 1), `pageTitle`

## ProcessingController Updates
- Now takes `DocumentProcessingService` as third constructor param
- Document case calls `_documentProcessingService.process()` (was placeholder)
- Catches `NoTextDetectedException` -> errorType `no_text`
- `onClose()` disposes all three services

## ProcessingBinding Updates
- Registers all 5 document services + `RecognizeTextUseCase`
- Registration order: shared -> face pipeline -> document pipeline -> controller
- `FileStorageService` expected from `InitialBinding`
