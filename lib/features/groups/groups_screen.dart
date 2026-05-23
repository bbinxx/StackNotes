import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/group.dart';
import '../../models/pdf_item.dart';
import '../../providers/group_provider.dart';
import '../../providers/pdf_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/breadcrumb_bar.dart';
import '../../widgets/group_tile.dart';
import '../../widgets/pdf_card.dart';
import '../import/import_service.dart';
import '../pdf/pdf_viewer_screen.dart';

class GroupsScreen extends ConsumerStatefulWidget {
  final String? parentGroupId;

  const GroupsScreen({super.key, this.parentGroupId});

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  // ─── Create Group ────────────────────────────────────────────────────────

  void _showCreateGroupDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('New Group',
            style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Group name',
            prefixIcon:
                Icon(Icons.folder_rounded, color: AppColors.textSecondary),
          ),
          onSubmitted: (_) => _createGroup(controller.text, ctx),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () => _createGroup(controller.text, ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _createGroup(String name, BuildContext dialogCtx) {
    if (name.trim().isNotEmpty) {
      ref.read(groupProvider.notifier).addGroup(
            name.trim(),
            parentId: widget.parentGroupId,
          );
      Navigator.pop(dialogCtx);
    }
  }

  // ─── Group Long Press Actions ─────────────────────────────────────────────

  void _showGroupActions(Group group) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              width: 36,
              height: 3,
              decoration: BoxDecoration(
                color: AppColors.darkBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Text(
                group.name,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.darkBorder),
            _ActionTile(
              icon: Icons.edit_rounded,
              label: 'Rename',
              onTap: () {
                Navigator.pop(ctx);
                _showRenameDialog(group);
              },
            ),
            _ActionTile(
              icon: Icons.drive_file_move_rounded,
              label: 'Move to',
              onTap: () {
                Navigator.pop(ctx);
                _showMoveGroupDialog(group);
              },
            ),
            _ActionTile(
              icon: Icons.delete_rounded,
              label: 'Delete',
              color: AppColors.error,
              onTap: () {
                Navigator.pop(ctx);
                _confirmDeleteGroup(group);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showRenameDialog(Group group) {
    final controller = TextEditingController(text: group.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Rename Group',
            style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(hintText: 'New name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                ref
                    .read(groupProvider.notifier)
                    .renameGroup(group.id, controller.text.trim());
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  void _showMoveGroupDialog(Group group) {
    final allGroups = ref.read(groupProvider);
    final validTargets =
        ref.read(groupProvider.notifier).getValidMoveTargets(group.id);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Move to',
            style: TextStyle(color: AppColors.textPrimary)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                leading: const Icon(Icons.home_rounded,
                    color: AppColors.textSecondary),
                title: const Text('Home (root)',
                    style: TextStyle(color: AppColors.textPrimary)),
                onTap: () {
                  ref
                      .read(groupProvider.notifier)
                      .moveGroup(group.id, null);
                  Navigator.pop(ctx);
                },
              ),
              const Divider(color: AppColors.darkBorder),
              ...validTargets.map(
                (target) => ListTile(
                  leading: const Icon(Icons.folder_rounded,
                      color: AppColors.accent),
                  title: Text(
                    _buildGroupPath(target, allGroups),
                    style:
                        const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                  ),
                  onTap: () {
                    ref
                        .read(groupProvider.notifier)
                        .moveGroup(group.id, target.id);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
        ],
      ),
    );
  }

  String _buildGroupPath(Group group, List<Group> allGroups) {
    final parts = <String>[group.name];
    String? parentId = group.parentId;
    while (parentId != null) {
      try {
        final parent = allGroups.firstWhere((g) => g.id == parentId);
        parts.insert(0, parent.name);
        parentId = parent.parentId;
      } catch (_) {
        break;
      }
    }
    return parts.join(' › ');
  }

  void _confirmDeleteGroup(Group group) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Group',
            style: TextStyle(color: AppColors.error)),
        content: Text(
          'Delete "${group.name}" and all its subgroups?\n\nPDFs inside will be moved to your Inbox.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              ref
                  .read(groupProvider.notifier)
                  .deleteGroupCascade(group.id);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  // ─── PDF Long Press Actions ───────────────────────────────────────────────

  void _showPdfActions(PdfItem pdf) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              width: 36,
              height: 3,
              decoration: BoxDecoration(
                color: AppColors.darkBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Text(
                pdf.title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
                maxLines: 2,
              ),
            ),
            const Divider(height: 1, color: AppColors.darkBorder),
            _ActionTile(
              icon: Icons.menu_book_rounded,
              label: 'Revision Mode',
              onTap: () {
                Navigator.pop(ctx);
                _openPdf(pdf, revisionMode: true);
              },
            ),
            _ActionTile(
              icon: Icons.edit_rounded,
              label: 'Rename',
              onTap: () {
                Navigator.pop(ctx);
                _showRenamePdfDialog(pdf);
              },
            ),
            _ActionTile(
              icon: Icons.drive_file_move_rounded,
              label: 'Move to group',
              onTap: () {
                Navigator.pop(ctx);
                _showMovePdfDialog(pdf);
              },
            ),
            _ActionTile(
              icon: Icons.label_rounded,
              label: 'Manage tags',
              onTap: () {
                Navigator.pop(ctx);
                _showTagsDialog(pdf);
              },
            ),
            _ActionTile(
              icon: Icons.delete_rounded,
              label: 'Delete',
              color: AppColors.error,
              onTap: () {
                Navigator.pop(ctx);
                _confirmDeletePdf(pdf);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _openPdf(PdfItem pdf, {bool revisionMode = false}) {
    ref.read(pdfProvider.notifier).markOpened(pdf);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PdfViewerScreen(pdfItem: pdf, revisionMode: revisionMode),
      ),
    );
  }

  void _showRenamePdfDialog(PdfItem pdf) {
    final controller = TextEditingController(text: pdf.title);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Rename PDF',
            style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(hintText: 'New title'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                ref.read(pdfProvider.notifier).updatePdf(
                      pdf.copyWith(title: controller.text.trim()),
                    );
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  void _showMovePdfDialog(PdfItem pdf) {
    final allGroups = ref.read(groupProvider);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Move to',
            style: TextStyle(color: AppColors.textPrimary)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                leading: const Icon(Icons.inbox_rounded,
                    color: AppColors.textSecondary),
                title: const Text('Inbox',
                    style: TextStyle(color: AppColors.textPrimary)),
                onTap: () {
                  ref
                      .read(pdfProvider.notifier)
                      .movePdfToGroup(pdf, null);
                  Navigator.pop(ctx);
                },
              ),
              const Divider(color: AppColors.darkBorder),
              ...allGroups.map(
                (group) => ListTile(
                  leading: const Icon(Icons.folder_rounded,
                      color: AppColors.accent),
                  title: Text(
                    _buildGroupPath(group, allGroups),
                    style:
                        const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                  ),
                  onTap: () {
                    ref
                        .read(pdfProvider.notifier)
                        .movePdfToGroup(pdf, group.id);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
        ],
      ),
    );
  }

  void _showTagsDialog(PdfItem pdf) {
    final allExistingTags = List<String>.from(ref.read(allTagsProvider));
    final initialSuggestions = ['Important', 'Last Day', 'Revision', 'Done', 'Difficult', 'Easy'];
    final displayTags = (Set<String>.from(initialSuggestions)..addAll(allExistingTags)..addAll(pdf.tags)).toList()..sort();
    
    List<String> selectedTags = List.from(pdf.tags);
    final newTagController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.darkCard,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Manage Tags',
              style: TextStyle(color: AppColors.textPrimary)),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select or create tags:',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: displayTags.map((tag) {
                        final selected = selectedTags.contains(tag);
                        return GestureDetector(
                          onTap: () {
                            setDialogState(() {
                              if (selected) {
                                selectedTags.remove(tag);
                              } else {
                                selectedTags.add(tag);
                              }
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.tagColor(tag).withOpacity(0.2)
                                  : AppColors.darkSurface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected
                                    ? AppColors.tagColor(tag)
                                    : AppColors.darkBorder,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 5),
                                    child: Icon(Icons.check_rounded,
                                        size: 13,
                                        color: AppColors.tagColor(tag)),
                                  ),
                                Text(
                                  tag,
                                  style: TextStyle(
                                    color: selected
                                        ? AppColors.tagColor(tag)
                                        : AppColors.textSecondary,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(color: AppColors.darkBorder),
                const SizedBox(height: 12),
                TextField(
                  controller: newTagController,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Create custom tag...',
                    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.add_rounded, color: AppColors.accent, size: 20),
                      onPressed: () {
                        final tagText = newTagController.text.trim();
                        if (tagText.isNotEmpty) {
                          setDialogState(() {
                            if (!selectedTags.contains(tagText)) {
                              selectedTags.add(tagText);
                            }
                            if (!displayTags.contains(tagText)) {
                              displayTags.add(tagText);
                              displayTags.sort();
                            }
                          });
                          newTagController.clear();
                        }
                      },
                    ),
                  ),
                  onSubmitted: (val) {
                    final tagText = val.trim();
                    if (tagText.isNotEmpty) {
                      setDialogState(() {
                        if (!selectedTags.contains(tagText)) {
                          selectedTags.add(tagText);
                        }
                        if (!displayTags.contains(tagText)) {
                          displayTags.add(tagText);
                          displayTags.sort();
                        }
                      });
                      newTagController.clear();
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                newTagController.dispose();
                Navigator.pop(ctx);
              },
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              onPressed: () {
                ref.read(pdfProvider.notifier).updatePdf(
                      pdf.copyWith(tags: selectedTags),
                    );
                newTagController.dispose();
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeletePdf(PdfItem pdf) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete PDF',
            style: TextStyle(color: AppColors.error)),
        content: Text(
          'Delete "${pdf.title}"?\n\nThis action cannot be undone.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(pdfProvider.notifier).deletePdf(pdf);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final allGroups = ref.watch(groupProvider);
    final allPdfs = ref.watch(pdfProvider);
    final groupNotifier = ref.read(groupProvider.notifier);

    final subgroups = groupNotifier.getSubgroups(widget.parentGroupId);
    final pdfs = allPdfs
        .where((p) => p.groupId == widget.parentGroupId)
        .toList();
    final breadcrumbs = groupNotifier.getBreadcrumbs(widget.parentGroupId);
    final isEmpty = subgroups.isEmpty && pdfs.isEmpty;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.parentGroupId != null,
        title: BreadcrumbBar(
          breadcrumbs: breadcrumbs,
          onHomeTap: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
          onCrumbTap: (index) {
            // Pop to that level
            final targetDepth = breadcrumbs.length - 1 - index;
            for (int i = 0; i < targetDepth; i++) {
              Navigator.of(context).pop();
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.create_new_folder_rounded),
            onPressed: _showCreateGroupDialog,
            tooltip: 'New Group',
          ),
        ],
      ),
      body: isEmpty
          ? _EmptyState(
              onImport: () => ref
                  .read(importServiceProvider)
                  .pickAndImportFile(context,
                      targetGroupId: widget.parentGroupId),
              onNewGroup: _showCreateGroupDialog,
            )
          : CustomScrollView(
              slivers: [
                if (subgroups.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: _SectionHeader(
                      icon: Icons.folder_rounded,
                      label: 'Groups',
                      count: subgroups.length,
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) {
                        final group = subgroups[i];
                        final sub = groupNotifier.getSubgroups(group.id);
                        final pdfCount = allPdfs
                            .where((p) => p.groupId == group.id)
                            .length;
                        return GroupTile(
                          group: group,
                          pdfCount: pdfCount,
                          subgroupCount: sub.length,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  GroupsScreen(parentGroupId: group.id),
                            ),
                          ),
                          onLongPress: () => _showGroupActions(group),
                        );
                      },
                      childCount: subgroups.length,
                    ),
                  ),
                ],
                if (pdfs.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: _SectionHeader(
                      icon: Icons.picture_as_pdf_rounded,
                      label: 'PDFs',
                      count: pdfs.length,
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) {
                        final pdf = pdfs[i];
                        return PdfCard(
                          pdf: pdf,
                          onTap: () => _openPdf(pdf),
                          onLongPress: () => _showPdfActions(pdf),
                        );
                      },
                      childCount: pdfs.length,
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ref.read(importServiceProvider).pickAndImportFile(
              context,
              targetGroupId: widget.parentGroupId,
            ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Import PDF'),
        backgroundColor: AppColors.accent,
      ),
    );
  }
}

// ─── Helper Widgets ────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;

  const _SectionHeader({
    required this.icon,
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.darkCard,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.darkBorder),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textPrimary;
    return ListTile(
      leading: Icon(icon, color: c, size: 20),
      title: Text(label, style: TextStyle(color: c, fontSize: 15)),
      onTap: onTap,
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onImport;
  final VoidCallback onNewGroup;

  const _EmptyState({required this.onImport, required this.onNewGroup});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.08),
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.accent.withOpacity(0.2), width: 1),
            ),
            child: const Icon(
              Icons.folder_open_rounded,
              size: 36,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Nothing here yet',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Import a PDF or create a group\nto get started',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onNewGroup,
                icon: const Icon(Icons.create_new_folder_rounded),
                label: const Text('New Group'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: const BorderSide(color: AppColors.accent),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Import PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
