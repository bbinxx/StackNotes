import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/group_provider.dart';
import '../../providers/pdf_provider.dart';
import '../import/import_service.dart';
import '../pdf/pdf_viewer_screen.dart';

class GroupsScreen extends ConsumerStatefulWidget {
  final String? parentGroupId;

  const GroupsScreen({Key? key, this.parentGroupId}) : super(key: key);

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  void _createNewGroup() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Group'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Group Name'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                ref.read(groupProvider.notifier).addGroup(
                  controller.text.trim(),
                  parentId: widget.parentGroupId,
                );
                Navigator.pop(context);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(groupProvider);
    final groupNotifier = ref.read(groupProvider.notifier);
    final pdfs = ref.watch(pdfProvider);
    
    final currentSubgroups = groupNotifier.getSubgroups(widget.parentGroupId);
    final currentPdfs = ref.read(pdfProvider.notifier).getPdfsByGroup(widget.parentGroupId);
    final breadcrumbs = groupNotifier.getBreadcrumbs(widget.parentGroupId);

    return Scaffold(
      appBar: AppBar(
        title: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              InkWell(
                onTap: () {
                  if (widget.parentGroupId != null) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                },
                child: const Text('Home'),
              ),
              ...breadcrumbs.map((group) {
                return Row(
                  children: [
                    const Icon(Icons.chevron_right, size: 20),
                    InkWell(
                      onTap: () {
                        // For a real app, use GoRouter or navigate until this route.
                        // Here we just keep the stack for simplicity.
                      },
                      child: Text(group.name),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.create_new_folder),
            onPressed: _createNewGroup,
            tooltip: 'New Group',
          ),
        ],
      ),
      body: currentSubgroups.isEmpty && currentPdfs.isEmpty
          ? const Center(child: Text('No groups or PDFs here. Start adding!'))
          : ListView(
              children: [
                if (currentSubgroups.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('Groups', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  ...currentSubgroups.map((group) => ListTile(
                    leading: const Icon(Icons.folder, color: Colors.blueAccent),
                    title: Text(group.name),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => GroupsScreen(parentGroupId: group.id),
                        ),
                      );
                    },
                    onLongPress: () {
                      // Implement delete/rename
                    },
                  )),
                ],
                if (currentPdfs.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('PDFs', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  ...currentPdfs.map((pdf) => ListTile(
                    leading: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
                    title: Text(pdf.title),
                    subtitle: Text('Page ${pdf.lastPage}'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PdfViewerScreen(pdfItem: pdf),
                        ),
                      );
                    },
                    onLongPress: () {
                      // Implement delete/rename
                    },
                  )),
                ],
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          ref.read(importServiceProvider).pickAndImportFile(
            context, 
            targetGroupId: widget.parentGroupId,
          );
        },
        tooltip: 'Import PDF',
        child: const Icon(Icons.add),
      ),
    );
  }
}
