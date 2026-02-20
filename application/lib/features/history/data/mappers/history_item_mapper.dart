import 'dart:convert';

import 'package:application/features/history/data/models/history_item_model.dart';
import 'package:application/features/history/domain/entities/history_item.dart';

/// Bidirectional mapper between [HistoryItem] (domain entity) and
/// [HistoryItemModel] (Hive data model).
///
/// All methods are static so the mapper can be used without instantiation.
abstract final class HistoryItemMapper {
  /// Converts a domain [HistoryItem] entity into a Hive-compatible
  /// [HistoryItemModel].
  ///
  /// The [metadata] map is JSON-encoded for flat storage in Hive.
  static HistoryItemModel toModel(HistoryItem entity) {
    return HistoryItemModel(
      id: entity.id,
      type: entity.type,
      title: entity.title,
      createdAt: entity.createdAt,
      inputImagePath: entity.inputImagePath,
      outputImagePath: entity.outputImagePath,
      thumbnailPath: entity.thumbnailPath,
      pdfPath: entity.pdfPath,
      fileSizeBytes: entity.fileSizeBytes,
      metadataJson:
          entity.metadata != null ? jsonEncode(entity.metadata) : null,
    );
  }

  /// Converts a Hive [HistoryItemModel] back into a domain [HistoryItem]
  /// entity.
  ///
  /// The JSON-encoded metadata string is decoded into a `Map<String, dynamic>`.
  static HistoryItem toEntity(HistoryItemModel model) {
    return HistoryItem(
      id: model.id,
      type: model.type,
      title: model.title,
      createdAt: model.createdAt,
      inputImagePath: model.inputImagePath,
      outputImagePath: model.outputImagePath,
      thumbnailPath: model.thumbnailPath,
      pdfPath: model.pdfPath,
      fileSizeBytes: model.fileSizeBytes,
      metadata: model.metadataJson != null
          ? (jsonDecode(model.metadataJson!) as Map<String, dynamic>)
          : null,
    );
  }
}
