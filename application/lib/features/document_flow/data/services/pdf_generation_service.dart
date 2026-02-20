import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:uuid/uuid.dart';

import 'package:application/core/services/file_storage_service.dart';

/// Service that generates a single-page PDF containing a processed document
/// image.
///
/// Uses the `pdf` package to build the document in memory and then saves
/// the resulting bytes to the pdfs directory via [FileStorageService].
class PdfGenerationService {
  /// Creates a [PdfGenerationService].
  ///
  /// Requires a [FileStorageService] for writing the generated PDF to disk.
  PdfGenerationService({
    required FileStorageService fileStorageService,
  }) : _fileStorageService = fileStorageService;

  final FileStorageService _fileStorageService;

  /// Shared UUID generator for unique file names.
  static const _uuid = Uuid();

  /// Generates a single-page PDF containing [processedImageBytes] and saves
  /// it to the pdfs directory.
  ///
  /// [processedImageBytes] is the JPEG-encoded bytes of the enhanced document
  /// image. [title] is used as the PDF document title metadata.
  ///
  /// Returns the absolute path to the saved PDF file.
  Future<String> generatePdf(
    Uint8List processedImageBytes,
    String title,
  ) async {
    final pdf = pw.Document(
      title: title,
      creator: 'ImageFlow',
    );

    final image = pw.MemoryImage(processedImageBytes);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Image(image, fit: pw.BoxFit.contain),
          );
        },
      ),
    );

    final pdfBytes = await pdf.save();
    final fileName = '${_uuid.v4()}.pdf';

    return _fileStorageService.savePdf(
      Uint8List.fromList(pdfBytes),
      fileName,
    );
  }
}
