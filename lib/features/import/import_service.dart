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
    if (files.length == 1) {
      final file = files.first;
      if (file.path.toLowerCase().endsWith('.pdf')) {
        showImportDialog(context, file.path, p.basename(file.path));
      }
    } else {
      final validFiles = files
          .where((f) => f.path.toLowerCase().endsWith('.pdf'))
          .map((f) => PlatformFile(
                path: f.path,
                name: p.basename(f.path),
                size: File(f.path).lengthSync(),
              ))
          .toList();
      if (validFiles.isNotEmpty && context.mounted) {
        showMultiImportDialog(context, validFiles);
      }
    }
  }

  /// Opens file picker and triggers import dialog for single/multiple PDFs.
  Future<void> pickAndImportFile(BuildContext context,
      {String? targetGroupId}) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: true,
    );

    if (result != null && result.files.isNotEmpty) {
      if (result.files.length == 1) {
        final file = result.files.first;
        if (file.path != null && context.mounted) {
          await showImportDialog(context, file.path!, file.name,
              targetGroupId: targetGroupId);
        }
      } else {
        // Multi import
        if (context.mounted) {
          await showMultiImportDialog(context, result.files,
              targetGroupId: targetGroupId);
        }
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

  /// Shows a multi-file import dialog.
  Future<void> showMultiImportDialog(
    BuildContext context,
    List<PlatformFile> files, {
    String? targetGroupId,
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _MultiImportBottomSheet(
        files: files,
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

class _MultiImportBottomSheet extends StatefulWidget {
  final List<PlatformFile> files;
  final String? targetGroupId;
  final Ref ref;

  const _MultiImportBottomSheet({
    required this.files,
    required this.targetGroupId,
    required this.ref,
  });

  @override
  State<_MultiImportBottomSheet> createState() => _MultiImportBottomSheetState();
}

class _MultiImportBottomSheetState extends State<_MultiImportBottomSheet> {
  bool _isSaving = false;
  late List<TextEditingController> _controllers;
  late List<bool> _isSelected;

  @override
  void initState() {
    super.initState();
    _controllers = widget.files
        .map((f) => TextEditingController(text: f.name.replaceAll('.pdf', '')))
        .toList();
    _isSelected = List<bool>.filled(widget.files.length, true);
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _saveAllToLibrary() async {
    final toImportIndices = <int>[];
    for (int i = 0; i < _isSelected.length; i++) {
      if (_isSelected[i] && widget.files[i].path != null) {
        toImportIndices.add(i);
      }
    }

    if (toImportIndices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one file to import.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    int successCount = 0;
    int duplicateCount = 0;

    for (int i in toImportIndices) {
      final file = widget.files[i];
      final title = _controllers[i].text.trim().isNotEmpty
          ? _controllers[i].text.trim()
          : file.name;

      final result = await widget.ref.read(pdfProvider.notifier).addPdf(
            title: title,
            sourcePath: file.path!,
            groupId: widget.targetGroupId,
          );

      if (result != null) {
        successCount++;
      } else {
        duplicateCount++;
      }
    }

    setState(() => _isSaving = false);

    if (mounted) {
      Navigator.pop(context);
      
      String msg = 'Imported $successCount PDFs successfully!';
      if (duplicateCount > 0) {
        msg += ' ($duplicateCount duplicates skipped)';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: successCount > 0 ? AppColors.success : AppColors.warning,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).viewInsets.bottom;
    final screenH = MediaQuery.of(context).size.height;

    return Container(
      height: screenH * 0.85,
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
                    Icons.library_books_rounded,
                    color: AppColors.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Import Multiple PDFs',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${widget.files.length} items selected',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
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
          const Divider(color: AppColors.darkBorder, height: 1),
          // Files list
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: widget.files.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final file = widget.files[i];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.darkCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.darkBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _isSelected[i],
                        activeColor: AppColors.accent,
                        onChanged: (val) {
                          setState(() {
                            _isSelected[i] = val ?? false;
                          });
                        },
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _controllers[i],
                              enabled: _isSelected[i],
                              style: TextStyle(
                                color: _isSelected[i]
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Title',
                                contentPadding: EdgeInsets.symmetric(vertical: 4),
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Size: ${_formatBytes(file.size)}',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.error, size: 20),
                        onPressed: () {
                          setState(() {
                            widget.files.removeAt(i);
                            _controllers.removeAt(i);
                            _isSelected.removeAt(i);
                          });
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          // Save Bar
          Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomPad),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: AppColors.darkBorder),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Discard All'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveAllToLibrary,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white),
                          )
                        : const Icon(Icons.save_rounded),
                    label: Text(
                        _isSaving ? 'Importing...' : 'Save All to Library'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
