import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/library_provider.dart';
import '../providers/reader_provider.dart';
import '../core/models/book.dart';
import '../widgets/book_card.dart';
import '../reader/reader_shell.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  _SortMode _sortMode = _SortMode.title;
  bool _isGridView = true;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final books = _filtered(library.books);

    return Scaffold(
      body: Column(
        children: [
          _buildSearchBar(),
          _buildSortBar(books.length),
          Expanded(
            child: books.isEmpty
                ? _buildEmpty(library)
                : _isGridView
                    ? _buildGrid(books, library)
                    : _buildList(books, library),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: library.addBooksFromPicker,
        tooltip: 'Import books',
        child: const Icon(Icons.add),
      ),
    );
  }

  List<Book> _filtered(List<Book> all) {
    var list = all.where((b) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return b.title.toLowerCase().contains(q) ||
          (b.author?.toLowerCase().contains(q) ?? false);
    }).toList();

    switch (_sortMode) {
      case _SortMode.title:
        list.sort((a, b) => a.title.compareTo(b.title));
      case _SortMode.author:
        list.sort((a, b) => (a.author ?? '').compareTo(b.author ?? ''));
      case _SortMode.recent:
        list.sort((a, b) =>
            (b.lastOpened ?? DateTime(2000))
                .compareTo(a.lastOpened ?? DateTime(2000)));
      case _SortMode.progress:
        list.sort((a, b) => b.readingProgress.compareTo(a.readingProgress));
    }
    return list;
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: SearchBar(
        hintText: 'Search books…',
        leading: const Icon(Icons.search),
        onChanged: (v) => setState(() => _query = v),
      ),
    );
  }

  Widget _buildSortBar(int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Text('$count books',
              style: Theme.of(context).textTheme.bodySmall),
          const Spacer(),
          DropdownButton<_SortMode>(
            value: _sortMode,
            underline: const SizedBox.shrink(),
            items: _SortMode.values
                .map((m) => DropdownMenuItem(
                      value: m,
                      child: Text(m.label),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _sortMode = v!),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(List<Book> books, LibraryProvider library) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 160,
        childAspectRatio: 0.62,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: books.length,
      itemBuilder: (ctx, i) => BookCard(
        book: books[i],
        onTap: () => _openBook(ctx, books[i]),
        onLongPress: () => _showBookMenu(ctx, books[i], library),
      ),
    );
  }

  Widget _buildList(List<Book> books, LibraryProvider library) {
    return ListView.separated(
      itemCount: books.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (ctx, i) {
        final b = books[i];
        return ListTile(
          leading: const Icon(Icons.menu_book_rounded),
          title: Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(b.author ?? b.format.name.toUpperCase()),
          trailing: b.readingProgress > 0
              ? Text('${(b.readingProgress * 100).round()}%',
                  style: Theme.of(ctx).textTheme.bodySmall)
              : null,
          onTap: () => _openBook(ctx, b),
          onLongPress: () => _showBookMenu(ctx, b, library),
        );
      },
    );
  }

  Widget _buildEmpty(LibraryProvider library) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.library_books_outlined, size: 64),
          const SizedBox(height: 16),
          const Text('Your library is empty'),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: library.addBooksFromPicker,
            child: const Text('Import books'),
          ),
        ],
      ),
    );
  }

  void _openBook(BuildContext context, Book book) {
    context.read<ReaderProvider>().openBook(book);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReaderShell(book: book)),
    );
  }

  void _showBookMenu(BuildContext context, Book book, LibraryProvider library) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(book.isFavourite
                  ? Icons.favorite
                  : Icons.favorite_border),
              title: Text(
                  book.isFavourite ? 'Remove from favourites' : 'Add to favourites'),
              onTap: () {
                library.toggleFavourite(book.id);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove from library'),
              onTap: () {
                library.removeBook(book.id);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

enum _SortMode {
  title('Title'),
  author('Author'),
  recent('Recent'),
  progress('Progress');

  final String label;
  const _SortMode(this.label);
}
