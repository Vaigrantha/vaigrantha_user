# Vaigrantha E-Book Reader — Phase 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Upgrade the minimal EPUB prototype into a full-featured persistent e-book reader with auto-scan library, adaptive navigation, PDF support, reader customisation, and bookmarks/highlights.

**Architecture:** Feature-modular Flutter app — `core/` owns models + services, `providers/` own state, `screens/` own UI pages, `reader/` owns format renderers. All screens read from providers; no screen hits disk directly.

**Tech Stack:** Flutter 3.x, provider ^6.1.2, epub_view ^3.2.0, pdfx ^2.6.0, shared_preferences ^2.2.3, file_picker ^8.0.0, path_provider ^2.1.3, permission_handler ^11.3.1, wakelock_plus ^1.2.8, crypto ^3.0.3, path ^1.9.0

---

## File Map

| Action | Path | Responsibility |
|--------|------|----------------|
| Modify | `pubspec.yaml` | add new deps |
| Create | `lib/core/models/book.dart` | Book, BookFormat enum |
| Create | `lib/core/models/bookmark.dart` | Bookmark, ReaderPreferences, ReaderTheme |
| Create | `lib/core/services/library_service.dart` | JSON persist/load books |
| Create | `lib/core/services/progress_service.dart` | save/restore position per book |
| Create | `lib/core/services/scan_service.dart` | background Isolate folder scan |
| Create | `lib/core/utils/file_utils.dart` | format detection, cover extraction |
| Create | `lib/providers/library_provider.dart` | book list, recents, favourites, scan |
| Create | `lib/providers/reader_provider.dart` | active book, prefs, bookmarks |
| Modify | `lib/providers/theme_provider.dart` | no logic change — just wire up |
| Modify | `lib/providers/navigation_provider.dart` | add selectedIndex int |
| Modify | `lib/main.dart` | MultiProvider, ThemeConsumer |
| Rewrite | `lib/screens/home_screen.dart` | adaptive shell (BottomNav / Rail) |
| Create | `lib/screens/library_screen.dart` | book grid, search, sort |
| Create | `lib/screens/recents_screen.dart` | recently opened list |
| Create | `lib/screens/favourites_screen.dart` | starred books |
| Create | `lib/screens/bookmarks_screen.dart` | all bookmarks across library |
| Create | `lib/screens/folder_screen.dart` | scan folders management + manual import |
| Create | `lib/screens/preferences_screen.dart` | theme, font defaults, scan paths |
| Create | `lib/widgets/book_card.dart` | cover + title + progress ring |
| Create | `lib/widgets/reader_toolbar.dart` | animated overlay controls |
| Create | `lib/widgets/font_settings_sheet.dart` | font/theme bottom sheet |
| Rewrite | `lib/reader/reader_shell.dart` | unified reader scaffold |
| Create | `lib/reader/epub_reader.dart` | epub_view + progress callbacks |
| Create | `lib/reader/pdf_reader.dart` | pdfx renderer |
| Rewrite | `test/widget_test.dart` | smoke test for app launch |
| Create | `test/core/models/book_test.dart` | Book serialisation |
| Create | `test/core/services/library_service_test.dart` | persist/load round-trip |
| Create | `test/core/services/progress_service_test.dart` | progress save/load |
| Create | `test/core/utils/file_utils_test.dart` | format detection |

---

## Task 1: Add Dependencies

**Files:**
- Modify: `pubspec.yaml`

- [ ] **Step 1: Add packages**

Replace the `dependencies:` block in `pubspec.yaml` with:

```yaml
dependencies:
  flutter:
    sdk: flutter

  provider: ^6.1.2
  shared_preferences: ^2.2.3
  open_filex: ^4.4.0
  cupertino_icons: ^1.0.8
  epub_view: ^3.2.0
  file_picker: ^8.0.0
  pdfx: ^2.6.0
  path_provider: ^2.1.3
  permission_handler: ^11.3.1
  wakelock_plus: ^1.2.8
  crypto: ^3.0.3
  path: ^1.9.0
```

- [ ] **Step 2: Install**

```bash
cd /Users/nakul/Documents/flutter/applications/vaigrantha_user
flutter pub get
```

Expected: `Got dependencies!` with no errors.

- [ ] **Step 3: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "chore: add phase 1 dependencies"
```

---

## Task 2: Core Models

**Files:**
- Create: `lib/core/models/book.dart`
- Create: `lib/core/models/bookmark.dart`
- Create: `test/core/models/book_test.dart`

- [ ] **Step 1: Create test file**

Create `test/core/models/book_test.dart`:

```dart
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
```

- [ ] **Step 2: Run test to confirm it fails**

```bash
flutter test test/core/models/book_test.dart
```

Expected: compile error — `book.dart` does not exist yet.

- [ ] **Step 3: Create `lib/core/models/book.dart`**

```dart
import 'package:flutter/foundation.dart';

enum BookFormat { epub, pdf, cbz, cbr, fb2, mobi }

@immutable
class Book {
  final String id;
  final String path;
  final String title;
  final String? author;
  final String? coverPath;
  final BookFormat format;
  final double readingProgress;
  final DateTime? lastOpened;
  final bool isFavourite;
  final List<String> tags;

  const Book({
    required this.id,
    required this.path,
    required this.title,
    this.author,
    this.coverPath,
    required this.format,
    this.readingProgress = 0.0,
    this.lastOpened,
    this.isFavourite = false,
    this.tags = const [],
  });

  Book copyWith({
    String? id,
    String? path,
    String? title,
    String? author,
    String? coverPath,
    BookFormat? format,
    double? readingProgress,
    DateTime? lastOpened,
    bool? isFavourite,
    List<String>? tags,
  }) {
    return Book(
      id: id ?? this.id,
      path: path ?? this.path,
      title: title ?? this.title,
      author: author ?? this.author,
      coverPath: coverPath ?? this.coverPath,
      format: format ?? this.format,
      readingProgress: readingProgress ?? this.readingProgress,
      lastOpened: lastOpened ?? this.lastOpened,
      isFavourite: isFavourite ?? this.isFavourite,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'path': path,
    'title': title,
    'author': author,
    'coverPath': coverPath,
    'format': format.name,
    'readingProgress': readingProgress,
    'lastOpened': lastOpened?.toIso8601String(),
    'isFavourite': isFavourite,
    'tags': tags,
  };

  factory Book.fromJson(Map<String, dynamic> json) => Book(
    id: json['id'] as String,
    path: json['path'] as String,
    title: json['title'] as String,
    author: json['author'] as String?,
    coverPath: json['coverPath'] as String?,
    format: BookFormat.values.firstWhere(
      (f) => f.name == json['format'],
      orElse: () => BookFormat.epub,
    ),
    readingProgress: (json['readingProgress'] as num?)?.toDouble() ?? 0.0,
    lastOpened: json['lastOpened'] != null
        ? DateTime.parse(json['lastOpened'] as String)
        : null,
    isFavourite: json['isFavourite'] as bool? ?? false,
    tags: List<String>.from(json['tags'] as List? ?? []),
  );
}
```

- [ ] **Step 4: Create `lib/core/models/bookmark.dart`**

```dart
import 'package:flutter/material.dart';

enum ReaderTheme { light, dark, sepia, custom }

class ReaderPreferences {
  final double fontSize;
  final String fontFamily;
  final double lineSpacing;
  final ReaderTheme theme;
  final Color? customBackground;
  final Color? customForeground;
  final bool keepScreenOn;

  const ReaderPreferences({
    this.fontSize = 18.0,
    this.fontFamily = 'Georgia',
    this.lineSpacing = 1.5,
    this.theme = ReaderTheme.light,
    this.customBackground,
    this.customForeground,
    this.keepScreenOn = true,
  });

  ReaderPreferences copyWith({
    double? fontSize,
    String? fontFamily,
    double? lineSpacing,
    ReaderTheme? theme,
    Color? customBackground,
    Color? customForeground,
    bool? keepScreenOn,
  }) {
    return ReaderPreferences(
      fontSize: fontSize ?? this.fontSize,
      fontFamily: fontFamily ?? this.fontFamily,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      theme: theme ?? this.theme,
      customBackground: customBackground ?? this.customBackground,
      customForeground: customForeground ?? this.customForeground,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    );
  }

  Map<String, dynamic> toJson() => {
    'fontSize': fontSize,
    'fontFamily': fontFamily,
    'lineSpacing': lineSpacing,
    'theme': theme.name,
    'customBackground': customBackground?.value,
    'customForeground': customForeground?.value,
    'keepScreenOn': keepScreenOn,
  };

  factory ReaderPreferences.fromJson(Map<String, dynamic> json) =>
      ReaderPreferences(
        fontSize: (json['fontSize'] as num?)?.toDouble() ?? 18.0,
        fontFamily: json['fontFamily'] as String? ?? 'Georgia',
        lineSpacing: (json['lineSpacing'] as num?)?.toDouble() ?? 1.5,
        theme: ReaderTheme.values.firstWhere(
          (t) => t.name == json['theme'],
          orElse: () => ReaderTheme.light,
        ),
        customBackground: json['customBackground'] != null
            ? Color(json['customBackground'] as int)
            : null,
        customForeground: json['customForeground'] != null
            ? Color(json['customForeground'] as int)
            : null,
        keepScreenOn: json['keepScreenOn'] as bool? ?? true,
      );
}

class Bookmark {
  final String id;
  final String bookId;
  final String cfi;
  final String? excerpt;
  final String? note;
  final DateTime createdAt;
  final bool isHighlight;
  final int? highlightColorValue;

  const Bookmark({
    required this.id,
    required this.bookId,
    required this.cfi,
    this.excerpt,
    this.note,
    required this.createdAt,
    this.isHighlight = false,
    this.highlightColorValue,
  });

  Color? get highlightColor => highlightColorValue != null
      ? Color(highlightColorValue!)
      : null;

  Map<String, dynamic> toJson() => {
    'id': id,
    'bookId': bookId,
    'cfi': cfi,
    'excerpt': excerpt,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
    'isHighlight': isHighlight,
    'highlightColorValue': highlightColorValue,
  };

  factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
    id: json['id'] as String,
    bookId: json['bookId'] as String,
    cfi: json['cfi'] as String,
    excerpt: json['excerpt'] as String?,
    note: json['note'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    isHighlight: json['isHighlight'] as bool? ?? false,
    highlightColorValue: json['highlightColorValue'] as int?,
  );
}
```

- [ ] **Step 5: Run tests**

```bash
flutter test test/core/models/book_test.dart
```

Expected: 2 tests pass.

- [ ] **Step 6: Commit**

```bash
git add lib/core/models/ test/core/models/
git commit -m "feat: add Book and Bookmark core models with JSON serialisation"
```

---

## Task 3: File Utils

**Files:**
- Create: `lib/core/utils/file_utils.dart`
- Create: `test/core/utils/file_utils_test.dart`

- [ ] **Step 1: Write tests**

Create `test/core/utils/file_utils_test.dart`:

```dart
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
```

- [ ] **Step 2: Run to confirm failure**

```bash
flutter test test/core/utils/file_utils_test.dart
```

Expected: compile error.

- [ ] **Step 3: Create `lib/core/utils/file_utils.dart`**

```dart
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:path/path.dart' as p;
import '../models/book.dart';

class FileUtils {
  static const _supportedExtensions = {
    'epub': BookFormat.epub,
    'pdf': BookFormat.pdf,
    'cbz': BookFormat.cbz,
    'cbr': BookFormat.cbr,
    'fb2': BookFormat.fb2,
    'mobi': BookFormat.mobi,
    'azw': BookFormat.mobi,
    'azw3': BookFormat.mobi,
  };

  static BookFormat formatFromPath(String filePath) {
    final ext = p.extension(filePath).replaceFirst('.', '').toLowerCase();
    return _supportedExtensions[ext] ?? BookFormat.epub;
  }

  static String titleFromPath(String filePath) {
    return p.basenameWithoutExtension(filePath);
  }

  static String bookId(String filePath) {
    final bytes = utf8.encode(filePath);
    return sha256.convert(bytes).toString();
  }

  static bool isSupportedFile(String filePath) {
    final ext = p.extension(filePath).replaceFirst('.', '').toLowerCase();
    return _supportedExtensions.containsKey(ext);
  }
}
```

- [ ] **Step 4: Run tests**

```bash
flutter test test/core/utils/file_utils_test.dart
```

Expected: all 9 tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/core/utils/ test/core/utils/
git commit -m "feat: add FileUtils for format detection and book ID generation"
```

---

## Task 4: Library Service

**Files:**
- Create: `lib/core/services/library_service.dart`
- Create: `test/core/services/library_service_test.dart`

- [ ] **Step 1: Write tests**

Create `test/core/services/library_service_test.dart`:

```dart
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
```

- [ ] **Step 2: Run to confirm failure**

```bash
flutter test test/core/services/library_service_test.dart
```

Expected: compile error.

- [ ] **Step 3: Create `lib/core/services/library_service.dart`**

```dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/book.dart';

class LibraryService {
  static const _key = 'library_books';

  static Future<List<Book>> loadBooks() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_key);
    if (jsonString == null) return [];
    final list = jsonDecode(jsonString) as List<dynamic>;
    return list
        .map((e) => Book.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> saveBooks(List<Book> books) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(books.map((b) => b.toJson()).toList());
    await prefs.setString(_key, jsonString);
  }
}
```

- [ ] **Step 4: Run tests**

```bash
flutter test test/core/services/library_service_test.dart
```

Expected: 3 tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/core/services/library_service.dart test/core/services/
git commit -m "feat: add LibraryService for persistent book list storage"
```

---

## Task 5: Progress Service

**Files:**
- Create: `lib/core/services/progress_service.dart`
- Create: `test/core/services/progress_service_test.dart`

- [ ] **Step 1: Write tests**

Create `test/core/services/progress_service_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaigrantha_user/core/services/progress_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ProgressService', () {
    test('getProgress returns 0.0 when nothing saved', () async {
      final p = await ProgressService.getProgress('book123');
      expect(p, 0.0);
    });

    test('saveProgress then getProgress returns saved value', () async {
      await ProgressService.saveProgress('book123', 0.75);
      final p = await ProgressService.getProgress('book123');
      expect(p, 0.75);
    });

    test('getCfi returns null when nothing saved', () async {
      final cfi = await ProgressService.getCfi('book123');
      expect(cfi, isNull);
    });

    test('saveCfi then getCfi returns saved value', () async {
      await ProgressService.saveCfi('book123', 'epubcfi(/6/4[chap01]!/4/2/1:0)');
      final cfi = await ProgressService.getCfi('book123');
      expect(cfi, 'epubcfi(/6/4[chap01]!/4/2/1:0)');
    });

    test('different book IDs are isolated', () async {
      await ProgressService.saveProgress('bookA', 0.3);
      await ProgressService.saveProgress('bookB', 0.9);
      expect(await ProgressService.getProgress('bookA'), 0.3);
      expect(await ProgressService.getProgress('bookB'), 0.9);
    });
  });
}
```

- [ ] **Step 2: Run to confirm failure**

```bash
flutter test test/core/services/progress_service_test.dart
```

- [ ] **Step 3: Create `lib/core/services/progress_service.dart`**

```dart
import 'package:shared_preferences/shared_preferences.dart';

class ProgressService {
  static String _progressKey(String bookId) => 'progress_pct_$bookId';
  static String _cfiKey(String bookId) => 'progress_cfi_$bookId';

  static Future<double> getProgress(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_progressKey(bookId)) ?? 0.0;
  }

  static Future<void> saveProgress(String bookId, double progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_progressKey(bookId), progress.clamp(0.0, 1.0));
  }

  static Future<String?> getCfi(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cfiKey(bookId));
  }

  static Future<void> saveCfi(String bookId, String cfi) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cfiKey(bookId), cfi);
  }
}
```

- [ ] **Step 4: Run tests**

```bash
flutter test test/core/services/progress_service_test.dart
```

Expected: 5 tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/core/services/progress_service.dart test/core/services/progress_service_test.dart
git commit -m "feat: add ProgressService for per-book reading position persistence"
```

---

## Task 6: Scan Service

**Files:**
- Create: `lib/core/services/scan_service.dart`

> Note: Isolate code cannot be unit-tested with SharedPreferences mocks. Manual integration test via the UI is sufficient.

- [ ] **Step 1: Create `lib/core/services/scan_service.dart`**

```dart
import 'dart:io';
import 'dart:isolate';
import '../models/book.dart';
import '../utils/file_utils.dart';

class ScanMessage {
  final List<String> folders;
  final SendPort sendPort;
  const ScanMessage(this.folders, this.sendPort);
}

class ScanResult {
  final List<Book> books;
  final bool isDone;
  const ScanResult(this.books, {this.isDone = false});
}

class ScanService {
  static Future<void> scanFolders({
    required List<String> folders,
    required void Function(List<Book> found) onBatchFound,
    required void Function() onComplete,
  }) async {
    final receivePort = ReceivePort();
    await Isolate.spawn(_scanIsolate, ScanMessage(folders, receivePort.sendPort));

    receivePort.listen((message) {
      if (message is ScanResult) {
        if (message.isDone) {
          receivePort.close();
          onComplete();
        } else {
          onBatchFound(message.books);
        }
      }
    });
  }

  static void _scanIsolate(ScanMessage message) async {
    final batch = <Book>[];

    for (final folder in message.folders) {
      final dir = Directory(folder);
      if (!dir.existsSync()) continue;

      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final path = entity.path;
        if (!FileUtils.isSupportedFile(path)) continue;

        final book = Book(
          id: FileUtils.bookId(path),
          path: path,
          title: FileUtils.titleFromPath(path),
          format: FileUtils.formatFromPath(path),
        );
        batch.add(book);

        if (batch.length >= 20) {
          message.sendPort.send(ScanResult(List.from(batch)));
          batch.clear();
        }
      }
    }

    if (batch.isNotEmpty) {
      message.sendPort.send(ScanResult(List.from(batch)));
    }
    message.sendPort.send(const ScanResult([], isDone: true));
  }
}
```

- [ ] **Step 2: Commit**

```bash
git add lib/core/services/scan_service.dart
git commit -m "feat: add ScanService — background Isolate folder scanner"
```

---

## Task 7: LibraryProvider

**Files:**
- Create: `lib/providers/library_provider.dart`

- [ ] **Step 1: Create `lib/providers/library_provider.dart`**

```dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models/book.dart';
import '../core/services/library_service.dart';
import '../core/services/progress_service.dart';
import '../core/services/scan_service.dart';
import '../core/utils/file_utils.dart';

class LibraryProvider extends ChangeNotifier {
  List<Book> _books = [];
  bool _isScanning = false;
  double _scanProgress = 0.0;
  List<String> _scanFolders = [];

  List<Book> get books => List.unmodifiable(_books);
  bool get isScanning => _isScanning;
  double get scanProgress => _scanProgress;
  List<String> get scanFolders => List.unmodifiable(_scanFolders);

  List<Book> get recents {
    final sorted = _books
        .where((b) => b.lastOpened != null)
        .toList()
      ..sort((a, b) => b.lastOpened!.compareTo(a.lastOpened!));
    return sorted.take(20).toList();
  }

  List<Book> get favourites =>
      _books.where((b) => b.isFavourite).toList();

  LibraryProvider() {
    _init();
  }

  Future<void> _init() async {
    _books = await LibraryService.loadBooks();
    final prefs = await SharedPreferences.getInstance();
    _scanFolders = prefs.getStringList('scan_folders') ?? [];
    // refresh progress from ProgressService
    for (var i = 0; i < _books.length; i++) {
      final p = await ProgressService.getProgress(_books[i].id);
      _books[i] = _books[i].copyWith(readingProgress: p);
    }
    notifyListeners();
  }

  Future<void> addBooksFromPicker() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub', 'pdf', 'cbz', 'cbr', 'fb2', 'mobi', 'azw', 'azw3'],
      allowMultiple: true,
    );
    if (result == null) return;

    final newBooks = result.paths
        .whereType<String>()
        .where((path) => FileUtils.isSupportedFile(path))
        .where((path) => _books.every((b) => b.id != FileUtils.bookId(path)))
        .map((path) => Book(
              id: FileUtils.bookId(path),
              path: path,
              title: FileUtils.titleFromPath(path),
              format: FileUtils.formatFromPath(path),
            ))
        .toList();

    if (newBooks.isEmpty) return;
    _books = [..._books, ...newBooks];
    await LibraryService.saveBooks(_books);
    notifyListeners();
  }

  Future<void> updateReadingProgress(String bookId, double progress) async {
    final idx = _books.indexWhere((b) => b.id == bookId);
    if (idx == -1) return;
    _books[idx] = _books[idx].copyWith(
      readingProgress: progress,
      lastOpened: DateTime.now(),
    );
    await ProgressService.saveProgress(bookId, progress);
    await LibraryService.saveBooks(_books);
    notifyListeners();
  }

  Future<void> toggleFavourite(String bookId) async {
    final idx = _books.indexWhere((b) => b.id == bookId);
    if (idx == -1) return;
    _books[idx] = _books[idx].copyWith(isFavourite: !_books[idx].isFavourite);
    await LibraryService.saveBooks(_books);
    notifyListeners();
  }

  Future<void> removeBook(String bookId) async {
    _books.removeWhere((b) => b.id == bookId);
    await LibraryService.saveBooks(_books);
    notifyListeners();
  }

  Future<void> addScanFolder(String folder) async {
    if (_scanFolders.contains(folder)) return;
    _scanFolders = [..._scanFolders, folder];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('scan_folders', _scanFolders);
    notifyListeners();
  }

  Future<void> removeScanFolder(String folder) async {
    _scanFolders = _scanFolders.where((f) => f != folder).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('scan_folders', _scanFolders);
    notifyListeners();
  }

  Future<void> runScan() async {
    if (_isScanning || _scanFolders.isEmpty) return;
    _isScanning = true;
    _scanProgress = 0.0;
    notifyListeners();

    await ScanService.scanFolders(
      folders: _scanFolders,
      onBatchFound: (found) {
        final existingIds = _books.map((b) => b.id).toSet();
        final newOnes = found.where((b) => !existingIds.contains(b.id)).toList();
        if (newOnes.isEmpty) return;
        _books = [..._books, ...newOnes];
        LibraryService.saveBooks(_books);
        notifyListeners();
      },
      onComplete: () async {
        _isScanning = false;
        _scanProgress = 1.0;
        await LibraryService.saveBooks(_books);
        notifyListeners();
      },
    );
  }

  Book? bookById(String id) {
    try {
      return _books.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }
}
```

- [ ] **Step 2: Commit**

```bash
git add lib/providers/library_provider.dart
git commit -m "feat: add LibraryProvider — persistent book list, scan, favourites, recents"
```

---

## Task 8: ReaderProvider

**Files:**
- Create: `lib/providers/reader_provider.dart`
- Modify: `lib/providers/navigation_provider.dart`

- [ ] **Step 1: Update `navigation_provider.dart`** — add `selectedIndex`

Replace the entire file with:

```dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NavigationProvider extends ChangeNotifier {
  List<String> _selectedTabs = ['Library', 'Recent', 'Favourites', 'Bookmarks', 'Folder', 'Preferences'];
  int _selectedIndex = 0;

  List<String> get selectedTabs => List.unmodifiable(_selectedTabs);
  int get selectedIndex => _selectedIndex;

  NavigationProvider() {
    _loadSelectedTabs();
  }

  void setIndex(int index) {
    _selectedIndex = index.clamp(0, _selectedTabs.length - 1);
    notifyListeners();
  }

  Future<void> _loadSelectedTabs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('selectedTabs');
    if (saved != null && saved.isNotEmpty) {
      _selectedTabs = saved;
    }
    notifyListeners();
  }

  Future<void> _saveSelectedTabs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('selectedTabs', _selectedTabs);
  }

  void updateTabs(List<String> newTabs) {
    _selectedTabs = newTabs;
    _selectedIndex = 0;
    _saveSelectedTabs();
    notifyListeners();
  }

  void toggleTab(String tab) {
    if (_selectedTabs.contains(tab)) {
      if (_selectedTabs.length <= 2) return; // keep at least 2 tabs
      _selectedTabs = List.from(_selectedTabs)..remove(tab);
    } else {
      _selectedTabs = [..._selectedTabs, tab];
    }
    _selectedIndex = _selectedIndex.clamp(0, _selectedTabs.length - 1);
    _saveSelectedTabs();
    notifyListeners();
  }
}
```

- [ ] **Step 2: Create `lib/providers/reader_provider.dart`**

```dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../core/models/book.dart';
import '../core/models/bookmark.dart';
import '../core/services/progress_service.dart';

class ReaderProvider extends ChangeNotifier {
  Book? _activeBook;
  ReaderPreferences _prefs = const ReaderPreferences();
  List<Bookmark> _bookmarks = [];
  Timer? _debounce;

  Book? get activeBook => _activeBook;
  ReaderPreferences get prefs => _prefs;
  List<Bookmark> get bookmarks => List.unmodifiable(_bookmarks);

  List<Bookmark> bookmarksForBook(String bookId) =>
      _bookmarks.where((b) => b.bookId == bookId && !b.isHighlight).toList();

  List<Bookmark> highlightsForBook(String bookId) =>
      _bookmarks.where((b) => b.bookId == bookId && b.isHighlight).toList();

  ReaderProvider() {
    _loadPrefs();
    _loadBookmarks();
  }

  Future<void> openBook(Book book) async {
    _activeBook = book;
    notifyListeners();
  }

  void updatePosition(String bookId, double progress, String? cfi) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      ProgressService.saveProgress(bookId, progress);
      if (cfi != null) ProgressService.saveCfi(bookId, cfi);
    });
  }

  void updatePrefs(ReaderPreferences newPrefs) {
    _prefs = newPrefs;
    _savePrefs();
    notifyListeners();
  }

  Future<void> addBookmark(Bookmark bookmark) async {
    _bookmarks = [..._bookmarks, bookmark];
    await _saveBookmarks();
    notifyListeners();
  }

  Future<void> removeBookmark(String bookmarkId) async {
    _bookmarks = _bookmarks.where((b) => b.id != bookmarkId).toList();
    await _saveBookmarks();
    notifyListeners();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('reader_prefs');
    if (json != null) {
      _prefs = ReaderPreferences.fromJson(
          jsonDecode(json) as Map<String, dynamic>);
    }
    notifyListeners();
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('reader_prefs', jsonEncode(_prefs.toJson()));
  }

  Future<void> _loadBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('bookmarks');
    if (json != null) {
      final list = jsonDecode(json) as List<dynamic>;
      _bookmarks =
          list.map((e) => Bookmark.fromJson(e as Map<String, dynamic>)).toList();
    }
    notifyListeners();
  }

  Future<void> _saveBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'bookmarks', jsonEncode(_bookmarks.map((b) => b.toJson()).toList()));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
```

- [ ] **Step 3: Commit**

```bash
git add lib/providers/reader_provider.dart lib/providers/navigation_provider.dart
git commit -m "feat: add ReaderProvider and update NavigationProvider with selectedIndex"
```

---

## Task 9: Wire Main.dart

**Files:**
- Modify: `lib/main.dart`

- [ ] **Step 1: Rewrite `lib/main.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/theme_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/library_provider.dart';
import 'providers/reader_provider.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => LibraryProvider()),
        ChangeNotifierProvider(create: (_) => ReaderProvider()),
      ],
      child: const VaiGranthaApp(),
    ),
  );
}

class VaiGranthaApp extends StatelessWidget {
  const VaiGranthaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    return MaterialApp(
      title: 'VaiGrantha',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF6750A4),
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF6750A4),
        brightness: Brightness.dark,
      ),
      home: const HomeScreen(),
    );
  }
}
```

- [ ] **Step 2: Run app to verify it launches**

```bash
flutter run -d <device>
```

Expected: app opens, shows the HomeScreen (still the old one). No crash.

- [ ] **Step 3: Commit**

```bash
git add lib/main.dart
git commit -m "feat: wire MultiProvider and themed MaterialApp in main.dart"
```

---

## Task 10: BookCard Widget

**Files:**
- Create: `lib/widgets/book_card.dart`

- [ ] **Step 1: Create `lib/widgets/book_card.dart`**

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import '../core/models/book.dart';

class BookCard extends StatelessWidget {
  final Book book;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const BookCard({
    super.key,
    required this.book,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildCover(colorScheme),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: _buildProgressBar(colorScheme),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: _buildFormatChip(colorScheme),
                  ),
                  if (book.isFavourite)
                    Positioned(
                      top: 4,
                      left: 4,
                      child: Icon(Icons.favorite,
                          color: colorScheme.error, size: 18),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: Text(
                book.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            if (book.author != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                child: Text(
                  book.author!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCover(ColorScheme colorScheme) {
    if (book.coverPath != null) {
      final file = File(book.coverPath!);
      if (file.existsSync()) {
        return Image.file(file, fit: BoxFit.cover);
      }
    }
    return Container(
      color: colorScheme.secondaryContainer,
      child: Center(
        child: Icon(
          Icons.menu_book_rounded,
          size: 48,
          color: colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }

  Widget _buildProgressBar(ColorScheme colorScheme) {
    if (book.readingProgress <= 0) return const SizedBox.shrink();
    return LinearProgressIndicator(
      value: book.readingProgress,
      minHeight: 3,
      backgroundColor: Colors.transparent,
      valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
    );
  }

  Widget _buildFormatChip(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        book.format.name.toUpperCase(),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Commit**

```bash
git add lib/widgets/book_card.dart
git commit -m "feat: add BookCard widget with cover, progress bar and format chip"
```

---

## Task 11: Tab Screens

**Files:**
- Create: `lib/screens/library_screen.dart`
- Create: `lib/screens/recents_screen.dart`
- Create: `lib/screens/favourites_screen.dart`
- Create: `lib/screens/bookmarks_screen.dart`
- Create: `lib/screens/folder_screen.dart`
- Create: `lib/screens/preferences_screen.dart`

- [ ] **Step 1: Create `lib/screens/library_screen.dart`**

```dart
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
```

- [ ] **Step 2: Create `lib/screens/recents_screen.dart`**

```dart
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
```

- [ ] **Step 3: Create `lib/screens/favourites_screen.dart`**

```dart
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
```

- [ ] **Step 4: Create `lib/screens/bookmarks_screen.dart`**

```dart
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
```

- [ ] **Step 5: Create `lib/screens/folder_screen.dart`**

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/library_provider.dart';

class FolderScreen extends StatelessWidget {
  const FolderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Scan Folders',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (library.isScanning)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  FilledButton.tonal(
                    onPressed: library.scanFolders.isEmpty
                        ? null
                        : library.runScan,
                    child: const Text('Scan now'),
                  ),
              ],
            ),
          ),
          if (library.scanFolders.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.folder_open, size: 64),
                    const SizedBox(height: 16),
                    const Text('No scan folders added'),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () => _addFolder(context, library),
                      child: const Text('Add folder'),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: library.scanFolders.length,
                itemBuilder: (ctx, i) {
                  final folder = library.scanFolders[i];
                  return ListTile(
                    leading: const Icon(Icons.folder),
                    title: Text(folder, maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => library.removeScanFolder(folder),
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add scan folder'),
                onPressed: () => _addFolder(context, library),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addFolder(BuildContext context, LibraryProvider library) async {
    String? folder;
    if (Platform.isAndroid || Platform.isIOS) {
      folder = await FilePicker.platform.getDirectoryPath();
    } else {
      folder = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Select books folder',
      );
    }
    if (folder != null) {
      await library.addScanFolder(folder);
    }
  }
}
```

- [ ] **Step 6: Create `lib/screens/preferences_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/reader_provider.dart';
import '../core/models/bookmark.dart';
import '../widgets/dialogue.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final readerProvider = context.watch<ReaderProvider>();
    final prefs = readerProvider.prefs;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionHeader(context, 'Appearance'),
        _themeCard(context, themeProvider),
        const SizedBox(height: 16),
        _sectionHeader(context, 'Default Reader Settings'),
        _readerPrefsCard(context, prefs, readerProvider),
        const SizedBox(height: 16),
        _sectionHeader(context, 'Navigation'),
        Card(
          child: ListTile(
            leading: const Icon(Icons.tab),
            title: const Text('Customise tabs'),
            subtitle: const Text('Choose which tabs appear in the nav bar'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showDialog(
              context: context,
              builder: (_) => const NavigationSelectionDialog(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              )),
    );
  }

  Widget _themeCard(BuildContext context, ThemeProvider tp) {
    return Card(
      child: Column(
        children: [
          RadioListTile<ThemeMode>(
            title: const Text('System default'),
            value: ThemeMode.system,
            groupValue: tp.themeMode,
            onChanged: (v) => tp.setTheme(v!),
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Light'),
            value: ThemeMode.light,
            groupValue: tp.themeMode,
            onChanged: (v) => tp.setTheme(v!),
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Dark'),
            value: ThemeMode.dark,
            groupValue: tp.themeMode,
            onChanged: (v) => tp.setTheme(v!),
          ),
        ],
      ),
    );
  }

  Widget _readerPrefsCard(BuildContext context, ReaderPreferences prefs,
      ReaderProvider rp) {
    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Font size'),
            subtitle: Slider(
              value: prefs.fontSize,
              min: 12,
              max: 32,
              divisions: 20,
              label: prefs.fontSize.round().toString(),
              onChanged: (v) => rp.updatePrefs(prefs.copyWith(fontSize: v)),
            ),
          ),
          ListTile(
            title: const Text('Line spacing'),
            subtitle: Slider(
              value: prefs.lineSpacing,
              min: 1.0,
              max: 2.5,
              divisions: 15,
              label: prefs.lineSpacing.toStringAsFixed(1),
              onChanged: (v) => rp.updatePrefs(prefs.copyWith(lineSpacing: v)),
            ),
          ),
          SwitchListTile(
            title: const Text('Keep screen on while reading'),
            value: prefs.keepScreenOn,
            onChanged: (v) => rp.updatePrefs(prefs.copyWith(keepScreenOn: v)),
          ),
          ListTile(
            title: const Text('Reader theme'),
            subtitle: SegmentedButton<ReaderTheme>(
              segments: const [
                ButtonSegment(value: ReaderTheme.light, label: Text('Light')),
                ButtonSegment(value: ReaderTheme.dark, label: Text('Dark')),
                ButtonSegment(value: ReaderTheme.sepia, label: Text('Sepia')),
              ],
              selected: {prefs.theme},
              onSelectionChanged: (s) =>
                  rp.updatePrefs(prefs.copyWith(theme: s.first)),
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 7: Commit**

```bash
git add lib/screens/
git commit -m "feat: add all 6 tab screens (library, recents, favourites, bookmarks, folder, preferences)"
```

---

## Task 12: FontSettingsSheet + ReaderToolbar

**Files:**
- Create: `lib/widgets/font_settings_sheet.dart`
- Create: `lib/widgets/reader_toolbar.dart`

- [ ] **Step 1: Create `lib/widgets/font_settings_sheet.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/reader_provider.dart';
import '../core/models/bookmark.dart';

class FontSettingsSheet extends StatelessWidget {
  const FontSettingsSheet({super.key});

  static const _fonts = [
    'Georgia',
    'Merriweather',
    'Times New Roman',
    'Arial',
    'Verdana',
  ];

  @override
  Widget build(BuildContext context) {
    final rp = context.watch<ReaderProvider>();
    final prefs = rp.prefs;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Font Size: ${prefs.fontSize.round()}pt',
                style: Theme.of(context).textTheme.labelLarge),
            Slider(
              value: prefs.fontSize,
              min: 12,
              max: 32,
              divisions: 20,
              label: prefs.fontSize.round().toString(),
              onChanged: (v) => rp.updatePrefs(prefs.copyWith(fontSize: v)),
            ),
            Text('Line Spacing: ${prefs.lineSpacing.toStringAsFixed(1)}',
                style: Theme.of(context).textTheme.labelLarge),
            Slider(
              value: prefs.lineSpacing,
              min: 1.0,
              max: 2.5,
              divisions: 15,
              label: prefs.lineSpacing.toStringAsFixed(1),
              onChanged: (v) => rp.updatePrefs(prefs.copyWith(lineSpacing: v)),
            ),
            Text('Font', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _fonts
                  .map((f) => ChoiceChip(
                        label: Text(f),
                        selected: prefs.fontFamily == f,
                        onSelected: (_) =>
                            rp.updatePrefs(prefs.copyWith(fontFamily: f)),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            Text('Theme', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                _themeButton(context, rp, prefs, ReaderTheme.light,
                    Colors.white, Colors.black, 'Light'),
                const SizedBox(width: 8),
                _themeButton(context, rp, prefs, ReaderTheme.sepia,
                    const Color(0xFFF5E6CA), Colors.black87, 'Sepia'),
                const SizedBox(width: 8),
                _themeButton(context, rp, prefs, ReaderTheme.dark,
                    const Color(0xFF1E1E1E), Colors.white, 'Dark'),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _themeButton(
    BuildContext context,
    ReaderProvider rp,
    ReaderPreferences prefs,
    ReaderTheme theme,
    Color bg,
    Color fg,
    String label,
  ) {
    final isSelected = prefs.theme == theme;
    return Expanded(
      child: GestureDetector(
        onTap: () => rp.updatePrefs(prefs.copyWith(theme: theme)),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey.shade400,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                    color: fg,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal)),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Create `lib/widgets/reader_toolbar.dart`**

```dart
import 'package:flutter/material.dart';
import 'font_settings_sheet.dart';

class ReaderTopBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback onBookmarkTap;
  final VoidCallback? onChaptersTap;

  const ReaderTopBar({
    super.key,
    required this.title,
    required this.onBookmarkTap,
    this.onChaptersTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        if (onChaptersTap != null)
          IconButton(
            icon: const Icon(Icons.format_list_bulleted),
            tooltip: 'Chapters',
            onPressed: onChaptersTap,
          ),
        IconButton(
          icon: const Icon(Icons.bookmark_add_outlined),
          tooltip: 'Add bookmark',
          onPressed: onBookmarkTap,
        ),
      ],
    );
  }
}

class ReaderBottomBar extends StatelessWidget {
  final double progress;
  final String progressLabel;
  final ValueChanged<double> onSeek;

  const ReaderBottomBar({
    super.key,
    required this.progress,
    required this.progressLabel,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Text(progressLabel,
                style: Theme.of(context).textTheme.bodySmall),
            Expanded(
              child: Slider(
                value: progress.clamp(0.0, 1.0),
                onChanged: onSeek,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.text_fields),
              tooltip: 'Font settings',
              onPressed: () => showModalBottomSheet(
                context: context,
                builder: (_) => const FontSettingsSheet(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: Commit**

```bash
git add lib/widgets/font_settings_sheet.dart lib/widgets/reader_toolbar.dart
git commit -m "feat: add FontSettingsSheet and ReaderToolbar overlay widgets"
```

---

## Task 13: EPUB Reader + PDF Reader

**Files:**
- Create: `lib/reader/epub_reader.dart`
- Create: `lib/reader/pdf_reader.dart`

- [ ] **Step 1: Create `lib/reader/epub_reader.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:epub_view/epub_view.dart';
import '../core/models/book.dart';
import '../core/models/bookmark.dart';
import '../core/services/progress_service.dart';
import '../providers/reader_provider.dart';
import 'package:provider/provider.dart';
import 'dart:io';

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
  late EpubController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final savedCfi = await ProgressService.getCfi(widget.book.id);
    _controller = EpubController(
      document: EpubDocument.openFile(File(widget.book.path)),
      epubCfi: savedCfi,
    );
    widget.onControllerReady(_controller);
    setState(() => _ready = true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Center(child: CircularProgressIndicator());
    }

    final rp = context.watch<ReaderProvider>();
    final prefs = rp.prefs;

    return EpubView(
      controller: _controller,
      onDocumentLoaded: (_) {},
      onChapterChanged: (chapter) {
        if (chapter == null) return;
        final cfi = chapter.startPage?.epubCfi;
        widget.onProgressChanged(0.0, cfi);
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
```

- [ ] **Step 2: Create `lib/reader/pdf_reader.dart`**

```dart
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
```

- [ ] **Step 3: Commit**

```bash
git add lib/reader/epub_reader.dart lib/reader/pdf_reader.dart
git commit -m "feat: add EpubReaderWidget and PdfReaderWidget with progress callbacks"
```

---

## Task 14: Reader Shell

**Files:**
- Create: `lib/reader/reader_shell.dart`
- Delete: `lib/screens/reader_view.dart` (replaced)

- [ ] **Step 1: Create `lib/reader/reader_shell.dart`**

```dart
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
    final saved = await context
        .read<LibraryProvider>()
        .bookById(widget.book.id)
        ?.readingProgress ?? 0.0;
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
      id: '${widget.book.id}_${cfi}',
      bookId: widget.book.id,
      cfi: cfi,
      excerpt: 'Position: $_progressLabel',
      createdAt: DateTime.now(),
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
          child: Text('This format is not yet supported.\nComing in Phase 2.'),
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
```

- [ ] **Step 2: Remove old reader_view.dart**

```bash
rm /Users/nakul/Documents/flutter/applications/vaigrantha_user/lib/screens/reader_view.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/reader/reader_shell.dart
git rm lib/screens/reader_view.dart
git commit -m "feat: add ReaderShell with tap-to-toggle overlay, wakelock, EPUB+PDF dispatch"
```

---

## Task 15: Adaptive Home Shell

**Files:**
- Rewrite: `lib/screens/home_screen.dart`

- [ ] **Step 1: Rewrite `lib/screens/home_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/navigation_provider.dart';
import 'library_screen.dart';
import 'recents_screen.dart';
import 'favourites_screen.dart';
import 'bookmarks_screen.dart';
import 'folder_screen.dart';
import 'preferences_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _allScreens = {
    'Library': LibraryScreen(),
    'Recent': RecentsScreen(),
    'Favourites': FavouritesScreen(),
    'Bookmarks': BookmarksScreen(),
    'Folder': FolderScreen(),
    'Preferences': PreferencesScreen(),
  };

  static const _allIcons = {
    'Library': Icons.library_books,
    'Recent': Icons.history,
    'Favourites': Icons.favorite,
    'Bookmarks': Icons.bookmark,
    'Folder': Icons.folder,
    'Preferences': Icons.settings,
  };

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavigationProvider>();
    final tabs = nav.selectedTabs;
    final idx = nav.selectedIndex;
    final currentTab = tabs.isNotEmpty ? tabs[idx.clamp(0, tabs.length - 1)] : 'Library';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;

        if (isWide) {
          return _WideShell(
            tabs: tabs,
            selectedIndex: idx,
            currentTab: currentTab,
          );
        }

        return _NarrowShell(
          tabs: tabs,
          selectedIndex: idx,
          currentTab: currentTab,
        );
      },
    );
  }
}

class _NarrowShell extends StatelessWidget {
  final List<String> tabs;
  final int selectedIndex;
  final String currentTab;

  const _NarrowShell({
    required this.tabs,
    required this.selectedIndex,
    required this.currentTab,
  });

  @override
  Widget build(BuildContext context) {
    final nav = context.read<NavigationProvider>();
    final screen = HomeScreen._allScreens[currentTab] ?? const LibraryScreen();

    return Scaffold(
      appBar: AppBar(
        title: Text(currentTab),
        centerTitle: false,
      ),
      body: screen,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex.clamp(0, tabs.length - 1),
        onDestinationSelected: nav.setIndex,
        destinations: tabs.map((t) {
          return NavigationDestination(
            icon: Icon(HomeScreen._allIcons[t] ?? Icons.circle),
            label: t,
          );
        }).toList(),
      ),
    );
  }
}

class _WideShell extends StatelessWidget {
  final List<String> tabs;
  final int selectedIndex;
  final String currentTab;

  const _WideShell({
    required this.tabs,
    required this.selectedIndex,
    required this.currentTab,
  });

  @override
  Widget build(BuildContext context) {
    final nav = context.read<NavigationProvider>();
    final screen = HomeScreen._allScreens[currentTab] ?? const LibraryScreen();
    final isVeryWide = MediaQuery.of(context).size.width >= 1200;

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: isVeryWide,
            selectedIndex: selectedIndex.clamp(0, tabs.length - 1),
            onDestinationSelected: nav.setIndex,
            destinations: tabs.map((t) {
              return NavigationRailDestination(
                icon: Icon(HomeScreen._allIcons[t] ?? Icons.circle),
                label: Text(t),
              );
            }).toList(),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Scaffold(
              appBar: AppBar(
                title: Text(currentTab),
                centerTitle: false,
                automaticallyImplyLeading: false,
              ),
              body: screen,
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Commit**

```bash
git add lib/screens/home_screen.dart
git commit -m "feat: adaptive HomeScreen — BottomNavigationBar on mobile, NavigationRail on desktop/tablet"
```

---

## Task 16: Update Smoke Test + Final Build Check

**Files:**
- Rewrite: `test/widget_test.dart`

- [ ] **Step 1: Rewrite `test/widget_test.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaigrantha_user/main.dart';
import 'package:vaigrantha_user/providers/theme_provider.dart';
import 'package:vaigrantha_user/providers/navigation_provider.dart';
import 'package:vaigrantha_user/providers/library_provider.dart';
import 'package:vaigrantha_user/providers/reader_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App launches and shows library screen', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => NavigationProvider()),
          ChangeNotifierProvider(create: (_) => LibraryProvider()),
          ChangeNotifierProvider(create: (_) => ReaderProvider()),
        ],
        child: const VaiGranthaApp(),
      ),
    );
    await tester.pump();
    // App should display a nav destination for Library
    expect(find.text('Library'), findsWidgets);
  });
}
```

- [ ] **Step 2: Run all tests**

```bash
flutter test
```

Expected: all tests pass (model tests, service tests, smoke test).

- [ ] **Step 3: Run app on a device/emulator**

```bash
flutter run -d <device>
```

Manually verify:
- App launches, shows Library tab
- Bottom nav switches between tabs
- Import books via + FAB
- Open an EPUB — reader shows with tap overlay
- Open a PDF — renders pages
- Overlay shows progress slider and font settings sheet
- Bookmark saved and visible in Bookmarks tab
- Progress persists after reopening the same book
- Preferences screen — theme switch changes app theme

- [ ] **Step 4: Final commit**

```bash
git add -A
git commit -m "feat: phase 1 complete — full e-book reader with library, scan, EPUB+PDF, bookmarks, adaptive nav"
```

---

## Phase 2 Preview (not in this plan)

- `lib/reader/cbz_reader.dart` — `archive` package + `PageView` image viewer
- `lib/reader/fb2_reader.dart` — XML parser → `RichText`
- Cover extraction from EPUB zip / PDF first page thumbnail
- Android storage permissions flow (`permission_handler`)
