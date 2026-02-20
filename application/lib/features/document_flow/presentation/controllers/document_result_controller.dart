import 'dart:io';

import 'package:get/get.dart';
import 'package:gal/gal.dart';
import 'package:open_filex/open_filex.dart';
import 'package:uuid/uuid.dart';

import 'package:application/app/routes.dart';
import 'package:application/core/services/file_storage_service.dart';
import 'package:application/core/utils/share_helper.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';
import 'package:application/features/processing/domain/models/processing_result.dart';

/// Controller for the Document Result screen.
///
/// Receives a [ProcessingResult] via [Get.arguments] when opened from the
/// processing pipeline (new result), or a [HistoryItem] when opened from
/// history (already saved). Exposes reactive state and action methods for
/// share, save-to-gallery, delete, open-pdf, and save-to-history.
class DocumentResultController extends GetxController {
  DocumentResultController({
    required HistoryRepository repository,
    required FileStorageService fileStorageService,
  }) : _repository = repository,
       _fileStorageService = fileStorageService;

  final HistoryRepository _repository;
  final FileStorageService _fileStorageService;

  static const _uuid = Uuid();

  // ---------------------------------------------------------------------------
  // Reactive state
  // ---------------------------------------------------------------------------

  /// The processing result being displayed. Null if arguments were invalid.
  final Rx<ProcessingResult?> result = Rx<ProcessingResult?>(null);

  /// Whether this result has already been saved to history.
  ///
  /// `false` when the screen is opened from the processing pipeline (new
  /// result); `true` when opened from history. Controls visibility of the
  /// "Done" button.
  final RxBool isSaved = false.obs;

  /// Whether the share sheet is currently being prepared / shown.
  ///
  /// Used by the UI to display a loading indicator while the system share
  /// sheet is loading (noticeable delay on first invocation).
  final RxBool isSharing = false.obs;

  /// The history item ID, set after saving to history or when loaded from
  /// an existing history item.
  String? _historyItemId;

  /// The creation date for display purposes.
  final Rx<DateTime> createdAt = DateTime.now().obs;

  /// The document title for display.
  final RxString title = ''.obs;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void onInit() {
    super.onInit();
    _loadFromArguments();
  }

  void _loadFromArguments() {
    final args = Get.arguments;

    if (args is ProcessingResult) {
      // New result from the processing pipeline.
      result.value = args;
      isSaved.value = false;
      createdAt.value = DateTime.now();
      title.value = args.metadata['pageTitle'] as String? ?? 'Document Scan';
    } else if (args is HistoryItem) {
      // Existing item opened from history.
      result.value = ProcessingResult(
        type: args.type,
        inputPath: args.inputImagePath,
        outputPath: args.outputImagePath ?? args.inputImagePath,
        thumbnailPath: args.thumbnailPath,
        pdfPath: args.pdfPath,
        metadata: args.metadata ?? {},
      );
      isSaved.value = true;
      _historyItemId = args.id;
      createdAt.value = args.createdAt;
      title.value = args.title;
    }
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Saves the current result to history, creating a [HistoryItem] with a
  /// new UUID, then navigates to the home screen.
  ///
  /// This is triggered by the "Done" button (only shown for new results).
  Future<void> saveToHistory() async {
    final current = result.value;
    if (current == null || isSaved.value) return;

    final id = _uuid.v4();

    // Determine file size of the PDF (or output image as fallback).
    int? fileSizeBytes;
    final targetPath = current.pdfPath ?? current.outputPath;
    final targetFile = File(targetPath);
    if (await targetFile.exists()) {
      fileSizeBytes = await targetFile.length();
    }

    final item = HistoryItem(
      id: id,
      type: ProcessingType.document,
      title: title.value.isNotEmpty ? title.value : 'Document Scan',
      createdAt: createdAt.value,
      inputImagePath: current.inputPath,
      outputImagePath: current.outputPath,
      thumbnailPath: current.thumbnailPath,
      pdfPath: current.pdfPath,
      fileSizeBytes: fileSizeBytes,
      metadata: current.metadata.isNotEmpty ? current.metadata : null,
    );

    await _repository.save(item);
    _historyItemId = id;
    isSaved.value = true;

    Get.offAllNamed(AppRoutes.home);
  }

  /// Shares the PDF file (or the output image if no PDF) using the system
  /// share sheet.
  ///
  /// Sets [isSharing] to `true` while the share sheet is being prepared
  /// so the UI can display a loading indicator. A single-frame delay after
  /// setting the flag ensures the overlay renders before the blocking
  /// [Share.shareXFiles] call suspends the isolate.
  Future<void> shareItem() async {
    final current = result.value;
    if (current == null || isSharing.value) return;

    isSharing.value = true;

    // Yield one frame so the Obx overlay can render before the blocking call.
    await Future<void>.delayed(const Duration(milliseconds: 50));

    try {
      final filePath = current.pdfPath ?? current.outputPath;
      await ShareHelper.shareFile(filePath);
    } finally {
      isSharing.value = false;
    }
  }

  /// Saves the original input image to the device photo gallery.
  ///
  /// Returns `true` if the save was successful.
  Future<bool> saveToGallery() async {
    final current = result.value;
    if (current == null) return false;

    // For document flow, save the input image (the scanned photo) to gallery.
    final filePath = current.inputPath;
    if (!await File(filePath).exists()) return false;

    try {
      await Gal.putImage(filePath);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Deletes the result from history (if saved) and removes all associated
  /// files from disk.
  ///
  /// Returns `true` if the deletion was successful.
  Future<bool> deleteItem() async {
    final current = result.value;
    if (current == null) return false;

    // If the item was saved to history, delete from repository.
    if (isSaved.value && _historyItemId != null) {
      await _repository.delete(_historyItemId!);
    }

    // Delete associated files from disk.
    final paths = <String>[
      current.inputPath,
      current.outputPath,
      ?current.thumbnailPath,
      ?current.pdfPath,
    ];

    await _fileStorageService.deleteFiles(paths);

    return true;
  }

  /// Opens the generated PDF using the system default PDF viewer.
  Future<void> openPdf() async {
    final pdfPath = result.value?.pdfPath;
    if (pdfPath == null) return;

    await OpenFilex.open(pdfPath);
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// The file size of the PDF (or output) in KB, or `null` if not available.
  int? get fileSizeKb {
    final current = result.value;
    if (current == null) return null;

    final targetPath = current.pdfPath ?? current.outputPath;
    final file = File(targetPath);
    if (!file.existsSync()) return null;

    return (file.lengthSync() / 1024).round();
  }

  /// The page count from metadata, defaulting to 1.
  int get pageCount {
    return result.value?.metadata['pageCount'] as int? ?? 1;
  }

  /// Whether a PDF file exists for this result.
  bool get hasPdf => result.value?.pdfPath != null;
}
