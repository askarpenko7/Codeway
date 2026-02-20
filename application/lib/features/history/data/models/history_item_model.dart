import 'package:hive/hive.dart';

import 'package:application/features/history/domain/enums/processing_type.dart';

/// Hive-compatible data model for persisting history items.
///
/// Annotated with `@HiveType` for documentation clarity, but the
/// [TypeAdapter] is hand-coded below -- no `build_runner` needed.
@HiveType(typeId: 0)
class HistoryItemModel {
  /// Creates a [HistoryItemModel].
  HistoryItemModel({
    required this.id,
    required this.type,
    required this.title,
    required this.createdAt,
    required this.inputImagePath,
    this.outputImagePath,
    this.thumbnailPath,
    this.pdfPath,
    this.fileSizeBytes,
    this.metadataJson,
  });

  /// Unique identifier (UUID v4).
  @HiveField(0)
  final String id;

  /// The processing pipeline that was applied.
  @HiveField(1)
  final ProcessingType type;

  /// Human-readable title.
  @HiveField(2)
  final String title;

  /// Timestamp when this item was created.
  @HiveField(3)
  final DateTime createdAt;

  /// Absolute path to the original input image.
  @HiveField(4)
  final String inputImagePath;

  /// Absolute path to the processed output image.
  @HiveField(5)
  final String? outputImagePath;

  /// Absolute path to the thumbnail.
  @HiveField(6)
  final String? thumbnailPath;

  /// Absolute path to the generated PDF.
  @HiveField(7)
  final String? pdfPath;

  /// Size of the primary output file in bytes.
  @HiveField(8)
  final int? fileSizeBytes;

  /// JSON-encoded metadata string.
  ///
  /// Stored as a plain [String] because Hive does not natively support
  /// `Map<String, dynamic>` with arbitrary value types. Decoded to a
  /// `Map` via the mapper layer.
  @HiveField(9)
  final String? metadataJson;
}

// ---------------------------------------------------------------------------
// Hand-coded Hive TypeAdapters
// ---------------------------------------------------------------------------

/// Hand-coded [TypeAdapter] for [ProcessingType].
///
/// Registered as **typeId 1**.
class ProcessingTypeAdapter extends TypeAdapter<ProcessingType> {
  @override
  final int typeId = 1;

  @override
  ProcessingType read(BinaryReader reader) {
    final index = reader.readByte();
    return ProcessingType.values[index];
  }

  @override
  void write(BinaryWriter writer, ProcessingType obj) {
    writer.writeByte(obj.index);
  }
}

/// Hand-coded [TypeAdapter] for [HistoryItemModel].
///
/// Registered as **typeId 0**. Each field is read/written in the same
/// fixed order matching the `@HiveField` indices above.
class HistoryItemModelAdapter extends TypeAdapter<HistoryItemModel> {
  @override
  final int typeId = 0;

  @override
  HistoryItemModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (var i = 0; i < numOfFields; i++) {
      final key = reader.readByte();
      final value = reader.read();
      fields[key] = value;
    }
    return HistoryItemModel(
      id: fields[0] as String,
      type: fields[1] as ProcessingType,
      title: fields[2] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(fields[3] as int),
      inputImagePath: fields[4] as String,
      outputImagePath: fields[5] as String?,
      thumbnailPath: fields[6] as String?,
      pdfPath: fields[7] as String?,
      fileSizeBytes: fields[8] as int?,
      metadataJson: fields[9] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, HistoryItemModel obj) {
    writer
      ..writeByte(10) // number of fields
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.type)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.createdAt.millisecondsSinceEpoch)
      ..writeByte(4)
      ..write(obj.inputImagePath)
      ..writeByte(5)
      ..write(obj.outputImagePath)
      ..writeByte(6)
      ..write(obj.thumbnailPath)
      ..writeByte(7)
      ..write(obj.pdfPath)
      ..writeByte(8)
      ..write(obj.fileSizeBytes)
      ..writeByte(9)
      ..write(obj.metadataJson);
  }
}
