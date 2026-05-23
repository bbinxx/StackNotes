import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:hive/hive.dart';

import '../../providers/pdf_provider.dart';
import '../../services/hive_service.dart';
import '../../services/storage_service.dart';
import '../../theme/app_theme.dart';

final libraryDirProvider = StateNotifierProvider<LibraryDirNotifier, String?>((ref) {
  final hiveService = ref.read(hiveServiceProvider);
  return LibraryDirNotifier(hiveService);
});

class LibraryDirNotifier extends StateNotifier<String?> {
  final HiveService _hiveService;

  LibraryDirNotifier(this._hiveService)
      : super(_hiveService.getSetting('library_dir') as String?);

  Future<void> setDirectory(String path) async {
    await _hiveService.setSetting('library_dir', path);
    state = path;
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isLoading = false;

  Future<void> _pickLibraryFolder() async {
    try {
      final currentDir = ref.read(libraryDirProvider);
      final result = await FilePicker.platform.getDirectoryPath();
      if (result != null) {
        if (currentDir == result) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Selected folder is already the active library folder.'),
              backgroundColor: AppColors.warning,
            ),
          );
          return;
        }

        // Move existing files?
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.darkCard,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Move existing PDFs?',
                style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
            content: Text(
                'Do you want to move all your existing PDFs to the new directory and clean up the old directory?\n\nNew path: $result',
                style: const TextStyle(color: AppColors.textSecondary)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('No, keep them',
                    style: TextStyle(color: AppColors.textMuted)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Yes, move them',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );

        setState(() => _isLoading = true);

        if (confirm == true) {
          final storageService = ref.read(storageServiceProvider);
          final oldDir = await storageService.getAppStorageDir();
          final newDir = Directory(result);
          if (!await newDir.exists()) {
            await newDir.create(recursive: true);
          }

          final oldDirFile = Directory(oldDir);
          if (await oldDirFile.exists() && oldDir != result) {
            final files = oldDirFile.listSync();
            for (final entity in files) {
              if (entity is File) {
                final newPath = p.join(result, p.basename(entity.path));
                await entity.copy(newPath);
                
                // We should also update the paths in the database
                final pdfs = ref.read(pdfProvider);
                for (final pdf in pdfs) {
                  if (p.basename(pdf.localPath) == p.basename(entity.path)) {
                    final updatedPdf = pdf.copyWith(localPath: newPath);
                    await ref.read(pdfProvider.notifier).updatePdf(updatedPdf);
                  }
                }
                
                // Clean up old file
                await entity.delete();
              }
            }
          }
        }

        await ref.read(libraryDirProvider.notifier).setDirectory(result);

        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Library folder updated and files migrated successfully!'),
                backgroundColor: AppColors.success),
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error setting folder: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _exportState() async {
    final libraryDir = ref.read(libraryDirProvider);
    if (libraryDir == null || libraryDir.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a library folder first to export to.'),
            backgroundColor: AppColors.warning),
      );
      return;
    }

    try {
      setState(() => _isLoading = true);

      // We need to copy the .hive files to the library directory
      final appDocsDir = await getApplicationDocumentsDirectory();
      
      final hiveFiles = [
        '${HiveService.groupsBoxName}.hive',
        '${HiveService.pdfsBoxName}.hive',
        '${HiveService.settingsBoxName}.hive'
      ];

      final exportDir = Directory(p.join(libraryDir, 'StackNotesBackup'));
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      for (final fileName in hiveFiles) {
        final sourceFile = File(p.join(appDocsDir.path, fileName));
        if (await sourceFile.exists()) {
          await sourceFile.copy(p.join(exportDir.path, fileName));
        }
      }

      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('State successfully backed up to ${exportDir.path}'),
              backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _importState() async {
    try {
      final result = await FilePicker.platform.getDirectoryPath();
      if (result != null) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.darkCard,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Overwrite existing data?',
                style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
            content: const Text(
                'This will completely replace your current database records (groups, pdfs, history, bookmarks). The actual PDF files in your library folders will NOT be deleted, but the DB mappings will be updated.\n\nYou must restart the app after importing.',
                style: TextStyle(color: AppColors.textSecondary)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel',
                    style: TextStyle(color: AppColors.textMuted)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Import & Overwrite',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );

        if (confirm == true) {
          setState(() => _isLoading = true);

          final appDocsDir = await getApplicationDocumentsDirectory();
          
          final hiveFiles = [
            '${HiveService.groupsBoxName}.hive',
            '${HiveService.pdfsBoxName}.hive',
            '${HiveService.settingsBoxName}.hive'
          ];

          int importedCount = 0;
          for (final fileName in hiveFiles) {
            final sourceFile = File(p.join(result, fileName));
            if (await sourceFile.exists()) {
              await sourceFile.copy(p.join(appDocsDir.path, fileName));
              importedCount++;
            }
          }

          setState(() => _isLoading = false);
          
          if (importedCount == 0) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('No valid Hive backup database files found in the selected folder.'),
                    backgroundColor: AppColors.warning),
              );
            }
            return;
          }

          if (mounted) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (ctx) => AlertDialog(
                backgroundColor: AppColors.darkCard,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                title: const Text('Import Complete',
                    style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
                content: const Text(
                    'State database has been imported successfully! Please close and restart the app to initialize the new database.',
                    style: TextStyle(color: AppColors.textSecondary)),
                actions: [
                  ElevatedButton(
                    onPressed: () => exit(0),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('Restart App Now',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
          }
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLibDir = ref.watch(libraryDirProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.settings_rounded,
                  color: AppColors.accent, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('Settings'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Storage & Backup',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.darkCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.darkBorder),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.folder_open_rounded, color: AppColors.accent),
                        title: const Text('Library Folder', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                        subtitle: Text(
                          currentLibDir ?? 'Default App Storage',
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                        ),
                        trailing: ElevatedButton(
                          onPressed: _pickLibraryFolder,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent.withOpacity(0.2),
                            foregroundColor: AppColors.accent,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text('Change'),
                        ),
                      ),
                      const Divider(color: AppColors.darkBorder, height: 1),
                      ListTile(
                        leading: const Icon(Icons.cloud_upload_rounded, color: AppColors.success),
                        title: const Text('Export Library State', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                        subtitle: const Text(
                          'Saves groups, page tags, bookmarks & file indexes to active library folder',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                        ),
                        onTap: _exportState,
                      ),
                      const Divider(color: AppColors.darkBorder, height: 1),
                      ListTile(
                        leading: const Icon(Icons.cloud_download_rounded, color: AppColors.warning),
                        title: const Text('Import Library State', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                        subtitle: const Text(
                          'Select folder containing database backups to restore your state',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                        ),
                        onTap: _importState,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'System Details',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.darkCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.darkBorder),
                  ),
                  child: Column(
                    children: [
                      const ListTile(
                        leading: Icon(Icons.info_outline_rounded, color: AppColors.textSecondary),
                        title: Text('App Version', style: TextStyle(color: AppColors.textPrimary)),
                        trailing: Text('1.1.0 (Stable)', style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                      ),
                      const Divider(color: AppColors.darkBorder, height: 1),
                      ListTile(
                        leading: const Icon(Icons.restart_alt_rounded, color: AppColors.error),
                        title: const Text('Reset Database', style: TextStyle(color: AppColors.textPrimary)),
                        subtitle: const Text('Wipes local databases and starts clean', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        onTap: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: AppColors.darkCard,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              title: const Text('Reset everything?', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                              content: const Text(
                                  'This will delete all library data inside the DB boxes. PDF files on the filesystem will not be deleted, but all groups and tags will be wiped.\n\nThis cannot be undone.',
                                  style: TextStyle(color: AppColors.textSecondary)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.error,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  child: const Text('Wipe & Reset', style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            setState(() => _isLoading = true);
                            await Hive.deleteBoxFromDisk(HiveService.groupsBoxName);
                            await Hive.deleteBoxFromDisk(HiveService.pdfsBoxName);
                            await Hive.deleteBoxFromDisk(HiveService.settingsBoxName);
                            setState(() => _isLoading = false);
                            exit(0);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
