import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

class StorageService {
  Future<String> getAppStorageDir() async {
    Directory directory;
    if (Platform.isAndroid) {
      directory = (await getExternalStorageDirectory()) ?? await getApplicationDocumentsDirectory();
    } else {
      directory = await getApplicationDocumentsDirectory();
    }
    
    final pdfDir = Directory(p.join(directory.path, 'pdfs'));
    if (!await pdfDir.exists()) {
      await pdfDir.create(recursive: true);
    }
    return pdfDir.path;
  }

  Future<String> copyFileToAppStorage(String sourcePath, String newFileName) async {
    final appStorageDir = await getAppStorageDir();
    final extension = p.extension(sourcePath);
    final fileName = '$newFileName$extension';
    final destinationPath = p.join(appStorageDir, fileName);
    
    final file = File(sourcePath);
    await file.copy(destinationPath);
    return destinationPath;
  }

  Future<void> deleteFile(String localPath) async {
    final file = File(localPath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<String> calculateFileHash(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return '';
    
    // For very large files, stream reading is better, 
    // but for PDFs a direct hash calculation works well enough.
    // In a highly optimized version, run this in an Isolate.
    final bytes = await file.readAsBytes();
    final digest = md5.convert(bytes);
    return digest.toString();
  }
}
