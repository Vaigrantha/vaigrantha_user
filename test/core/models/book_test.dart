import 'package:flutter_test/flutter_test.dart';
import 'package:vaigrantha_user/core/models/book.dart';

void main() {
  group('Book', () {
    test('toJson/fromJson round-trip preserves all fields', () {
      final book = Book(
        id: 'abc123',
        path: '/storage/books/test.epub',
        title: 'Test Book',
        author: 'Test Author',
        coverPath: '/cache/covers/abc123.jpg',
        format: BookFormat.epub,
        readingProgress: 0.42,
        lastOpened: DateTime(2026, 5, 27),
        isFavourite: true,
        tags: ['fiction', 'scifi'],
      );

      final json = book.toJson();
      final restored = Book.fromJson(json);

      expect(restored.id, book.id);
      expect(restored.path, book.path);
      expect(restored.title, book.title);
      expect(restored.author, book.author);
      expect(restored.coverPath, book.coverPath);
      expect(restored.format, book.format);
      expect(restored.readingProgress, book.readingProgress);
      expect(restored.lastOpened, book.lastOpened);
      expect(restored.isFavourite, book.isFavourite);
      expect(restored.tags, book.tags);
    });

    test('fromJson handles missing optional fields', () {
      final json = {
        'id': 'xyz',
        'path': '/books/minimal.pdf',
        'title': 'Minimal',
        'format': 'pdf',
        'readingProgress': 0.0,
        'isFavourite': false,
        'tags': <String>[],
      };
      final book = Book.fromJson(json);
      expect(book.author, isNull);
      expect(book.coverPath, isNull);
      expect(book.lastOpened, isNull);
    });
  });
}
