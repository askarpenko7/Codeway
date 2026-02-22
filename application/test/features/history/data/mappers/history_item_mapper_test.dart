import 'package:flutter_test/flutter_test.dart';

import 'package:application/core/utils/file_paths.dart';
import 'package:application/features/history/data/mappers/history_item_mapper.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';

void main() {
  setUp(() {
    FilePaths.setTestRootPath('/fake/docs/imageflow');
  });

  group('HistoryItemMapper', () {
    test('round-trip entity -> model -> entity preserves all fields', () {
      final original = HistoryItem(
        id: 'test-uuid-123',
        type: ProcessingType.face,
        title: 'Face Processed',
        createdAt: DateTime(2026, 1, 15, 10, 30),
        inputImagePath: '/fake/docs/imageflow/originals/input.jpg',
        outputImagePath: '/fake/docs/imageflow/processed/output.jpg',
        thumbnailPath: '/fake/docs/imageflow/thumbnails/thumb.jpg',
        pdfPath: null,
        fileSizeBytes: 204800,
        metadata: {'faceCount': 3, 'quality': 'high'},
      );

      // Entity -> Model
      final model = HistoryItemMapper.toModel(original);

      // Verify model stores relative paths.
      expect(model.id, equals('test-uuid-123'));
      expect(model.type, equals(ProcessingType.face));
      expect(model.title, equals('Face Processed'));
      expect(model.inputImagePath, equals('imageflow/originals/input.jpg'));
      expect(model.outputImagePath, equals('imageflow/processed/output.jpg'));
      expect(model.thumbnailPath, equals('imageflow/thumbnails/thumb.jpg'));
      expect(model.pdfPath, isNull);
      expect(model.fileSizeBytes, equals(204800));
      expect(model.metadataJson, isNotNull);

      // Model -> Entity
      final restored = HistoryItemMapper.toEntity(model);

      // Verify all fields are preserved.
      expect(restored.id, equals(original.id));
      expect(restored.type, equals(original.type));
      expect(restored.title, equals(original.title));
      expect(
        restored.createdAt.millisecondsSinceEpoch,
        equals(original.createdAt.millisecondsSinceEpoch),
      );
      expect(restored.inputImagePath, equals(original.inputImagePath));
      expect(restored.outputImagePath, equals(original.outputImagePath));
      expect(restored.thumbnailPath, equals(original.thumbnailPath));
      expect(restored.pdfPath, isNull);
      expect(restored.fileSizeBytes, equals(original.fileSizeBytes));
      expect(restored.metadata, equals(original.metadata));
    });

    test('round-trip preserves document type with PDF path', () {
      final original = HistoryItem(
        id: 'doc-uuid-456',
        type: ProcessingType.document,
        title: 'Scanned Document',
        createdAt: DateTime(2026, 2, 20, 14, 0),
        inputImagePath: '/fake/docs/imageflow/originals/doc.jpg',
        outputImagePath: '/fake/docs/imageflow/processed/doc_out.jpg',
        thumbnailPath: '/fake/docs/imageflow/thumbnails/doc_thumb.jpg',
        pdfPath: '/fake/docs/imageflow/pdfs/doc.pdf',
        fileSizeBytes: 512000,
        metadata: {'textLength': 1240, 'pageCount': 1},
      );

      final model = HistoryItemMapper.toModel(original);
      final restored = HistoryItemMapper.toEntity(model);

      expect(restored.id, equals(original.id));
      expect(restored.type, equals(ProcessingType.document));
      expect(restored.pdfPath, equals(original.pdfPath));
      expect(restored.metadata!['textLength'], equals(1240));
      expect(restored.metadata!['pageCount'], equals(1));
    });

    test('round-trip handles null optional fields', () {
      final original = HistoryItem(
        id: 'minimal-item',
        type: ProcessingType.face,
        title: 'Minimal',
        createdAt: DateTime(2026, 1, 1),
        inputImagePath: '/fake/docs/imageflow/originals/min.jpg',
      );

      final model = HistoryItemMapper.toModel(original);
      final restored = HistoryItemMapper.toEntity(model);

      expect(restored.outputImagePath, isNull);
      expect(restored.thumbnailPath, isNull);
      expect(restored.pdfPath, isNull);
      expect(restored.fileSizeBytes, isNull);
      expect(restored.metadata, isNull);
    });
  });
}
