import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

class PdfService {
  Future<Uint8List> generateSinglePagePdfFromImage(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    final doc = pw.Document();
    final image = pw.MemoryImage(bytes);

    doc.addPage(
      pw.Page(
        build: (_) {
          return pw.Center(
            child: pw.Image(
              image,
              fit: pw.BoxFit.contain,
            ),
          );
        },
      ),
    );

    return doc.save();
  }
}

