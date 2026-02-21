import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';
import 'package:application/features/history/presentation/controllers/home_controller.dart';

void main() {
  group('HomeController.deleteItem', () {
    test(
      'notifies observers when removing last item without stream update',
      () async {
        final item = HistoryItem(
          id: 'item-1',
          type: ProcessingType.face,
          title: 'Face Processed',
          createdAt: DateTime(2026, 2, 21),
          inputImagePath: '/tmp/input.jpg',
          outputImagePath: '/tmp/output.jpg',
        );
        final repository = _FakeHistoryRepository(
          initialItems: [item],
          emitOnDelete: false,
        );
        final controller = HomeController(
          repository: repository,
          fileStorageService: _FakeFileStorageService(),
        );

        controller.onInit();
        await Future<void>.delayed(Duration.zero);

        var notificationCount = 0;
        final worker = ever<List<HistoryItem>>(controller.items, (_) {
          notificationCount++;
        });

        final beforeDeleteNotifications = notificationCount;

        await controller.deleteItem(item.id);

        expect(controller.items, isEmpty);
        expect(notificationCount, greaterThan(beforeDeleteNotifications));

        worker.dispose();
        controller.onClose();
        await repository.dispose();
      },
    );
  });
}

class _FakeHistoryRepository implements HistoryRepository {
  _FakeHistoryRepository({
    required List<HistoryItem> initialItems,
    required this.emitOnDelete,
  }) : _items = List<HistoryItem>.from(initialItems) {
    _controller.add(List<HistoryItem>.unmodifiable(_items));
  }

  final bool emitOnDelete;
  final List<HistoryItem> _items;
  final StreamController<List<HistoryItem>> _controller =
      StreamController<List<HistoryItem>>.broadcast();

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((item) => item.id == id);
    if (emitOnDelete) {
      _controller.add(List<HistoryItem>.unmodifiable(_items));
    }
  }

  @override
  Future<List<HistoryItem>> getAll() async =>
      List<HistoryItem>.from(_items, growable: false);

  @override
  Future<HistoryItem?> getById(String id) async {
    for (final item in _items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<void> save(HistoryItem item) async {
    _items.removeWhere((existing) => existing.id == item.id);
    _items.add(item);
    _controller.add(List<HistoryItem>.unmodifiable(_items));
  }

  @override
  Stream<List<HistoryItem>> watchAll() => _controller.stream;

  Future<void> dispose() async {
    await _controller.close();
  }
}

class _FakeFileStorageService extends FileStorageService {
  @override
  Future<void> deleteFiles(List<String> paths) async {}
}
