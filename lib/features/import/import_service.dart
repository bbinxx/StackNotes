import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../../providers/pdf_provider.dart';
import '../../theme/app_theme.dart';

// Only import receive_sharing_intent on mobile platforms
import 'package:receive_sharing_intent/receive_sharing_intent.dart'
    if (dart.library.io) 'sharing_intent_stub.dart';

final importServiceProvider = Provider<ImportService>((ref) {
  return ImportService(ref);
});

class ImportService {
  final Ref _ref;

  ImportService(this._ref);

  /// Initialize share intent listener — only active on Android/iOS.
  Future<void> initSharingIntent(BuildContext context) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      ReceiveSharingIntent.instance
          .getMediaStream()
          .listen((List<SharedMediaFile> value) {
        if (context.mounted) _handleSharedFiles(context, value);
      }, onError: (err) {
        debugPrint('Share intent stream error: $err');
      });

      final initial =
          await ReceiveSharingIntent.instance.getInitialMedia();
      if (context.mounted) _handleSharedFiles(context, initial);
    } catch (e) {
      debugPrint('Share intent init error: $e');
    }
  }

  void _handleSharedFiles(
      BuildContext context, List<SharedMediaFile> files) {
    if (files.isEmpty) return;
    for (var file in files) {
      if (file.path.toLowerCase().endsWith('.pdf')) {
        showImportDialog(context, file.path, p.basename(file.path));
      }
    }
  }

  /// Opens file picker and triggers import dialog.
  Future<void> pickAndImportFile(BuildContext context,
      {String? targetGroupId}) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && result.files.single.path != null) {
      final path = result.files.single.path!;
      final name = result.files.single.name;
      if (context.mounted) {
        await showImportDialog(context, path, name,
            targetGroupId: targetGroupId);
      }
    }
  }

  /// Shows a full-screen import dialog with PDF preview.
  Future<void> showImportDialog(
    BuildContext context,
    String sourcePath,
    String defaultName, {
    String? targetGroupId,
  }) async {
    final titleController =
        TextEditingController(text: defaultName.replaceAll('.pdf', ''));

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ImportBottomSheet(
        sourcePath: sourcePath,
        titleController: titleController,
        targetGroupId: targetGroupId,
        ref: _ref,
      ),
    );
  }
}

class _ImportBottomSheet extends ConsumerStatefulWidget {
  final String sourcePath;
  final TextEditingController titleController;
  final String? targetGroupId;
  final Ref ref;

  const _ImportBottomSheet({
    required this.sourcePath,
    required this.titleController,
    required this.targetGroupId,
    required this.ref,
  });

  @override
  ConsumerState<_ImportBottomSheet> createState() =>
      _ImportBottomSheetState();
}

class _ImportBottomSheetState extends ConsumerState<_ImportBottomSheet> {
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).viewInsets.bottom;
    final screenH = MediaQuery.of(context).size.height;

    return Container(
      height: screenH * 0.9,
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: AppColors.darkBorder, width: 1),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.darkBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: AppColors.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Import PDF',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.textMuted),
                  onPressed: () => Navigator.pop(context),
                )
              ],
            ),
          ),
          // PDF Preview
          Expanded(
            child: ClipRRect(
              child: SfPdfViewer.file(
                File(widget.sourcePath),
                canShowScrollHead: false,
                canShowScrollStatus: false,
              ),
            ),
          ),
          // Bottom sheet with title + save
          Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomPad),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: widget.titleController,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    prefixIcon: Icon(Icons.title_rounded,
                        color: AppColors.textSecondary),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          side: const BorderSide(color: AppColors.darkBorder),
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Discard'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveToLibrary,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white),
                              )
                            : const Icon(Icons.save_rounded),
                        label:
                            Text(_isSaving ? 'Saving...' : 'Save to Library'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: Colors.white,
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveToLibrary() async {
    setState(() => _isSaving = true);
    final title = widget.titleController.text.trim().isNotEmpty
        ? widget.titleController.text.trim()
        : widget.sourcePath.split('/').last;

    final result = await widget.ref.read(pdfProvider.notifier).addPdf(
          title: title,
          sourcePath: widget.sourcePath,
          groupId: widget.targetGroupId,
        );

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == null
                ? 'Already in library (duplicate detected)'
                : 'Saved to library!',
          ),
          backgroundColor: result == null
              ? AppColors.warning
              : AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }
}
