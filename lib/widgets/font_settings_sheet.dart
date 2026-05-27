import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/reader_provider.dart';
import '../core/models/bookmark.dart';

class FontSettingsSheet extends StatelessWidget {
  const FontSettingsSheet({super.key});

  static const _fonts = [
    'Georgia',
    'Merriweather',
    'Times New Roman',
    'Arial',
    'Verdana',
  ];

  @override
  Widget build(BuildContext context) {
    final rp = context.watch<ReaderProvider>();
    final prefs = rp.prefs;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Font Size: ${prefs.fontSize.round()}pt',
                style: Theme.of(context).textTheme.labelLarge),
            Slider(
              value: prefs.fontSize,
              min: 12,
              max: 32,
              divisions: 20,
              label: prefs.fontSize.round().toString(),
              onChanged: (v) => rp.updatePrefs(prefs.copyWith(fontSize: v)),
            ),
            Text('Line Spacing: ${prefs.lineSpacing.toStringAsFixed(1)}',
                style: Theme.of(context).textTheme.labelLarge),
            Slider(
              value: prefs.lineSpacing,
              min: 1.0,
              max: 2.5,
              divisions: 15,
              label: prefs.lineSpacing.toStringAsFixed(1),
              onChanged: (v) => rp.updatePrefs(prefs.copyWith(lineSpacing: v)),
            ),
            Text('Font', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _fonts
                  .map((f) => ChoiceChip(
                        label: Text(f),
                        selected: prefs.fontFamily == f,
                        onSelected: (_) =>
                            rp.updatePrefs(prefs.copyWith(fontFamily: f)),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            Text('Theme', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                _themeButton(context, rp, prefs, ReaderTheme.light,
                    Colors.white, Colors.black, 'Light'),
                const SizedBox(width: 8),
                _themeButton(context, rp, prefs, ReaderTheme.sepia,
                    const Color(0xFFF5E6CA), Colors.black87, 'Sepia'),
                const SizedBox(width: 8),
                _themeButton(context, rp, prefs, ReaderTheme.dark,
                    const Color(0xFF1E1E1E), Colors.white, 'Dark'),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _themeButton(
    BuildContext context,
    ReaderProvider rp,
    ReaderPreferences prefs,
    ReaderTheme theme,
    Color bg,
    Color fg,
    String label,
  ) {
    final isSelected = prefs.theme == theme;
    return Expanded(
      child: GestureDetector(
        onTap: () => rp.updatePrefs(prefs.copyWith(theme: theme)),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey.shade400,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                    color: fg,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal)),
          ),
        ),
      ),
    );
  }
}
