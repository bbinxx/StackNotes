import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/pdf_item.dart';
import '../../providers/pdf_provider.dart';

class PdfViewerScreen extends ConsumerStatefulWidget {
  final PdfItem pdfItem;
  final bool revisionMode;

  const PdfViewerScreen({
    Key? key,
    required this.pdfItem,
    this.revisionMode = false,
  }) : super(key: key);

  @override
  ConsumerState<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends ConsumerState<PdfViewerScreen> {
  late PdfViewerController _pdfViewerController;
  late PdfItem _currentPdf;

  @override
  void initState() {
    super.initState();
    _pdfViewerController = PdfViewerController();
    _currentPdf = widget.pdfItem;
  }

  @override
  void dispose() {
    _pdfViewerController.dispose();
    super.dispose();
  }

  void _saveLastPage(int pageNumber) {
    if (_currentPdf.lastPage != pageNumber) {
      _currentPdf = _currentPdf.copyWith(lastPage: pageNumber);
      ref.read(pdfProvider.notifier).updatePdf(_currentPdf);
    }
  }

  void _toggleBookmark() {
    final page = _pdfViewerController.pageNumber;
    List<int> updatedBookmarks = List.from(_currentPdf.bookmarks);
    
    if (updatedBookmarks.contains(page)) {
      updatedBookmarks.remove(page);
    } else {
      updatedBookmarks.add(page);
    }
    
    setState(() {
      _currentPdf = _currentPdf.copyWith(bookmarks: updatedBookmarks);
    });
    ref.read(pdfProvider.notifier).updatePdf(_currentPdf);
  }

  @override
  Widget build(BuildContext context) {
    final isBookmarked = _currentPdf.bookmarks.contains(_pdfViewerController.pageNumber);

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentPdf.title),
        actions: [
          IconButton(
            icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: _toggleBookmark,
          ),
          if (widget.revisionMode)
            IconButton(
              icon: const Icon(Icons.menu_book),
              tooltip: 'Revision Bookmarks',
              onPressed: () {
                // Show a dialog or drawer to jump to bookmarks
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Bookmarks'),
                    content: SizedBox(
                      width: double.maxFinite,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _currentPdf.bookmarks.length,
                        itemBuilder: (context, index) {
                          final page = _currentPdf.bookmarks[index];
                          return ListTile(
                            title: Text('Page $page'),
                            onTap: () {
                              _pdfViewerController.jumpToPage(page);
                              Navigator.pop(context);
                            },
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: SfPdfViewer.file(
        File(_currentPdf.localPath),
        controller: _pdfViewerController,
        canShowScrollHead: false,
        canShowScrollStatus: !widget.revisionMode,
        onDocumentLoaded: (PdfDocumentLoadedDetails details) {
          if (_currentPdf.lastPage > 1 && _currentPdf.lastPage <= details.document.pages.count) {
            _pdfViewerController.jumpToPage(_currentPdf.lastPage);
          }
        },
        onPageChanged: (PdfPageChangedDetails details) {
          _saveLastPage(details.newPageNumber);
          setState(() {}); // to update bookmark icon
        },
      ),
    );
  }
}
