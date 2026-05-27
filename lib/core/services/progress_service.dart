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
