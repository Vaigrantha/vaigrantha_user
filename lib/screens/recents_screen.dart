import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/library_provider.dart';
import '../providers/reader_provider.dart';
import '../reader/reader_shell.dart';

class RecentsScreen extends StatelessWidget {
  const RecentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final recents = context.watch<LibraryProvider>().recents;

    if (recents.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 64),
            SizedBox(height: 16),
            Text('No recently opened books'),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: recents.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (ctx, i) {
        final b = recents[i];
        final pct = (b.readingProgress * 100).round();
        return ListTile(
          leading: const Icon(Icons.menu_book_rounded),
          title: Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: LinearProgressIndicator(
            value: b.readingProgress,
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
          ),
          trailing: Text('$pct%'),
          onTap: () {
            context.read<ReaderProvider>().openBook(b);
            Navigator.push(
              ctx,
              MaterialPageRoute(builder: (_) => ReaderShell(book: b)),
            );
          },
        );
      },
    );
  }
}
