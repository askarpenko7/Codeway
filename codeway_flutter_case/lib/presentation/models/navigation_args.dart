import '../../data/models/processing_record.dart';

class ProcessingArgs {
  const ProcessingArgs({required this.imagePath});
  final String imagePath;
}

class ResultArgs {
  const ResultArgs({required this.record});
  final ProcessingRecord record;
}

class HistoryDetailArgs {
  const HistoryDetailArgs({required this.hiveKey, required this.record});
  final dynamic hiveKey;
  final ProcessingRecord record;
}

