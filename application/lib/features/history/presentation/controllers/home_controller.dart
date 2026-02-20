import 'dart:async';

import 'package:get/get.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';

/// Controller for the Home screen.
///
/// Loads history items reactively via [HistoryRepository.watchAll] and exposes
/// a [deleteItem] method that removes the item from the repository and deletes
/// its associated files from disk.
class HomeController extends GetxController {
  HomeController({
    required HistoryRepository repository,
    required FileStorageService fileStorageService,
  }) : _repository = repository,
       _fileStorageService = fileStorageService;

  final HistoryRepository _repository;
  final FileStorageService _fileStorageService;

  // ---------------------------------------------------------------------------
  // Reactive state
  // ---------------------------------------------------------------------------

  /// The current list of history items, sorted newest-first by the repository.
  final RxList<HistoryItem> items = <HistoryItem>[].obs;

  /// Whether the initial load is still in progress.
  final RxBool isLoading = true.obs;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  StreamSubscription<List<HistoryItem>>? _watchSubscription;

  @override
  void onInit() {
    super.onInit();
    _watchSubscription = _repository.watchAll().listen(
      (allItems) {
        items.value = allItems;
        isLoading.value = false;
      },
      onError: (_) {
        isLoading.value = false;
      },
    );
  }

  /// Explicitly reloads items from the repository.
  ///
  /// Called as a safety net when returning to the home screen to ensure the
  /// list is up-to-date even if a stream event was missed.
  Future<void> refreshItems() async {
    items.value = await _repository.getAll();
    isLoading.value = false;
  }

  @override
  void onClose() {
    _watchSubscription?.cancel();
    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Deletes the history item with [id] from the repository and removes all
  /// associated files (input, output, thumbnail, PDF) from disk.
  Future<void> deleteItem(String id) async {
    final item = items.firstWhereOrNull((e) => e.id == id);
    if (item == null) return;

    // Collect all file paths associated with this item.
    final paths = <String>[
      item.inputImagePath,
      ?item.outputImagePath,
      ?item.thumbnailPath,
      ?item.pdfPath,
    ];

    await _repository.delete(id);
    await _fileStorageService.deleteFiles(paths);
  }
}
