import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

enum ReaderTheme { light, dark, sepia, custom }

@immutable
class ReaderPreferences {
  static const Object _sentinel = Object();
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
    Object? customBackground = _sentinel,
    Object? customForeground = _sentinel,
    bool? keepScreenOn,
  }) {
    return ReaderPreferences(
      fontSize: fontSize ?? this.fontSize,
      fontFamily: fontFamily ?? this.fontFamily,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      theme: theme ?? this.theme,
      customBackground: identical(customBackground, _sentinel) ? this.customBackground : customBackground as Color?,
      customForeground: identical(customForeground, _sentinel) ? this.customForeground : customForeground as Color?,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    );
  }

  Map<String, dynamic> toJson() => {
    'fontSize': fontSize,
    'fontFamily': fontFamily,
    'lineSpacing': lineSpacing,
    'theme': theme.name,
    'customBackground': customBackground?.toARGB32(),
    'customForeground': customForeground?.toARGB32(),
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
