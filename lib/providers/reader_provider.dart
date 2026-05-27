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
      try {
        _prefs = ReaderPreferences.fromJson(
            jsonDecode(json) as Map<String, dynamic>);
      } catch (_) {
        await prefs.remove('reader_prefs');
      }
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
      try {
        final list = jsonDecode(json) as List<dynamic>;
        _bookmarks = list
            .map((e) => Bookmark.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        await prefs.remove('bookmarks');
      }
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
