import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/library_provider.dart';
import '../providers/reader_provider.dart';
import '../widgets/book_card.dart';
import '../reader/reader_shell.dart';

class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favs = context.watch<LibraryProvider>().favourites;

    if (favs.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_border, size: 64),
            SizedBox(height: 16),
            Text('No favourites yet — long-press a book to star it'),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 160,
        childAspectRatio: 0.62,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: favs.length,
      itemBuilder: (ctx, i) => BookCard(
        book: favs[i],
        onTap: () {
          context.read<ReaderProvider>().openBook(favs[i]);
          Navigator.push(
            ctx,
            MaterialPageRoute(builder: (_) => ReaderShell(book: favs[i])),
          );
        },
      ),
    );
  }
}
