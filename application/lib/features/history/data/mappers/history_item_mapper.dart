import 'dart:convert';

import 'package:application/core/utils/file_paths.dart';
import 'package:application/features/history/data/models/history_item_model.dart';
import 'package:application/features/history/domain/entities/history_item.dart';

/// Bidirectional mapper between [HistoryItem] (domain entity) and
/// [HistoryItemModel] (Hive data model).
///
/// All methods are static so the mapper can be used without instantiation.
///
/// **Path handling:** Domain entities use absolute file paths (needed by
/// widgets and platform APIs). Hive models store paths relative to the
/// application documents directory. This avoids stale paths when iOS
/// rotates the sandbox container UUID between app launches.
///
/// [FilePaths.init] must have been called before any mapper method is used
/// (this is done in `main.dart`).
abstract final class HistoryItemMapper {
  /// Converts a domain [HistoryItem] entity into a Hive-compatible
  /// [HistoryItemModel].
  ///
  /// Absolute file paths are converted to relative paths for safe persistence.
  /// The [metadata] map is JSON-encoded for flat storage in Hive.
  static HistoryItemModel toModel(HistoryItem entity) {
    return HistoryItemModel(
      id: entity.id,
      type: entity.type,
      title: entity.title,
      createdAt: entity.createdAt,
      inputImagePath: FilePaths.toRelative(entity.inputImagePath),
      outputImagePath: _optionalToRelative(entity.outputImagePath),
      thumbnailPath: _optionalToRelative(entity.thumbnailPath),
      pdfPath: _optionalToRelative(entity.pdfPath),
      fileSizeBytes: entity.fileSizeBytes,
      metadataJson: entity.metadata != null
          ? jsonEncode(entity.metadata)
          : null,
    );
  }

  /// Converts a Hive [HistoryItemModel] back into a domain [HistoryItem]
  /// entity.
  ///
  /// Stored relative (or legacy absolute) paths are resolved to absolute
  /// paths using the current application documents directory.
  /// The JSON-encoded metadata string is decoded into a `Map<String, dynamic>`.
  static HistoryItem toEntity(HistoryItemModel model) {
    return HistoryItem(
      id: model.id,
      type: model.type,
      title: model.title,
      createdAt: model.createdAt,
      inputImagePath: FilePaths.toAbsolute(model.inputImagePath),
      outputImagePath: _optionalToAbsolute(model.outputImagePath),
      thumbnailPath: _optionalToAbsolute(model.thumbnailPath),
      pdfPath: _optionalToAbsolute(model.pdfPath),
      fileSizeBytes: model.fileSizeBytes,
      metadata: model.metadataJson != null
          ? (jsonDecode(model.metadataJson!) as Map<String, dynamic>)
          : null,
    );
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  static String? _optionalToRelative(String? path) {
    if (path == null) return null;
    return FilePaths.toRelative(path);
  }

  static String? _optionalToAbsolute(String? path) {
    if (path == null) return null;
    return FilePaths.toAbsolute(path);
  }
}
