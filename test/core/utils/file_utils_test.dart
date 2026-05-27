import 'package:flutter_test/flutter_test.dart';
import 'package:vaigrantha_user/core/models/book.dart';
import 'package:vaigrantha_user/core/utils/file_utils.dart';

void main() {
  group('FileUtils.formatFromPath', () {
    test('detects epub', () {
      expect(FileUtils.formatFromPath('book.epub'), BookFormat.epub);
    });
    test('detects pdf', () {
      expect(FileUtils.formatFromPath('doc.PDF'), BookFormat.pdf);
    });
    test('detects cbz', () {
      expect(FileUtils.formatFromPath('comic.cbz'), BookFormat.cbz);
    });
    test('detects cbr', () {
      expect(FileUtils.formatFromPath('comic.cbr'), BookFormat.cbr);
    });
    test('detects fb2', () {
      expect(FileUtils.formatFromPath('book.fb2'), BookFormat.fb2);
    });
    test('detects mobi', () {
      expect(FileUtils.formatFromPath('book.mobi'), BookFormat.mobi);
    });
    test('returns epub as default for unknown extension', () {
      expect(FileUtils.formatFromPath('unknown.xyz'), BookFormat.epub);
    });
  });

  group('FileUtils.titleFromPath', () {
    test('strips extension and path', () {
      expect(
        FileUtils.titleFromPath('/storage/books/My Great Book.epub'),
        'My Great Book',
      );
    });
    test('handles file name without directory', () {
      expect(FileUtils.titleFromPath('simple.pdf'), 'simple');
    });
  });

  group('FileUtils.bookId', () {
    test('same path gives same id', () {
      const p = '/books/test.epub';
      expect(FileUtils.bookId(p), FileUtils.bookId(p));
    });
    test('different paths give different ids', () {
      expect(
        FileUtils.bookId('/a/book.epub'),
        isNot(FileUtils.bookId('/b/book.epub')),
      );
    });
    test('id is 64 hex chars (SHA256)', () {
      final id = FileUtils.bookId('/books/test.epub');
      expect(id.length, 64);
      expect(RegExp(r'^[0-9a-f]+$').hasMatch(id), isTrue);
    });
  });
}
