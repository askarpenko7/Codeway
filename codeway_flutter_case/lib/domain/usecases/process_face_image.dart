import '../../data/models/processing_record.dart';
import '../../data/repositories/history_repository.dart';
import '../../data/services/image_processing_service.dart';
import '../enums/processing_type.dart';

class ProcessFaceImage {
  ProcessFaceImage({
    required this.imageProcessingService,
    required this.historyRepository,
  });

  final ImageProcessingService imageProcessingService;
  final HistoryRepository historyRepository;

  Future<ProcessingRecord> call(String originalPath) async {
    final savedOriginalPath = await imageProcessingService.persistJpg(
      originalPath,
      prefix: 'original',
    );
    final savedResultPath = await imageProcessingService.persistJpg(
      originalPath,
      prefix: 'face_result',
    );

    final record = ProcessingRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ProcessingType.face,
      createdAt: DateTime.now(),
      originalPath: savedOriginalPath,
      resultPath: savedResultPath,
    );

    await historyRepository.add(record);
    return record;
  }
}

