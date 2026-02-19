import 'dart:typed_data';

import '../repositories/file_repository.dart';

class ImageProcessingService {
  ImageProcessingService({required this.fileRepository});

  final FileRepository fileRepository;

  Future<String> persistJpg(String sourcePath, {required String prefix}) async {
    final filename = '${prefix}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    return fileRepository.copyToAppDir(
      sourcePath: sourcePath,
      subdir: 'images',
      filename: filename,
    );
  }

  Future<String> persistPdfBytes(Uint8List bytes, {required String prefix}) async {
    final filename = '${prefix}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    return fileRepository.writeBytesToAppDir(
      bytes: bytes,
      subdir: 'pdfs',
      filename: filename,
    );
  }
}

