import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import '../core/models/book.dart';
import '../core/services/progress_service.dart';

class PdfReaderWidget extends StatefulWidget {
  final Book book;
  final void Function(double progress, String? pageLabel) onProgressChanged;

  const PdfReaderWidget({
    super.key,
    required this.book,
    required this.onProgressChanged,
  });

  @override
  State<PdfReaderWidget> createState() => _PdfReaderWidgetState();
}

class _PdfReaderWidgetState extends State<PdfReaderWidget> {
  PdfControllerPinch? _controller;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final savedCfi = await ProgressService.getCfi(widget.book.id);
    final initialPage = savedCfi != null ? int.tryParse(savedCfi) ?? 1 : 1;

    final controller = PdfControllerPinch(
      document: PdfDocument.openFile(widget.book.path),
      initialPage: initialPage,
    );
    if (!mounted) return;
    setState(() => _controller = controller);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return PdfViewPinch(
      controller: _controller!,
      onDocumentLoaded: (doc) {
        setState(() => _totalPages = doc.pagesCount);
      },
      onPageChanged: (page) {
        final progress = _totalPages > 0 ? page / _totalPages : 0.0;
        widget.onProgressChanged(progress, page.toString());
      },
    );
  }
}
