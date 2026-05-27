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
  static bool _isScanning = false;

  static Future<void> scanFolders({
    required List<String> folders,
    required void Function(List<Book> found) onBatchFound,
    required void Function() onComplete,
  }) async {
    if (_isScanning) return;
    _isScanning = true;

    final receivePort = ReceivePort();
    await Isolate.spawn(_scanIsolate, ScanMessage(folders, receivePort.sendPort));

    receivePort.listen((message) {
      if (message is ScanResult) {
        if (message.isDone) {
          _isScanning = false;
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
    try {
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
    } finally {
      message.sendPort.send(const ScanResult([], isDone: true));
    }
  }
}
