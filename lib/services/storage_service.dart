import 'dart:io';
import 'dart:isolate';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';

import '../services/hive_service.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(ref.read(hiveServiceProvider));
});

class StorageService {
  final HiveService _hiveService;

  StorageService(this._hiveService);

  Future<String> getAppStorageDir() async {
    final customDir = _hiveService.getSetting('library_dir') as String?;
    if (customDir != null && customDir.isNotEmpty) {
      final dir = Directory(customDir);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir.path;
    }

    Directory directory;
    if (Platform.isAndroid) {
      directory = (await getExternalStorageDirectory()) ??
          await getApplicationDocumentsDirectory();
    } else {
      directory = await getApplicationDocumentsDirectory();
    }

    final pdfDir = Directory(p.join(directory.path, 'stack_notes_pdfs'));
    if (!await pdfDir.exists()) {
      await pdfDir.create(recursive: true);
    }
    return pdfDir.path;
  }

  /// Copies file into app storage in a background isolate (non-blocking).
  Future<String> copyFileToAppStorage(
      String sourcePath, String newFileName) async {
    final appStorageDir = await getAppStorageDir();
    final extension = p.extension(sourcePath);
    final fileName = '$newFileName$extension';
    final destinationPath = p.join(appStorageDir, fileName);

    // Use isolate for large file copying
    await Isolate.run(() async {
      final file = File(sourcePath);
      await file.copy(destinationPath);
    });

    return destinationPath;
  }

  Future<void> deleteFile(String localPath) async {
    final file = File(localPath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Compute MD5 hash in a background isolate.
  Future<String> calculateFileHash(String filePath) async {
    final hash = await Isolate.run(() async {
      final file = File(filePath);
      if (!await file.exists()) return '';
      final bytes = await file.readAsBytes();
      return md5.convert(bytes).toString();
    });
    return hash;
  }

  /// Get file size in bytes.
  Future<int> getFileSize(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return 0;
    return await file.length();
  }
}
