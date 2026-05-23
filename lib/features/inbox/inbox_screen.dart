import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/pdf_provider.dart';
import '../../providers/group_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pdf_card.dart';
import '../import/import_service.dart';
import '../pdf/pdf_viewer_screen.dart';

class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inboxPdfs = ref.watch(inboxPdfProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.inbox_rounded,
                  color: AppColors.warning, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('Inbox'),
          ],
        ),
        actions: [
          if (inboxPdfs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${inboxPdfs.length}',
                    style: const TextStyle(
                        color: AppColors.warning,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: inboxPdfs.isEmpty
          ? const _EmptyInbox()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    'PDFs not yet assigned to a group',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: inboxPdfs.length,
                    itemBuilder: (_, i) {
                      final pdf = inboxPdfs[i];
                      return PdfCard(
                        pdf: pdf,
                        onTap: () {
                          ref.read(pdfProvider.notifier).markOpened(pdf);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  PdfViewerScreen(pdfItem: pdf),
                            ),
                          );
                        },
                        onLongPress: () =>
                            _showMoveDialog(context, ref, pdf),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ref
            .read(importServiceProvider)
            .pickAndImportFile(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Import PDF'),
        backgroundColor: AppColors.accent,
      ),
    );
  }

  void _showMoveDialog(BuildContext context, WidgetRef ref, pdf) {
    final allGroups = ref.read(groupProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 0),
              alignment: Alignment.center,
              child: Container(
                width: 36,
                height: 3,
                decoration: BoxDecoration(
                    color: AppColors.darkBorder,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(
                'Move to Group',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 16),
              ),
            ),
            const Divider(color: AppColors.darkBorder, height: 1),
            if (allGroups.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No groups yet. Create a group first.',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: allGroups.length,
                  itemBuilder: (_, i) {
                    final group = allGroups[i];
                    return ListTile(
                      leading: const Icon(Icons.folder_rounded,
                          color: AppColors.accent),
                      title: Text(group.name,
                          style:
                              const TextStyle(color: AppColors.textPrimary)),
                      onTap: () {
                        ref
                            .read(pdfProvider.notifier)
                            .movePdfToGroup(pdf, group.id);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Moved to "${group.name}"'),
                            backgroundColor: AppColors.success,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _EmptyInbox extends StatelessWidget {
  const _EmptyInbox();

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
              color: AppColors.warning.withOpacity(0.08),
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.warning.withOpacity(0.2), width: 1),
            ),
            child: const Icon(Icons.inbox_rounded,
                size: 36, color: AppColors.warning),
          ),
          const SizedBox(height: 20),
          const Text(
            'Inbox is empty',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'PDFs imported without a group\nwill appear here',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
