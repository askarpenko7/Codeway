import 'package:hive/hive.dart';

import '../../domain/enums/processing_type.dart';

class ProcessingRecord {
  ProcessingRecord({
    required this.id,
    required this.type,
    required this.createdAt,
    required this.originalPath,
    required this.resultPath,
    this.pdfPath,
  });

  final String id;
  final ProcessingType type;
  final DateTime createdAt;
  final String originalPath;
  final String resultPath;
  final String? pdfPath;
}

class ProcessingRecordAdapter extends TypeAdapter<ProcessingRecord> {
  @override
  int get typeId => 0;

  @override
  ProcessingRecord read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (var i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }

    return ProcessingRecord(
      id: fields[0] as String,
      type: ProcessingType.values[fields[1] as int],
      createdAt: fields[2] as DateTime,
      originalPath: fields[3] as String,
      resultPath: fields[4] as String,
      pdfPath: fields[5] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, ProcessingRecord obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.type.index)
      ..writeByte(2)
      ..write(obj.createdAt)
      ..writeByte(3)
      ..write(obj.originalPath)
      ..writeByte(4)
      ..write(obj.resultPath)
      ..writeByte(5)
      ..write(obj.pdfPath);
  }
}

