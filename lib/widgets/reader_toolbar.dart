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
