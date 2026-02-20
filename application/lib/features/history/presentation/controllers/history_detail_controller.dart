import 'dart:io';

import 'package:get/get.dart';
import 'package:gal/gal.dart';
import 'package:open_filex/open_filex.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/core/utils/share_helper.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';

/// Controller for the History Detail screen.
///
/// Loads a [HistoryItem] by ID from route arguments and exposes actions
/// for sharing, saving to gallery, opening PDFs, and deleting the item.
class HistoryDetailController extends GetxController {
  HistoryDetailController({
    required HistoryRepository repository,
    required FileStorageService fileStorageService,
  }) : _repository = repository,
       _fileStorageService = fileStorageService;

  final HistoryRepository _repository;
  final FileStorageService _fileStorageService;

  // ---------------------------------------------------------------------------
  // Reactive state
  // ---------------------------------------------------------------------------

  /// The history item being displayed. Null while loading or if not found.
  final Rx<HistoryItem?> item = Rx<HistoryItem?>(null);

  /// Whether the item is currently being loaded.
  final RxBool isLoading = true.obs;

  /// Whether the share sheet is currently being prepared / shown.
  ///
  /// Used by the UI to display a loading indicator while the system share
  /// sheet is loading (noticeable delay on first invocation).
  final RxBool isSharing = false.obs;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void onInit() {
    super.onInit();
    _loadItem();
  }

  Future<void> _loadItem() async {
    final String? id = Get.arguments as String?;
    if (id == null) {
      isLoading.value = false;
      return;
    }

    try {
      item.value = await _repository.getById(id);
    } finally {
      isLoading.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Deletes the current item from the repository and removes all associated
  /// files from disk, then navigates back to the home screen.
  ///
  /// Returns `true` if the deletion was successful so the caller can show
  /// a snackbar.
  Future<bool> deleteItem() async {
    final current = item.value;
    if (current == null) return false;

    // Collect all file paths associated with this item.
    final paths = <String>[
      current.inputImagePath,
      ?current.outputImagePath,
      ?current.thumbnailPath,
      ?current.pdfPath,
    ];

    await _repository.delete(current.id);
    await _fileStorageService.deleteFiles(paths);

    return true;
  }

  /// Shares the result file (output image for face, PDF for document) using
  /// the system share sheet.
  ///
  /// Sets [isSharing] to `true` while the share sheet is being prepared
  /// so the UI can display a loading indicator. A single-frame delay after
  /// setting the flag ensures the overlay renders before the blocking
  /// [Share.shareXFiles] call suspends the isolate.
  Future<void> shareItem() async {
    final current = item.value;
    if (current == null || isSharing.value) return;

    final filePath = _shareableFilePath(current);
    if (filePath == null) return;

    isSharing.value = true;

    // Yield one frame so the Obx overlay can render before the blocking call.
    await Future<void>.delayed(const Duration(milliseconds: 50));

    try {
      await ShareHelper.shareFile(filePath);
    } finally {
      isSharing.value = false;
    }
  }

  /// Saves the result image to the device photo gallery.
  ///
  /// For face items the output image is saved; for document items the
  /// input image is saved (the PDF is the primary artifact for documents).
  ///
  /// Returns `true` if the save was successful.
  Future<bool> saveToGallery() async {
    final current = item.value;
    if (current == null) return false;

    final filePath = current.type == ProcessingType.face
        ? (current.outputImagePath ?? current.inputImagePath)
        : current.inputImagePath;

    if (!await File(filePath).exists()) return false;

    try {
      await Gal.putImage(filePath);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Opens the PDF file associated with a document item using the platform
  /// default PDF viewer.
  Future<void> openPdf() async {
    final current = item.value;
    if (current == null) return;

    final pdfPath = current.pdfPath;
    if (pdfPath == null || !await File(pdfPath).exists()) return;

    await OpenFilex.open(pdfPath);
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Returns the file path that should be shared for the given item.
  String? _shareableFilePath(HistoryItem historyItem) {
    if (historyItem.type == ProcessingType.document) {
      return historyItem.pdfPath;
    }
    // Face: share the output (processed) image, falling back to input.
    return historyItem.outputImagePath ?? historyItem.inputImagePath;
  }
}
