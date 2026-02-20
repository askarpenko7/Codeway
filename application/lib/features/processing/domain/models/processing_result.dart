import 'package:application/features/history/domain/enums/processing_type.dart';

/// The outcome of a completed processing pipeline.
///
/// Contains all file paths produced during processing, plus arbitrary
/// metadata (e.g. face count, recognised text length). This object is
/// created at the end of either the face or document pipeline and is
/// used to persist a [HistoryItem] record.
class ProcessingResult {
  /// Creates a [ProcessingResult].
  ///
  /// [type] indicates which pipeline produced this result.
  /// [inputPath] is the absolute path to the original image.
  /// [outputPath] is the absolute path to the primary output file
  /// (composite image for face, corrected image for document).
  const ProcessingResult({
    required this.type,
    required this.inputPath,
    required this.outputPath,
    this.thumbnailPath,
    this.pdfPath,
    this.metadata = const {},
  });

  /// The processing pipeline that produced this result.
  final ProcessingType type;

  /// Absolute path to the original input image.
  final String inputPath;

  /// Absolute path to the primary output file.
  final String outputPath;

  /// Absolute path to a down-scaled thumbnail, or `null` if not generated.
  final String? thumbnailPath;

  /// Absolute path to the generated PDF (document pipeline only),
  /// or `null` if not applicable.
  final String? pdfPath;

  /// Arbitrary key-value metadata produced during processing.
  ///
  /// Examples: `{'faceCount': 3}`, `{'textLength': 1240, 'pageCount': 1}`.
  final Map<String, dynamic> metadata;

  @override
  String toString() =>
      'ProcessingResult(type: $type, inputPath: $inputPath, outputPath: $outputPath)';
}
