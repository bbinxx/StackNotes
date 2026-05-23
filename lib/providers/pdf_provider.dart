import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pdf_item.dart';
import '../services/hive_service.dart';
import '../services/storage_service.dart';
import 'package:uuid/uuid.dart';

// ─── Main PDF list provider ─────────────────────────────────────────────────

final pdfProvider = StateNotifierProvider<PdfNotifier, List<PdfItem>>((ref) {
  final hiveService = ref.watch(hiveServiceProvider);
  final storageService = ref.watch(storageServiceProvider);
  return PdfNotifier(hiveService, storageService);
});

// ─── Derived providers ───────────────────────────────────────────────────────

/// Inbox: PDFs with no group assigned
final inboxPdfProvider = Provider<List<PdfItem>>((ref) {
  return ref.watch(pdfProvider).where((p) => p.groupId == null).toList();
});

/// Recent: PDFs sorted by lastOpenedAt
final recentPdfProvider = Provider<List<PdfItem>>((ref) {
  final all = ref.watch(pdfProvider);
  return (all.where((p) => p.lastOpenedAt != null).toList()
        ..sort((a, b) => b.lastOpenedAt!.compareTo(a.lastOpenedAt!)))
      .take(20)
      .toList();
});

/// All unique tags across all PDFs (including page-level tags)
final allTagsProvider = Provider<List<String>>((ref) {
  final all = ref.watch(pdfProvider);
  final tags = <String>{};
  for (final pdf in all) {
    tags.addAll(pdf.tags);
    tags.addAll(pdf.pageTags.values);
  }
  return tags.toList()..sort();
});

/// Selected tag filter (null = no filter)
final selectedTagProvider = StateProvider<String?>((ref) => null);

/// PDFs filtered by selected tag
final tagFilteredPdfProvider = Provider<List<PdfItem>>((ref) {
  final tag = ref.watch(selectedTagProvider);
  if (tag == null) return ref.watch(pdfProvider);
  return ref.watch(pdfProvider).where((p) => p.tags.contains(tag)).toList();
});

// ─── Notifier ────────────────────────────────────────────────────────────────

class PdfNotifier extends StateNotifier<List<PdfItem>> {
  final HiveService _hiveService;
  final StorageService _storageService;
  final Uuid _uuid = const Uuid();

  PdfNotifier(this._hiveService, this._storageService) : super([]) {
    _loadPdfs();
  }

  void _loadPdfs() {
    state = _hiveService.getPdfs()
      ..sort((a, b) => b.importedAt.compareTo(a.importedAt));
  }

  /// Public reload — used after cascade group delete to sync inbox.
  Future<void> reloadFromStorage() async {
    _loadPdfs();
  }

  Future<PdfItem?> addPdf({
    required String title,
    required String sourcePath,
    String? groupId,
  }) async {
    // 1. Hash to detect duplicates
    final hash = await _storageService.calculateFileHash(sourcePath);
    if (hash.isNotEmpty) {
      final existingPdf = _hiveService.getPdfByHash(hash);
      if (existingPdf != null) return null; // duplicate
    }

    // 2. Copy to app storage in background isolate
    final newId = _uuid.v4();
    final localPath =
        await _storageService.copyFileToAppStorage(sourcePath, newId);

    // 3. Create model
    final newPdf = PdfItem(
      id: newId,
      title: title,
      localPath: localPath,
      groupId: groupId,
      importedAt: DateTime.now(),
      fileHash: hash,
    );

    // 4. Persist
    await _hiveService.savePdf(newPdf);
    state = [newPdf, ...state];
    return newPdf;
  }

  Future<void> updatePdf(PdfItem pdf) async {
    await _hiveService.savePdf(pdf);
    state = state.map((p) => p.id == pdf.id ? pdf : p).toList();
  }

  /// Called when user opens a PDF — updates lastOpenedAt for Recent tracking.
  Future<void> markOpened(PdfItem pdf) async {
    final updated = pdf.copyWith(lastOpenedAt: DateTime.now());
    await _hiveService.savePdf(updated);
    state = state.map((p) => p.id == updated.id ? updated : p).toList();
  }

  Future<void> deletePdf(PdfItem pdf) async {
    await _storageService.deleteFile(pdf.localPath);
    await _hiveService.deletePdf(pdf.id);
    state = state.where((p) => p.id != pdf.id).toList();
  }

  /// Move PDF to a different group (or inbox if groupId = null).
  Future<void> movePdfToGroup(PdfItem pdf, String? newGroupId) async {
    final updated = newGroupId == null
        ? pdf.copyWith(clearGroupId: true)
        : pdf.copyWith(groupId: newGroupId);
    await updatePdf(updated);
  }

  List<PdfItem> getPdfsByGroup(String? groupId) {
    return state.where((p) => p.groupId == groupId).toList();
  }

  List<PdfItem> getPdfsByTag(String tag) {
    return state.where((p) => p.tags.contains(tag)).toList();
  }

  List<PdfItem> getRecentPdfs({int limit = 20}) {
    return (state.where((p) => p.lastOpenedAt != null).toList()
          ..sort((a, b) => b.lastOpenedAt!.compareTo(a.lastOpenedAt!)))
        .take(limit)
        .toList();
  }
}
