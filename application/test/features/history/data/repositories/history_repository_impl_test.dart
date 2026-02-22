import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';

import 'package:application/features/history/data/mappers/history_item_mapper.dart';
import 'package:application/features/history/data/models/history_item_model.dart';
import 'package:application/features/history/data/repositories/history_repository_impl.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/core/utils/file_paths.dart';

// ---------------------------------------------------------------------------
// Mocks
// ---------------------------------------------------------------------------

class _MockBox extends Mock implements Box<HistoryItemModel> {}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

void _initFakeFilePaths() {
  FilePaths.setTestRootPath('/fake/docs/imageflow');
}

HistoryItem _makeItem({
  required String id,
  required DateTime createdAt,
  ProcessingType type = ProcessingType.face,
  String title = 'Test Item',
}) {
  return HistoryItem(
    id: id,
    type: type,
    title: title,
    createdAt: createdAt,
    inputImagePath: '/fake/docs/imageflow/originals/$id.jpg',
    outputImagePath: '/fake/docs/imageflow/processed/$id.jpg',
    thumbnailPath: '/fake/docs/imageflow/thumbnails/${id}_thumb.jpg',
  );
}

HistoryItemModel _modelFromItem(HistoryItem item) {
  return HistoryItemMapper.toModel(item);
}

HistoryItemModel _dummyModel() {
  return HistoryItemModel(
    id: 'dummy',
    type: ProcessingType.face,
    title: 'Dummy',
    createdAt: DateTime(2026),
    inputImagePath: 'imageflow/originals/dummy.jpg',
  );
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  late _MockBox mockBox;
  late HistoryRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(_dummyModel());
  });

  setUp(() {
    _initFakeFilePaths();
    mockBox = _MockBox();
    repository = HistoryRepositoryImpl(mockBox);
  });

  group('HistoryRepositoryImpl', () {
    // -----------------------------------------------------------------------
    // save
    // -----------------------------------------------------------------------
    test('save() puts a model into the box keyed by item id', () async {
      final item = _makeItem(id: 'abc-123', createdAt: DateTime(2026, 1, 15));

      when(
        () => mockBox.put(any(), any<HistoryItemModel>()),
      ).thenAnswer((_) async {});

      await repository.save(item);

      final captured = verify(
        () => mockBox.put(captureAny(), captureAny<HistoryItemModel>()),
      ).captured;

      expect(captured[0], equals('abc-123'));
      final savedModel = captured[1] as HistoryItemModel;
      expect(savedModel.id, equals('abc-123'));
      expect(savedModel.type, equals(ProcessingType.face));
      expect(savedModel.title, equals('Test Item'));
    });

    // -----------------------------------------------------------------------
    // getAll (sorted by date, newest first)
    // -----------------------------------------------------------------------
    test('getAll() returns items sorted by createdAt descending', () async {
      final item1 = _makeItem(id: '1', createdAt: DateTime(2026, 1, 1));
      final item2 = _makeItem(id: '2', createdAt: DateTime(2026, 3, 1));
      final item3 = _makeItem(id: '3', createdAt: DateTime(2026, 2, 1));

      when(() => mockBox.values).thenReturn([
        _modelFromItem(item1),
        _modelFromItem(item2),
        _modelFromItem(item3),
      ]);

      final results = await repository.getAll();

      expect(results.length, equals(3));
      // Newest first: item2 (March), item3 (Feb), item1 (Jan).
      expect(results[0].id, equals('2'));
      expect(results[1].id, equals('3'));
      expect(results[2].id, equals('1'));
    });

    // -----------------------------------------------------------------------
    // getById
    // -----------------------------------------------------------------------
    test('getById() returns the item when it exists', () async {
      final item = _makeItem(id: 'xyz', createdAt: DateTime(2026, 6, 1));

      when(() => mockBox.get('xyz')).thenReturn(_modelFromItem(item));

      final result = await repository.getById('xyz');

      expect(result, isNotNull);
      expect(result!.id, equals('xyz'));
      expect(result.title, equals('Test Item'));
    });

    test('getById() returns null when item does not exist', () async {
      when(() => mockBox.get('nonexistent')).thenReturn(null);

      final result = await repository.getById('nonexistent');

      expect(result, isNull);
    });

    // -----------------------------------------------------------------------
    // delete
    // -----------------------------------------------------------------------
    test('delete() removes the item from the box by id', () async {
      when(() => mockBox.delete(any())).thenAnswer((_) async {});

      await repository.delete('abc-123');

      verify(() => mockBox.delete('abc-123')).called(1);
    });

    // -----------------------------------------------------------------------
    // getAll empty
    // -----------------------------------------------------------------------
    test('getAll() returns empty list when box is empty', () async {
      when(() => mockBox.values).thenReturn([]);

      final results = await repository.getAll();

      expect(results, isEmpty);
    });
  });
}
