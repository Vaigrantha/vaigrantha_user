import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaigrantha_user/core/models/book.dart';
import 'package:vaigrantha_user/core/services/library_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LibraryService', () {
    test('loadBooks returns empty list when no data saved', () async {
      final books = await LibraryService.loadBooks();
      expect(books, isEmpty);
    });

    test('saveBooks then loadBooks round-trips list', () async {
      final books = [
        Book(
          id: 'id1',
          path: '/books/a.epub',
          title: 'Alpha',
          format: BookFormat.epub,
        ),
        Book(
          id: 'id2',
          path: '/books/b.pdf',
          title: 'Beta',
          format: BookFormat.pdf,
          readingProgress: 0.5,
          isFavourite: true,
        ),
      ];

      await LibraryService.saveBooks(books);
      final loaded = await LibraryService.loadBooks();

      expect(loaded.length, 2);
      expect(loaded[0].id, 'id1');
      expect(loaded[0].title, 'Alpha');
      expect(loaded[1].readingProgress, 0.5);
      expect(loaded[1].isFavourite, isTrue);
    });

    test('saveBooks overwrites previous list', () async {
      await LibraryService.saveBooks([
        Book(id: 'old', path: '/old.epub', title: 'Old', format: BookFormat.epub),
      ]);
      await LibraryService.saveBooks([]);
      final loaded = await LibraryService.loadBooks();
      expect(loaded, isEmpty);
    });
  });
}
