import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:path/path.dart' as p;
import '../../providers/pdf_provider.dart';

final importServiceProvider = Provider<ImportService>((ref) {
  return ImportService(ref);
});

class ImportService {
  final Ref _ref;

  ImportService(this._ref);

  Future<void> initSharingIntent(BuildContext context) async {
    // For handling intents when app is in memory
    ReceiveSharingIntent.instance.getMediaStream().listen((List<SharedMediaFile> value) {
      _handleSharedFiles(context, value);
    }, onError: (err) {
      print("getIntentDataStream error: $err");
    });

    // For handling intents when app is starting
    ReceiveSharingIntent.instance.getInitialMedia().then((List<SharedMediaFile> value) {
      _handleSharedFiles(context, value);
    });
  }

  void _handleSharedFiles(BuildContext context, List<SharedMediaFile> files) {
    if (files.isEmpty) return;
    for (var file in files) {
      if (file.path.toLowerCase().endsWith('.pdf')) {
        _promptImport(context, file.path, p.basename(file.path));
      }
    }
  }

  Future<void> pickAndImportFile(BuildContext context,
      {String? targetGroupId}) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && result.files.single.path != null) {
      String path = result.files.single.path!;
      String name = result.files.single.name;
      await _promptImport(context, path, name, targetGroupId: targetGroupId);
    }
  }

  Future<void> _promptImport(
      BuildContext context, String sourcePath, String defaultName,
      {String? targetGroupId}) async {
    // Show a dialog asking user if they want to import
    final titleController =
        TextEditingController(text: defaultName.replaceAll('.pdf', ''));

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Import PDF'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Would you like to add this PDF to your library?'),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save to Library'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      final title = titleController.text.trim().isNotEmpty
          ? titleController.text
          : defaultName;
      final pdfNotifier = _ref.read(pdfProvider.notifier);

      final newPdf = await pdfNotifier.addPdf(
        title: title,
        sourcePath: sourcePath,
        groupId: targetGroupId,
      );

      if (newPdf == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Duplicate PDF detected. Already in library.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF imported successfully.')),
        );
      }
    }
  }
}
