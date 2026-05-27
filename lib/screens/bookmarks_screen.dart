import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/reader_provider.dart';
import '../providers/library_provider.dart';

class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final readerProvider = context.watch<ReaderProvider>();
    final library = context.watch<LibraryProvider>();
    final bookmarks = readerProvider.bookmarks;

    if (bookmarks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bookmark_border, size: 64),
            SizedBox(height: 16),
            Text('No bookmarks yet'),
            SizedBox(height: 8),
            Text(
              'Tap the bookmark icon while reading to save your place',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: bookmarks.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (ctx, i) {
        final bm = bookmarks[i];
        final book = library.bookById(bm.bookId);
        return ListTile(
          leading: Icon(
            bm.isHighlight ? Icons.highlight : Icons.bookmark,
            color: bm.highlightColor,
          ),
          title: Text(book?.title ?? 'Unknown book',
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: bm.excerpt != null
              ? Text(bm.excerpt!,
                  maxLines: 2, overflow: TextOverflow.ellipsis)
              : null,
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => readerProvider.removeBookmark(bm.id),
          ),
        );
      },
    );
  }
}
