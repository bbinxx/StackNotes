import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pdf_item.dart';
import '../services/hive_service.dart';
import '../services/storage_service.dart';
import 'package:uuid/uuid.dart';

final pdfProvider = StateNotifierProvider<PdfNotifier, List<PdfItem>>((ref) {
  final hiveService = ref.watch(hiveServiceProvider);
  final storageService = ref.watch(storageServiceProvider);
  return PdfNotifier(hiveService, storageService);
});

class PdfNotifier extends StateNotifier<List<PdfItem>> {
  final HiveService _hiveService;
  final StorageService _storageService;
  final Uuid _uuid = const Uuid();

  PdfNotifier(this._hiveService, this._storageService) : super([]) {
    _loadPdfs();
  }

  void _loadPdfs() {
    state = _hiveService.getPdfs()..sort((a, b) => b.importedAt.compareTo(a.importedAt));
  }

  Future<PdfItem?> addPdf({
    required String title,
    required String sourcePath,
    String? groupId,
  }) async {
    // 1. Calculate Hash to prevent duplicates
    final hash = await _storageService.calculateFileHash(sourcePath);
    final existingPdf = _hiveService.getPdfByHash(hash);
    if (existingPdf != null) {
      return null; // File already exists
    }

    // 2. Copy file to App Storage
    final newId = _uuid.v4();
    final localPath = await _storageService.copyFileToAppStorage(sourcePath, newId);

    // 3. Create Model
    final newPdf = PdfItem(
      id: newId,
      title: title,
      localPath: localPath,
      groupId: groupId,
      importedAt: DateTime.now(),
      fileHash: hash,
    );

    // 4. Save to DB
    await _hiveService.savePdf(newPdf);
    state = [newPdf, ...state];
    return newPdf;
  }

  Future<void> updatePdf(PdfItem pdf) async {
    await _hiveService.savePdf(pdf);
    state = state.map((p) => p.id == pdf.id ? pdf : p).toList();
  }

  Future<void> deletePdf(PdfItem pdf) async {
    await _storageService.deleteFile(pdf.localPath);
    await _hiveService.deletePdf(pdf.id);
    state = state.where((p) => p.id != pdf.id).toList();
  }
  
  List<PdfItem> getRecentPdfs({int limit = 5}) {
    // Assuming sorted by importedAt for now, can also track 'lastOpenedAt' later.
    return state.take(limit).toList();
  }

  List<PdfItem> getPdfsByGroup(String? groupId) {
    return state.where((p) => p.groupId == groupId).toList();
  }
}
