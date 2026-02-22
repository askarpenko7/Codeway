import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/core/utils/file_paths.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late FileStorageService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('file_storage_test_');

    // Mock path_provider to use our temp directory.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall call) async => tempDir.path,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider_macos'),
          (MethodCall call) async => tempDir.path,
        );

    // Initialize FilePaths so the directory getters work.
    FilePaths.setTestRootPath('${tempDir.path}/imageflow');

    service = FileStorageService();
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider_macos'),
          null,
        );
    await tempDir.delete(recursive: true);
  });

  group('FileStorageService', () {
    test('saveOriginal() copies file to originals directory', () async {
      // Create a source file.
      final sourceFile = File('${tempDir.path}/source.jpg');
      await sourceFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

      // Act
      final savedPath = await service.saveOriginal(sourceFile.path);

      // Assert: file exists at the saved path.
      expect(await File(savedPath).exists(), isTrue);
      // Assert: path is in the originals directory.
      expect(savedPath, contains('originals'));
      // Assert: file content matches.
      final savedBytes = await File(savedPath).readAsBytes();
      expect(savedBytes, equals([1, 2, 3, 4]));
    });

    test('saveProcessed() writes bytes to processed directory', () async {
      final bytes = Uint8List.fromList([10, 20, 30, 40, 50]);

      final savedPath = await service.saveProcessed(bytes, 'output.jpg');

      expect(await File(savedPath).exists(), isTrue);
      expect(savedPath, contains('processed'));
      expect(savedPath, endsWith('output.jpg'));
      final savedBytes = await File(savedPath).readAsBytes();
      expect(savedBytes, equals(bytes));
    });

    test('savePdf() writes bytes to pdfs directory', () async {
      final bytes = Uint8List.fromList([100, 200]);

      final savedPath = await service.savePdf(bytes, 'doc.pdf');

      expect(await File(savedPath).exists(), isTrue);
      expect(savedPath, contains('pdfs'));
      expect(savedPath, endsWith('doc.pdf'));
    });

    test('saveThumbnail() writes bytes to thumbnails directory', () async {
      final bytes = Uint8List.fromList([5, 6, 7]);

      final savedPath = await service.saveThumbnail(bytes, 'thumb.jpg');

      expect(await File(savedPath).exists(), isTrue);
      expect(savedPath, contains('thumbnails'));
      expect(savedPath, endsWith('thumb.jpg'));
    });

    test(
      'deleteFiles() removes existing files and skips non-existent',
      () async {
        // Create two files.
        final file1 = File('${tempDir.path}/file1.txt');
        final file2 = File('${tempDir.path}/file2.txt');
        await file1.writeAsString('content1');
        await file2.writeAsString('content2');

        // Delete file1 and a non-existent file (should not throw).
        await service.deleteFiles([
          file1.path,
          '${tempDir.path}/nonexistent.txt',
        ]);

        expect(await file1.exists(), isFalse);
        // file2 should still exist.
        expect(await file2.exists(), isTrue);
      },
    );
  });
}
