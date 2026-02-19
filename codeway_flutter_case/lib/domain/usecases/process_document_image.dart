import '../../data/models/processing_record.dart';
import '../../data/repositories/history_repository.dart';
import '../../data/services/image_processing_service.dart';
import '../../data/services/pdf_service.dart';
import '../enums/processing_type.dart';

class ProcessDocumentImage {
  ProcessDocumentImage({
    required this.pdfService,
    required this.imageProcessingService,
    required this.historyRepository,
  });

  final PdfService pdfService;
  final ImageProcessingService imageProcessingService;
  final HistoryRepository historyRepository;

  Future<ProcessingRecord> call(String originalPath) async {
    final savedOriginalPath = await imageProcessingService.persistJpg(
      originalPath,
      prefix: 'original',
    );

    final pdfBytes = await pdfService.generateSinglePagePdfFromImage(originalPath);
    final pdfPath = await imageProcessingService.persistPdfBytes(
      pdfBytes,
      prefix: 'document_result',
    );

    final record = ProcessingRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ProcessingType.document,
      createdAt: DateTime.now(),
      originalPath: savedOriginalPath,
      resultPath: savedOriginalPath,
      pdfPath: pdfPath,
    );

    await historyRepository.add(record);
    return record;
  }
}

