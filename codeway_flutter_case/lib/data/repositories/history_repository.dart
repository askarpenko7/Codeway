import 'package:hive/hive.dart';

import '../models/processing_record.dart';

class HistoryRepository {
  static const boxName = 'processing_records';

  Box<ProcessingRecord>? get _boxOrNull {
    if (!Hive.isBoxOpen(boxName)) return null;
    return Hive.box<ProcessingRecord>(boxName);
  }

  List<MapEntry<dynamic, ProcessingRecord>> getAllEntries() {
    final box = _boxOrNull;
    if (box == null) return const [];
    return box.toMap().entries.toList().reversed.toList();
  }

  Future<void> add(ProcessingRecord record) async {
    final box = _boxOrNull;
    if (box == null) {
      throw StateError('Hive box "$boxName" is not open');
    }
    await box.add(record);
  }

  Future<void> delete(dynamic key) async {
    final box = _boxOrNull;
    if (box == null) return;
    await box.delete(key);
  }

  ProcessingRecord? getByKey(dynamic key) {
    final box = _boxOrNull;
    if (box == null) return null;
    return box.get(key);
  }
}

