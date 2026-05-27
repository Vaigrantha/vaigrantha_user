# Vaigrantha — E-Book Reader Upgrade Design
**Date:** 2026-05-27  
**Status:** Approved  
**Approach:** Phased (A) — EPUB+PDF first, CBZ/CBR+FB2 phase 2, MOBI/AZW phase 3

---

## 1. Goals

Transform the minimal EPUB prototype into a polished, multi-format e-book reader for **Android, iOS, and Desktop (Windows/macOS/Linux)** with:

- Persistent library with **auto-scan** of device folders (Calibre-style)
- **Reading progress** tracking and resume (per-book position + % read)
- **Reader customisation** — font size/family, line spacing, background/night mode
- **Bookmarks and highlights** with optional notes
- Minimal, high-performance UI — no social/cloud features in v1

---

## 2. Project Structure

```
lib/
├── main.dart
├── core/
│   ├── models/
│   │   ├── book.dart             # Book, BookFormat, ReadingProgress
│   │   └── bookmark.dart         # Bookmark, Highlight
│   ├── services/
│   │   ├── library_service.dart  # persist/load book metadata (SharedPrefs + JSON)
│   │   ├── scan_service.dart     # background Isolate auto-scan
│   │   └── progress_service.dart # save/restore reading position per book
│   └── utils/
│       └── file_utils.dart       # format detection (extension + magic bytes), cover extraction
├── providers/
│   ├── theme_provider.dart       # EXISTING — wire up
│   ├── navigation_provider.dart  # EXISTING — wire up
│   ├── library_provider.dart     # NEW — book list, scan state, recents, favourites
│   └── reader_provider.dart      # NEW — active book, font/bg prefs, bookmarks
├── screens/
│   ├── home_screen.dart          # adaptive shell: bottom nav (mobile) / side rail (desktop)
│   ├── library_screen.dart       # cover grid with search + sort
│   ├── recents_screen.dart       # last-opened with progress rings
│   ├── favourites_screen.dart    # starred books
│   ├── bookmarks_screen.dart     # all bookmarks + highlights across library
│   ├── folder_screen.dart        # browse by folder / add scan folder
│   └── preferences_screen.dart  # theme, font defaults, scan folders management
├── reader/
│   ├── reader_shell.dart         # scaffold with tap-to-show overlay, gesture nav
│   ├── epub_reader.dart          # epub_view enhanced (progress callbacks)
│   ├── pdf_reader.dart           # pdfx package — Phase 1
│   ├── cbz_reader.dart           # archive + image viewer — Phase 2
│   ├── fb2_reader.dart           # fb2 parser → RichText — Phase 2
│   └── mobi_reader.dart          # convert to EPUB at import time — Phase 3
└── widgets/
    ├── book_card.dart            # cover image + title + progress ring
    ├── reader_toolbar.dart       # animated overlay with chapter/font/bookmark controls
    ├── font_settings_sheet.dart  # bottom sheet: font size slider, family picker, spacing
    └── dialogue.dart             # EXISTING tab picker — keep as-is
```

---

## 3. Data Models

### Book
```dart
class Book {
  final String id;          // SHA256 of absolute file path
  final String path;        // absolute path on device
  final String title;       // extracted from metadata or filename
  final String? author;
  final String? coverPath;  // cached cover image path
  final BookFormat format;  // epub | pdf | cbz | cbr | fb2 | mobi
  double readingProgress;   // 0.0–1.0
  DateTime? lastOpened;
  bool isFavourite;
  List<String> tags;        // folder-based tags from scan path
}

enum BookFormat { epub, pdf, cbz, cbr, fb2, mobi }
```

### Bookmark / Highlight
```dart
class Bookmark {
  final String id;
  final String bookId;
  final String cfi;         // EPUB CFI or page number string
  final String? excerpt;    // surrounding text snippet
  final String? note;
  final DateTime createdAt;
  final bool isHighlight;
  final Color? highlightColor;
}
```

### ReaderPreferences
```dart
class ReaderPreferences {
  double fontSize;           // 12–32, default 16
  String fontFamily;         // 'Georgia', 'Merriweather', 'OpenDyslexic', etc.
  double lineSpacing;        // 1.0–2.5
  ReaderTheme theme;         // light | dark | sepia | custom
  Color? customBackground;
  Color? customForeground;
  bool keepScreenOn;
  bool pageFlipAnimation;
}
```

---

## 4. Library & Auto-Scan

### Manual import
Keep existing `FilePicker` flow. Add drag-and-drop for desktop.

### Auto-scan
- User selects one or more **scan folders** via `directory_picker` (saved to prefs)
- `ScanService` runs in a background `Isolate`, recursively walks the folder tree
- Detects supported files by extension first, then validates magic bytes
- Extracts metadata (title, author, cover) asynchronously — cover cached to app documents
- Results are streamed back to `LibraryProvider` via `ReceivePort`
- On mobile (Android 11+): request `READ_EXTERNAL_STORAGE` / `MANAGE_EXTERNAL_STORAGE`
- On iOS: restricted to app sandbox + user-granted folder access
- On desktop: full filesystem access, default scan paths: `~/Documents`, `~/Downloads`

### Persistence
Books persisted as JSON list in `SharedPreferences` key `library_books`. On first run, migration from old non-persistent list. Future: migrate to SQLite (Drift) if library exceeds ~500 books.

---

## 5. Reader Shell

`ReaderShell` wraps any format-specific reader widget in a unified scaffold:

- **Tap-to-toggle overlay**: tap centre of screen shows/hides the app bar + bottom controls bar
- **App bar**: book title, back button, chapter list icon, bookmark icon
- **Bottom controls bar**: progress slider (scrub), current page/chapter, font settings icon
- **`FontSettingsSheet`**: bottom sheet with font size slider, font family picker, line-spacing slider, theme colour row (light/dark/sepia/custom)
- **Bookmarks**: tap bookmark icon → saves current CFI + excerpt; highlighted bookmarks shown as margin indicators
- **Text selection → highlight**: long-press text → Flutter selection toolbar gains "Highlight" and "Add Note" actions
- **Progress persistence**: `ReaderProvider` debounces position updates (500ms) → `ProgressService` writes to SharedPrefs key `progress_<bookId>`
- **Keep screen on**: `wakelock_plus` prevents sleep during reading

---

## 6. Format Support (Phased)

| Format | Phase | Package / Approach |
|--------|-------|--------------------|
| EPUB   | 1     | `epub_view` (existing) — add progress callbacks |
| PDF    | 1     | `pdfx` — renders as page images, supports text selection |
| CBZ    | 2     | `archive` (ZIP) → extract images → `PageView` of `Image` widgets |
| CBR    | 2     | `unrar_fix` or pre-extract at import time (CBR → CBZ rename after RAR extract) |
| FB2    | 2     | `xml` package to parse → render as `RichText` |
| MOBI/AZW | 3  | Convert to EPUB at import using `epub_converter` or bundled kindleunpack via `dart:ffi` |

Format is detected on import; `BookFormat` enum is stored with book metadata.

---

## 7. Navigation — Adaptive Shell

### Mobile (< 600 dp wide)
Bottom `NavigationBar` with 3–5 tabs (user-configurable via existing `NavigationSelectionDialog`):
- Library · Recents · Favourites · Bookmarks · Folder · Preferences

### Desktop / Tablet (≥ 600 dp wide)
`NavigationRail` on the left, expanded to full `NavigationDrawer` on wide screens (≥ 1200 dp).

Existing `NavigationProvider` drives both layouts — no duplication.

---

## 8. State Management

| Provider | Responsibility |
|----------|---------------|
| `ThemeProvider` | App theme mode (light/dark/system) — **existing, wire up** |
| `NavigationProvider` | Tab list, selected tab — **existing, wire up** |
| `LibraryProvider` | Book list, scan progress, recents queue (last 20), favourites set |
| `ReaderProvider` | Active book, reader prefs (font/theme), current position, bookmarks list |

All providers use `ChangeNotifier` + `provider` package (already a dependency).  
`main.dart` wraps app in `MultiProvider`.

---

## 9. New Dependencies to Add

```yaml
pdfx: ^2.6.0                  # PDF rendering
archive: ^3.6.1               # CBZ/ZIP extraction (Phase 2)
path_provider: ^2.1.3         # app documents dir for cover cache
permission_handler: ^11.3.1   # Android storage permissions
wakelock_plus: ^1.2.8         # keep screen on while reading
crypto: ^3.0.3                # SHA256 book IDs
path: ^1.9.0                  # path manipulation utilities
```

---

## 10. Phased Delivery

### Phase 1 — Core reader (this implementation)
- Wire up existing providers + multi-provider in `main.dart`
- Persistent library (JSON in SharedPrefs) with manual import
- Auto-scan (background isolate, configurable folders)
- Adaptive navigation shell (mobile bottom nav + desktop rail)
- All 6 tab screens (Library, Recents, Favourites, Bookmarks, Folder, Preferences)
- `BookCard` with cover art and progress ring
- `ReaderShell` with overlay controls
- EPUB reading (enhanced with progress + bookmarks)
- PDF reading (`pdfx`)
- Reader customisation (font, theme, spacing)
- Bookmarks + highlights

### Phase 2 — Additional formats
- CBZ/CBR support (comic book reader with page-turn)
- FB2 support (XML → RichText renderer)

### Phase 3 — MOBI/AZW
- Import-time conversion to EPUB
- Kindle format metadata extraction

---

## 11. Out of Scope (v1)
- Cloud sync / backup
- Social features (reviews, sharing)
- Kindle device target
- In-app store or DRM
- Text-to-speech
