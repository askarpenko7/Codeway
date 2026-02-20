import 'package:application/features/history/domain/enums/processing_type.dart';

/// Domain entity representing a single processing-history record.
///
/// This is a plain Dart class with no framework dependencies.
/// It uses a [const] constructor and provides a [copyWith] method
/// for immutable updates.
class HistoryItem {
  /// Creates a [HistoryItem].
  ///
  /// [id] must be a UUID string. [type] indicates whether the item
  /// went through the face or document pipeline. [inputImagePath]
  /// is the absolute path to the original image on disk.
  const HistoryItem({
    required this.id,
    required this.type,
    required this.title,
    required this.createdAt,
    required this.inputImagePath,
    this.outputImagePath,
    this.thumbnailPath,
    this.pdfPath,
    this.fileSizeBytes,
    this.metadata,
  });

  /// Unique identifier (UUID v4).
  final String id;

  /// The processing pipeline that was applied.
  final ProcessingType type;

  /// Human-readable title (e.g. "Face Processed", "Document Scan").
  final String title;

  /// Timestamp when this item was created.
  final DateTime createdAt;

  /// Absolute path to the original input image.
  final String inputImagePath;

  /// Absolute path to the processed output image (face composite or
  /// corrected document). Null if processing has not completed.
  final String? outputImagePath;

  /// Absolute path to a down-scaled thumbnail used in list views.
  final String? thumbnailPath;

  /// Absolute path to the generated PDF (document flow only).
  final String? pdfPath;

  /// Size of the primary output file in bytes.
  final int? fileSizeBytes;

  /// Arbitrary key-value metadata (e.g. face count, recognized text length).
  final Map<String, dynamic>? metadata;

  /// Returns a copy of this item with the given fields replaced.
  HistoryItem copyWith({
    String? id,
    ProcessingType? type,
    String? title,
    DateTime? createdAt,
    String? inputImagePath,
    String? outputImagePath,
    String? thumbnailPath,
    String? pdfPath,
    int? fileSizeBytes,
    Map<String, dynamic>? metadata,
  }) {
    return HistoryItem(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      inputImagePath: inputImagePath ?? this.inputImagePath,
      outputImagePath: outputImagePath ?? this.outputImagePath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      pdfPath: pdfPath ?? this.pdfPath,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HistoryItem && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'HistoryItem(id: $id, type: $type, title: $title)';
}
