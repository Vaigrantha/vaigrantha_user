import 'dart:io';
import 'package:flutter/material.dart';
import 'package:epub_view/epub_view.dart';
import 'package:provider/provider.dart';
import '../core/models/book.dart';
import '../core/services/progress_service.dart';
import '../providers/reader_provider.dart';

class EpubReaderWidget extends StatefulWidget {
  final Book book;
  final void Function(double progress, String? cfi) onProgressChanged;
  final void Function(EpubController controller) onControllerReady;

  const EpubReaderWidget({
    super.key,
    required this.book,
    required this.onProgressChanged,
    required this.onControllerReady,
  });

  @override
  State<EpubReaderWidget> createState() => _EpubReaderWidgetState();
}

class _EpubReaderWidgetState extends State<EpubReaderWidget> {
  EpubController? _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final savedCfi = await ProgressService.getCfi(widget.book.id);
    final controller = EpubController(
      document: EpubDocument.openFile(File(widget.book.path)),
      epubCfi: savedCfi,
    );
    if (!mounted) return;
    widget.onControllerReady(controller);
    setState(() {
      _controller = controller;
      _ready = true;
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready || _controller == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final rp = context.watch<ReaderProvider>();
    final prefs = rp.prefs;

    return EpubView(
      controller: _controller!,
      onDocumentLoaded: (_) {},
      onChapterChanged: (chapter) {
        if (chapter == null) return;
        final cfi = _controller!.generateEpubCfi();
        final progress = chapter.progress / 100.0;
        widget.onProgressChanged(progress, cfi);
      },
      builders: EpubViewBuilders<DefaultBuilderOptions>(
        options: DefaultBuilderOptions(
          textStyle: TextStyle(
            fontSize: prefs.fontSize,
            height: prefs.lineSpacing,
            fontFamily: prefs.fontFamily,
          ),
        ),
        chapterDividerBuilder: (_) => const Divider(),
      ),
    );
  }
}
