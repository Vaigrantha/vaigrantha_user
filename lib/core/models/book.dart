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
