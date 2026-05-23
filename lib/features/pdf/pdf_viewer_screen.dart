import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/pdf_item.dart';
import '../../providers/pdf_provider.dart';
import '../../theme/app_theme.dart';

class PdfViewerScreen extends ConsumerStatefulWidget {
  final PdfItem pdfItem;
  final bool revisionMode;

  const PdfViewerScreen({
    super.key,
    required this.pdfItem,
    this.revisionMode = false,
  });

  @override
  ConsumerState<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends ConsumerState<PdfViewerScreen> {
  late PdfViewerController _controller;
  late PdfItem _pdf;
  int _currentPage = 1;
  int _totalPages = 1;
  bool _isRevisionMode = false;
  bool _showControls = true;
  int _revisionIndex = 0; // current index within bookmarked pages

  @override
  void initState() {
    super.initState();
    _controller = PdfViewerController();
    _pdf = widget.pdfItem;
    _isRevisionMode = widget.revisionMode;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ─── Page & State ─────────────────────────────────────────────────────────

  void _onPageChanged(PdfPageChangedDetails details) {
    setState(() {
      _currentPage = details.newPageNumber;
      // Update revision index
      if (_isRevisionMode && _pdf.bookmarks.isNotEmpty) {
        final idx = _pdf.bookmarks.indexOf(_currentPage);
        if (idx != -1) _revisionIndex = idx;
      }
    });
    _saveLastPage(details.newPageNumber);
  }

  void _onDocumentLoaded(PdfDocumentLoadedDetails details) {
    setState(() => _totalPages = details.document.pages.count);
    if (_pdf.lastPage > 1 && _pdf.lastPage <= _totalPages) {
      _controller.jumpToPage(_pdf.lastPage);
    }
    // If revision mode, jump to first bookmark
    if (_isRevisionMode && _pdf.bookmarks.isNotEmpty) {
      _controller.jumpToPage(_pdf.bookmarks.first);
    }
  }

  void _saveLastPage(int page) {
    if (_pdf.lastPage != page) {
      _pdf = _pdf.copyWith(lastPage: page);
      ref.read(pdfProvider.notifier).updatePdf(_pdf);
    }
  }

  // ─── Bookmarks ────────────────────────────────────────────────────────────

  bool get _isCurrentPageBookmarked => _pdf.bookmarks.contains(_currentPage);

  void _toggleBookmark() {
    List<int> updated = List.from(_pdf.bookmarks);
    if (updated.contains(_currentPage)) {
      updated.remove(_currentPage);
    } else {
      updated.add(_currentPage);
      updated.sort();
    }
    setState(() => _pdf = _pdf.copyWith(bookmarks: updated));
    ref.read(pdfProvider.notifier).updatePdf(_pdf);
  }

  // ─── Page Tags ────────────────────────────────────────────────────────────

  String? get _currentPageTag => _pdf.pageTags[_currentPage];

  void _showPageTagDialog() {
    final allExistingTags = List<String>.from(ref.read(allTagsProvider));
    final initialSuggestions = ['Important', 'Last Day', 'Revision', 'Done', 'Difficult', 'Easy'];
    final displayTags = (Set<String>.from(initialSuggestions)..addAll(allExistingTags)..addAll(_pdf.tags)).toList()..sort();
    
    String? selected = _currentPageTag;
    final newTagController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tag Page $_currentPage',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        // "None" option
                        GestureDetector(
                          onTap: () => setSheet(() => selected = null),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected == null
                                  ? AppColors.accent.withOpacity(0.2)
                                  : AppColors.darkSurface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected == null
                                    ? AppColors.accent
                                    : AppColors.darkBorder,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              'None',
                              style: TextStyle(
                                color: selected == null
                                    ? AppColors.accent
                                    : AppColors.textSecondary,
                                fontWeight: selected == null
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                        ...displayTags.map((tag) {
                          final isSelected = selected == tag;
                          return GestureDetector(
                            onTap: () => setSheet(() => selected = tag),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.tagColor(tag).withOpacity(0.2)
                                    : AppColors.darkSurface,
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
                                  if (isSelected)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 5),
                                      child: Icon(
                                        Icons.check_rounded,
                                        size: 13,
                                        color: AppColors.tagColor(tag),
                                      ),
                                    ),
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
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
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
                          setSheet(() {
                            selected = tagText;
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
                      setSheet(() {
                        selected = tagText;
                        if (!displayTags.contains(tagText)) {
                          displayTags.add(tagText);
                          displayTags.sort();
                        }
                      });
                      newTagController.clear();
                    }
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final updatedTags = Map<int, String>.from(_pdf.pageTags);
                      if (selected == null) {
                        updatedTags.remove(_currentPage);
                      } else {
                        updatedTags[_currentPage] = selected!;
                      }
                      setState(
                          () => _pdf = _pdf.copyWith(pageTags: updatedTags));
                      ref.read(pdfProvider.notifier).updatePdf(_pdf);
                      newTagController.dispose();
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Revision Mode ────────────────────────────────────────────────────────

  void _nextBookmark() {
    if (_pdf.bookmarks.isEmpty) return;
    _revisionIndex = (_revisionIndex + 1) % _pdf.bookmarks.length;
    _controller.jumpToPage(_pdf.bookmarks[_revisionIndex]);
  }

  void _prevBookmark() {
    if (_pdf.bookmarks.isEmpty) return;
    _revisionIndex =
        (_revisionIndex - 1 + _pdf.bookmarks.length) % _pdf.bookmarks.length;
    _controller.jumpToPage(_pdf.bookmarks[_revisionIndex]);
  }

  // ─── Bookmark List Sheet ──────────────────────────────────────────────────

  void _showBookmarksList() {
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
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 36,
              height: 3,
              decoration: BoxDecoration(
                  color: AppColors.darkBorder,
                  borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                children: [
                  const Icon(Icons.bookmarks_rounded,
                      color: AppColors.accent, size: 18),
                  const SizedBox(width: 8),
                  const Text(
                    'Bookmarks',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_pdf.bookmarks.length} pages',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.darkBorder, height: 1),
            if (_pdf.bookmarks.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No bookmarks yet.\nTap the bookmark icon while reading.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textMuted, fontSize: 14),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _pdf.bookmarks.length,
                  itemBuilder: (_, idx) {
                    final page = _pdf.bookmarks[idx];
                    final pageTag = _pdf.pageTags[page];
                    return ListTile(
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            '$page',
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      title: Text(
                        'Page $page',
                        style:
                            const TextStyle(color: AppColors.textPrimary),
                      ),
                      subtitle: pageTag != null
                          ? Text(
                              pageTag,
                              style: TextStyle(
                                color: AppColors.tagColor(pageTag),
                                fontSize: 12,
                              ),
                            )
                          : null,
                      trailing: IconButton(
                        icon: const Icon(Icons.bookmark_remove_rounded,
                            color: AppColors.error, size: 18),
                        onPressed: () {
                          final updated =
                              List<int>.from(_pdf.bookmarks)..remove(page);
                          setState(
                              () => _pdf = _pdf.copyWith(bookmarks: updated));
                          ref
                              .read(pdfProvider.notifier)
                              .updatePdf(_pdf);
                          Navigator.pop(ctx);
                        },
                      ),
                      onTap: () {
                        _controller.jumpToPage(page);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── Page Jump Dialog ─────────────────────────────────────────────────────

  void _showPageJumpDialog() {
    final controller =
        TextEditingController(text: _currentPage.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Go to Page (1–$_totalPages)',
            style: const TextStyle(
                color: AppColors.textPrimary, fontSize: 16)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Page number',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              final page = int.tryParse(controller.text);
              if (page != null && page >= 1 && page <= _totalPages) {
                _controller.jumpToPage(page);
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Go'),
          ),
        ],
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final pageTag = _currentPageTag;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withOpacity(0.85),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _pdf.title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              children: [
                Text(
                  'Page $_currentPage of $_totalPages',
                  style: const TextStyle(
                      fontSize: 11, color: Colors.white60),
                ),
                if (_isRevisionMode) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'REVISION',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        actions: [
          // Current page tag indicator
          if (pageTag != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.tagColor(pageTag).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.tagColor(pageTag).withOpacity(0.5)),
                ),
                child: Text(
                  pageTag,
                  style: TextStyle(
                    color: AppColors.tagColor(pageTag),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          // Tag page
          IconButton(
            icon: Icon(
              pageTag != null
                  ? Icons.label_rounded
                  : Icons.label_outline_rounded,
              color: pageTag != null
                  ? AppColors.tagColor(pageTag)
                  : Colors.white60,
            ),
            tooltip: 'Tag this page',
            onPressed: _showPageTagDialog,
          ),
          // Bookmark
          IconButton(
            icon: Icon(
              _isCurrentPageBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_outline_rounded,
              color: _isCurrentPageBookmarked
                  ? AppColors.accent
                  : Colors.white60,
            ),
            tooltip: 'Bookmark page',
            onPressed: _toggleBookmark,
          ),
          // Bookmarks list
          IconButton(
            icon: const Icon(Icons.bookmarks_outlined, color: Colors.white60),
            tooltip: 'All bookmarks',
            onPressed: _showBookmarksList,
          ),
          // Page jump
          IconButton(
            icon: const Icon(Icons.redo_rounded, color: Colors.white60),
            tooltip: 'Jump to page',
            onPressed: _showPageJumpDialog,
          ),
          // Revision mode toggle
          IconButton(
            icon: Icon(
              Icons.menu_book_rounded,
              color: _isRevisionMode
                  ? AppColors.accent
                  : Colors.white60,
            ),
            tooltip: _isRevisionMode
                ? 'Exit revision mode'
                : 'Enter revision mode',
            onPressed: () {
              setState(() => _isRevisionMode = !_isRevisionMode);
              if (_isRevisionMode && _pdf.bookmarks.isNotEmpty) {
                _controller.jumpToPage(_pdf.bookmarks.first);
                _revisionIndex = 0;
              }
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // PDF Viewer
          SfPdfViewer.file(
            File(_pdf.localPath),
            controller: _controller,
            canShowScrollHead: !_isRevisionMode,
            canShowScrollStatus: true,
            onDocumentLoaded: _onDocumentLoaded,
            onPageChanged: _onPageChanged,
          ),

          // Revision mode navigation arrows
          if (_isRevisionMode && _pdf.bookmarks.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 24,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _RevisionNavButton(
                    icon: Icons.skip_previous_rounded,
                    label: 'Prev',
                    onTap: _prevBookmark,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_revisionIndex + 1} / ${_pdf.bookmarks.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _RevisionNavButton(
                    icon: Icons.skip_next_rounded,
                    label: 'Next',
                    onTap: _nextBookmark,
                  ),
                ],
              ),
            ),
        ],
      ),
      // Bottom progress bar
      bottomNavigationBar: Container(
        height: 36,
        color: Colors.black,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: _totalPages > 0
                        ? _currentPage / _totalPages
                        : 0,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.accent),
                    minHeight: 3,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text(
                '$_currentPage / $_totalPages',
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RevisionNavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _RevisionNavButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
