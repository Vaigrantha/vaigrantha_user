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
