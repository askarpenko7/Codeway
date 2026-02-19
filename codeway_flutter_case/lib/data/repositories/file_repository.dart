import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

class FileRepository {
  Future<Directory> getAppDir() async {
    return getApplicationDocumentsDirectory();
  }

  Future<String> copyToAppDir({
    required String sourcePath,
    required String subdir,
    required String filename,
  }) async {
    final appDir = await getAppDir();
    final targetDir = Directory('${appDir.path}/$subdir');
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final source = File(sourcePath);
    final target = File('${targetDir.path}/$filename');
    final copied = await source.copy(target.path);
    return copied.path;
  }

  Future<String> writeBytesToAppDir({
    required Uint8List bytes,
    required String subdir,
    required String filename,
  }) async {
    final appDir = await getAppDir();
    final targetDir = Directory('${appDir.path}/$subdir');
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final target = File('${targetDir.path}/$filename');
    await target.writeAsBytes(bytes, flush: true);
    return target.path;
  }
}

