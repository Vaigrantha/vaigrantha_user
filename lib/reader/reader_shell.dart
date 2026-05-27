import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:epub_view/epub_view.dart';
import '../core/models/book.dart';
import '../core/models/bookmark.dart';
import '../providers/library_provider.dart';
import '../providers/reader_provider.dart';
import '../widgets/reader_toolbar.dart';
import 'epub_reader.dart';
import 'pdf_reader.dart';

class ReaderShell extends StatefulWidget {
  final Book book;
  const ReaderShell({super.key, required this.book});

  @override
  State<ReaderShell> createState() => _ReaderShellState();
}

class _ReaderShellState extends State<ReaderShell> {
  bool _showOverlay = true;
  Timer? _overlayTimer;
  double _progress = 0.0;
  String _progressLabel = '0%';
  EpubController? _epubController;

  @override
  void initState() {
    super.initState();
    _loadInitialProgress();
    _scheduleHideOverlay();
    final prefs = context.read<ReaderProvider>().prefs;
    if (prefs.keepScreenOn) WakelockPlus.enable();
  }

  Future<void> _loadInitialProgress() async {
    final book = context.read<LibraryProvider>().bookById(widget.book.id);
    final saved = book?.readingProgress ?? 0.0;
    if (mounted) setState(() => _progress = saved);
  }

  @override
  void dispose() {
    _overlayTimer?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  void _toggleOverlay() {
    setState(() => _showOverlay = !_showOverlay);
    if (_showOverlay) _scheduleHideOverlay();
  }

  void _scheduleHideOverlay() {
    _overlayTimer?.cancel();
    _overlayTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showOverlay = false);
    });
  }

  void _onProgress(double progress, String? cfi) {
    final label = '${(progress * 100).round()}%';
    setState(() {
      _progress = progress;
      _progressLabel = label;
    });
    context.read<ReaderProvider>().updatePosition(widget.book.id, progress, cfi);
    context.read<LibraryProvider>().updateReadingProgress(widget.book.id, progress);
  }

  Future<void> _addBookmark() async {
    final cfi = 'pos_${DateTime.now().millisecondsSinceEpoch}';
    final bookmark = Bookmark(
      id: '${widget.book.id}_$cfi',
      bookId: widget.book.id,
      cfi: cfi,
      excerpt: 'Position: $_progressLabel',
      createdAt: DateTime.now().toUtc(),
    );
    await context.read<ReaderProvider>().addBookmark(bookmark);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bookmark saved'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Color get _backgroundColor {
    switch (context.read<ReaderProvider>().prefs.theme) {
      case ReaderTheme.dark:
        return const Color(0xFF1E1E1E);
      case ReaderTheme.sepia:
        return const Color(0xFFF5E6CA);
      case ReaderTheme.light:
      case ReaderTheme.custom:
        return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final shortTitle = book.title.length > 30
        ? '${book.title.substring(0, 30)}…'
        : book.title;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: GestureDetector(
        onTap: _toggleOverlay,
        child: Stack(
          children: [
            _buildReader(),
            if (_showOverlay) ...[
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ReaderTopBar(
                  title: shortTitle,
                  onBookmarkTap: _addBookmark,
                  onChaptersTap: book.format == BookFormat.epub
                      ? _showChapterList
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: ReaderBottomBar(
                  progress: _progress,
                  progressLabel: _progressLabel,
                  onSeek: (v) {
                    setState(() {
                      _progress = v;
                      _progressLabel = '${(v * 100).round()}%';
                    });
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReader() {
    switch (widget.book.format) {
      case BookFormat.epub:
        return EpubReaderWidget(
          book: widget.book,
          onProgressChanged: _onProgress,
          onControllerReady: (c) => _epubController = c,
        );
      case BookFormat.pdf:
        return PdfReaderWidget(
          book: widget.book,
          onProgressChanged: _onProgress,
        );
      default:
        return const Center(
          child: Text(
            'This format is not yet supported.\nComing in Phase 2.',
            textAlign: TextAlign.center,
          ),
        );
    }
  }

  void _showChapterList() {
    if (_epubController == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        expand: false,
        builder: (ctx, scroll) => EpubViewTableOfContents(
          controller: _epubController!,
        ),
      ),
    );
  }
}
