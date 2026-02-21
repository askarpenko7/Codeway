import 'dart:async';

import 'package:flutter/foundation.dart';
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
  Worker? _itemsWorker;
  Worker? _loadingWorker;

  @override
  void onInit() {
    super.onInit();
    _log('onInit');
    _watchSubscription = _repository.watchAll().listen(
      (allItems) {
        _log(
          'watchAll event: count=${allItems.length}, '
          'ids=${allItems.map((e) => e.id).join(',')}',
        );
        items.value = allItems;
        isLoading.value = false;
      },
      onError: (_) {
        _log('watchAll error received');
        isLoading.value = false;
      },
    );

    _itemsWorker = ever<List<HistoryItem>>(items, (list) {
      _log(
        'items changed: count=${list.length}, '
        'ids=${list.map((e) => e.id).join(',')}',
      );
    });
    _loadingWorker = ever<bool>(isLoading, (loading) {
      _log('isLoading changed: $loading');
    });
  }

  /// Explicitly reloads items from the repository.
  ///
  /// Called as a safety net when returning to the home screen to ensure the
  /// list is up-to-date even if a stream event was missed.
  Future<void> refreshItems() async {
    _log('refreshItems start');
    final allItems = await _repository.getAll();
    _log(
      'refreshItems result: count=${allItems.length}, '
      'ids=${allItems.map((e) => e.id).join(',')}',
    );
    items.value = allItems;
    isLoading.value = false;
  }

  @override
  void onClose() {
    _log('onClose');
    _watchSubscription?.cancel();
    _itemsWorker?.dispose();
    _loadingWorker?.dispose();
    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Deletes the history item with [id] from the repository and removes all
  /// associated files (input, output, thumbnail, PDF) from disk.
  ///
  /// The reactive [items] list is updated **synchronously** (before any
  /// `await`) so the UI reflects the deletion in the same frame as the
  /// [Dismissible.onDismissed] callback. This prevents a blank-list flash
  /// where the [Dismissible] has animated the tile off-screen but the
  /// [Obx] still renders [_HistoryList] because `items.isEmpty` is false.
  ///
  /// Hive persistence follows immediately after. If the Hive delete fails,
  /// the item is re-inserted into the reactive list as a rollback so it
  /// reappears in the UI.
  ///
  /// File cleanup is best-effort; failures do not prevent the deletion from
  /// being considered successful.
  Future<void> deleteItem(String id) async {
    _log('deleteItem start: id=$id, currentCount=${items.length}');
    // Look up the item from the local list synchronously so we can remove
    // it from the reactive list and collect file paths without yielding.
    final item = items.firstWhereOrNull((e) => e.id == id);

    // Collect all file paths BEFORE any mutations.
    final paths = <String>[
      ?item?.inputImagePath,
      ?item?.outputImagePath,
      ?item?.thumbnailPath,
      ?item?.pdfPath,
    ];

    // *** UPDATE THE UI FIRST (synchronous) ***
    // Remove from the reactive list immediately so that the Obx rebuild
    // triggered by Dismissible.onDismissed sees an empty list and switches
    // to the EmptyState widget without a blank-area flash.
    final removedCountBefore = items.length;
    items.removeWhere((e) => e.id == id);
    // Ensure observers rebuild even if RxList mutation helpers do not
    // broadcast for this operation in all cases.
    if (items.length != removedCountBefore) {
      items.refresh();
    }
    _log(
      'deleteItem after local remove: before=$removedCountBefore, '
      'after=${items.length}, isEmpty=${items.isEmpty}',
    );

    // *** THEN PERSIST ***
    // Always call repository.delete() regardless of whether the item was
    // found in the local list. This ensures the Hive record is removed
    // and the item will not reappear after an app restart.
    try {
      await _repository.delete(id);
      _log('deleteItem repository delete success: id=$id');
    } catch (_) {
      _log('deleteItem repository delete failed: id=$id, rolling back');
      // If Hive delete fails, roll back the optimistic UI update so the
      // item reappears and the user can retry.
      if (item != null) {
        items.add(item);
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      return;
    }

    // File cleanup is best-effort; failures must not prevent the deletion
    // from being considered successful.
    if (paths.isNotEmpty) {
      try {
        await _fileStorageService.deleteFiles(paths);
        _log('deleteItem file cleanup success: id=$id');
      } catch (_) {
        _log('deleteItem file cleanup failed (ignored): id=$id');
        // Silently ignore file cleanup errors. The Hive record is already
        // deleted, so the item will not reappear.
      }
    }
    _log('deleteItem complete: id=$id, finalCount=${items.length}');
  }

  void _log(String message) {
    debugPrint('[HomeController] $message');
  }
}
