import 'package:flutter/foundation.dart';

enum BookFormat { epub, pdf, cbz, cbr, fb2, mobi }

@immutable
class Book {
  static const Object _sentinel = Object();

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
    Object? author = _sentinel,
    Object? coverPath = _sentinel,
    BookFormat? format,
    double? readingProgress,
    Object? lastOpened = _sentinel,
    bool? isFavourite,
    List<String>? tags,
  }) {
    return Book(
      id: id ?? this.id,
      path: path ?? this.path,
      title: title ?? this.title,
      author: identical(author, _sentinel) ? this.author : author as String?,
      coverPath: identical(coverPath, _sentinel) ? this.coverPath : coverPath as String?,
      format: format ?? this.format,
      readingProgress: readingProgress ?? this.readingProgress,
      lastOpened: identical(lastOpened, _sentinel) ? this.lastOpened : lastOpened as DateTime?,
      isFavourite: isFavourite ?? this.isFavourite,
      tags: tags != null ? List<String>.unmodifiable(tags) : this.tags,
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
    tags: List<String>.unmodifiable(json['tags'] as List? ?? []),
  );
}
