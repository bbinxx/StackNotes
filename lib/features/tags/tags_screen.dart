import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/pdf_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pdf_card.dart';
import '../pdf/pdf_viewer_screen.dart';

class TagsScreen extends ConsumerWidget {
  const TagsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allTags = ref.watch(allTagsProvider);
    final selectedTag = ref.watch(selectedTagProvider);
    final filteredPdfs = ref.watch(tagFilteredPdfProvider);
    final allPdfs = ref.watch(pdfProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.accentLight.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.label_rounded,
                  color: AppColors.accentLight, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('Tags'),
          ],
        ),
        actions: [
          if (selectedTag != null)
            TextButton(
              onPressed: () =>
                  ref.read(selectedTagProvider.notifier).state = null,
              child: const Text('Clear',
                  style: TextStyle(color: AppColors.accent)),
            ),
        ],
      ),
      body: allPdfs.isEmpty
          ? const _EmptyTags()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tag filter chips
                if (allTags.isNotEmpty)
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      itemCount: allTags.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final tag = allTags[i];
                        final isSelected = selectedTag == tag;
                        final count = allPdfs
                            .where((p) => p.tags.contains(tag))
                            .length;
                        return GestureDetector(
                          onTap: () {
                            ref.read(selectedTagProvider.notifier).state =
                                isSelected ? null : tag;
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.tagColor(tag).withOpacity(0.2)
                                  : AppColors.darkCard,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.tagColor(tag)
                                    : AppColors.darkBorder,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  tag,
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppColors.tagColor(tag)
                                        : AppColors.textSecondary,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.tagColor(tag)
                                            .withOpacity(0.25)
                                        : AppColors.darkSurface,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$count',
                                    style: TextStyle(
                                      color: isSelected
                                          ? AppColors.tagColor(tag)
                                          : AppColors.textMuted,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                // Results header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Text(
                        selectedTag != null
                            ? 'Tagged: $selectedTag'
                            : 'All PDFs',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${filteredPdfs.length} PDFs',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),

                // PDF list
                Expanded(
                  child: filteredPdfs.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.label_off_rounded,
                                  size: 48, color: AppColors.textMuted),
                              const SizedBox(height: 12),
                              Text(
                                'No PDFs tagged "$selectedTag"',
                                style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 14),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: filteredPdfs.length,
                          itemBuilder: (_, i) {
                            final pdf = filteredPdfs[i];
                            return PdfCard(
                              pdf: pdf,
                              onTap: () {
                                ref
                                    .read(pdfProvider.notifier)
                                    .markOpened(pdf);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        PdfViewerScreen(pdfItem: pdf),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _EmptyTags extends StatelessWidget {
  const _EmptyTags();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.label_rounded, size: 56, color: AppColors.textMuted),
          SizedBox(height: 20),
          Text(
            'No tags yet',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Long press a PDF to add tags\nor tag pages while reading',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
