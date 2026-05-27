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
  List<String> _scanFolders = [];

  List<Book> get books => List.unmodifiable(_books);
  bool get isScanning => _isScanning;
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
    // Refresh progress from ProgressService (source of truth for position)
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
      lastOpened: DateTime.now().toUtc(),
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
