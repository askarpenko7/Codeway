import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/design_system/widgets/app_history_tile.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';
import 'package:application/features/history/presentation/controllers/home_controller.dart';
import 'package:application/features/history/presentation/screens/home_screen.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

class _FakeHistoryRepository implements HistoryRepository {
  _FakeHistoryRepository({this.items = const []});

  final List<HistoryItem> items;
  final StreamController<List<HistoryItem>> _controller =
      StreamController<List<HistoryItem>>.broadcast();

  @override
  Future<List<HistoryItem>> getAll() async => List.from(items);

  @override
  Future<HistoryItem?> getById(String id) async => items
      .cast<HistoryItem?>()
      .firstWhere((e) => e?.id == id, orElse: () => null);

  @override
  Future<void> save(HistoryItem item) async {}

  @override
  Future<void> delete(String id) async {}

  @override
  Stream<List<HistoryItem>> watchAll() {
    // Emit initial items immediately, then forward stream events.
    Future.microtask(() => _controller.add(List.from(items)));
    return _controller.stream;
  }

  void dispose() {
    _controller.close();
  }
}

class _FakeFileStorageService extends FileStorageService {
  @override
  Future<void> deleteFiles(List<String> paths) async {}
}

// ---------------------------------------------------------------------------
// Test helper
// ---------------------------------------------------------------------------

/// Builds a minimal GetMaterialApp with the HomeScreen and pre-registered
/// dependencies. This avoids pulling in the full app routing and bindings.
Widget _buildTestApp({required List<HistoryItem> items}) {
  final repository = _FakeHistoryRepository(items: items);
  final fileStorage = _FakeFileStorageService();

  // Register the controller directly (same as HomeBinding would do).
  final controller = HomeController(
    repository: repository,
    fileStorageService: fileStorage,
  );

  // Reset GetX and register dependencies.
  Get.reset();
  Get.put<HistoryRepository>(repository);
  Get.put<FileStorageService>(fileStorage);
  Get.put<HomeController>(controller);

  return GetMaterialApp(
    home: const HomeScreen(),
    // Dark theme to match AppColors expectations.
    theme: ThemeData.dark(useMaterial3: true),
  );
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  tearDown(() {
    Get.reset();
  });

  group('HomeScreen empty state', () {
    testWidgets('shows "No images yet" text when repository is empty', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_buildTestApp(items: []));
      // Wait for the stream to emit and the loading state to resolve.
      await tester.pumpAndSettle();

      // Verify empty state text is shown.
      expect(find.text('No images yet'), findsOneWidget);
      expect(
        find.text('Capture a photo or pick from gallery to get started.'),
        findsOneWidget,
      );
    });

    testWidgets('shows "Get Started" button when repository is empty', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_buildTestApp(items: []));
      await tester.pumpAndSettle();

      // Verify the "Get Started" button is rendered.
      expect(find.text('Get Started'), findsOneWidget);
    });
  });

  group('HomeScreen with items', () {
    testWidgets('renders correct number of history tiles', (
      WidgetTester tester,
    ) async {
      final items = [
        HistoryItem(
          id: 'item-1',
          type: ProcessingType.face,
          title: 'Face Processed',
          createdAt: DateTime(2026, 1, 15),
          inputImagePath: '/tmp/input1.jpg',
        ),
        HistoryItem(
          id: 'item-2',
          type: ProcessingType.document,
          title: 'Scanned Document',
          createdAt: DateTime(2026, 1, 14),
          inputImagePath: '/tmp/input2.jpg',
        ),
        HistoryItem(
          id: 'item-3',
          type: ProcessingType.face,
          title: 'Another Face',
          createdAt: DateTime(2026, 1, 13),
          inputImagePath: '/tmp/input3.jpg',
        ),
      ];

      await tester.pumpWidget(_buildTestApp(items: items));
      await tester.pumpAndSettle();

      // Verify 3 AppHistoryTile widgets are rendered.
      expect(find.byType(AppHistoryTile), findsNWidgets(3));

      // Verify titles are shown.
      expect(find.text('Face Processed'), findsOneWidget);
      expect(find.text('Scanned Document'), findsOneWidget);
      expect(find.text('Another Face'), findsOneWidget);
    });

    testWidgets('does not show empty state when items exist', (
      WidgetTester tester,
    ) async {
      final items = [
        HistoryItem(
          id: 'item-1',
          type: ProcessingType.face,
          title: 'Face Processed',
          createdAt: DateTime(2026, 1, 15),
          inputImagePath: '/tmp/input1.jpg',
        ),
      ];

      await tester.pumpWidget(_buildTestApp(items: items));
      await tester.pumpAndSettle();

      // "No images yet" should NOT appear.
      expect(find.text('No images yet'), findsNothing);
    });
  });
}
