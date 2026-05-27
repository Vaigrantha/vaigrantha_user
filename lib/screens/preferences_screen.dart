import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/reader_provider.dart';
import '../core/models/bookmark.dart';
import '../widgets/dialogue.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final readerProvider = context.watch<ReaderProvider>();
    final prefs = readerProvider.prefs;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionHeader(context, 'Appearance'),
        _themeCard(context, themeProvider),
        const SizedBox(height: 16),
        _sectionHeader(context, 'Default Reader Settings'),
        _readerPrefsCard(context, prefs, readerProvider),
        const SizedBox(height: 16),
        _sectionHeader(context, 'Navigation'),
        Card(
          child: ListTile(
            leading: const Icon(Icons.tab),
            title: const Text('Customise tabs'),
            subtitle: const Text('Choose which tabs appear in the nav bar'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showDialog(
              context: context,
              builder: (_) => const NavigationSelectionDialog(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              )),
    );
  }

  Widget _themeCard(BuildContext context, ThemeProvider tp) {
    return Card(
      child: Column(
        children: [
          RadioListTile<ThemeMode>(
            title: const Text('System default'),
            value: ThemeMode.system,
            groupValue: tp.themeMode,
            onChanged: (v) => tp.setTheme(v!),
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Light'),
            value: ThemeMode.light,
            groupValue: tp.themeMode,
            onChanged: (v) => tp.setTheme(v!),
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Dark'),
            value: ThemeMode.dark,
            groupValue: tp.themeMode,
            onChanged: (v) => tp.setTheme(v!),
          ),
        ],
      ),
    );
  }

  Widget _readerPrefsCard(BuildContext context, ReaderPreferences prefs,
      ReaderProvider rp) {
    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Font size'),
            subtitle: Slider(
              value: prefs.fontSize,
              min: 12,
              max: 32,
              divisions: 20,
              label: prefs.fontSize.round().toString(),
              onChanged: (v) => rp.updatePrefs(prefs.copyWith(fontSize: v)),
            ),
          ),
          ListTile(
            title: const Text('Line spacing'),
            subtitle: Slider(
              value: prefs.lineSpacing,
              min: 1.0,
              max: 2.5,
              divisions: 15,
              label: prefs.lineSpacing.toStringAsFixed(1),
              onChanged: (v) => rp.updatePrefs(prefs.copyWith(lineSpacing: v)),
            ),
          ),
          SwitchListTile(
            title: const Text('Keep screen on while reading'),
            value: prefs.keepScreenOn,
            onChanged: (v) => rp.updatePrefs(prefs.copyWith(keepScreenOn: v)),
          ),
          ListTile(
            title: const Text('Reader theme'),
            subtitle: SegmentedButton<ReaderTheme>(
              segments: const [
                ButtonSegment(value: ReaderTheme.light, label: Text('Light')),
                ButtonSegment(value: ReaderTheme.dark, label: Text('Dark')),
                ButtonSegment(value: ReaderTheme.sepia, label: Text('Sepia')),
              ],
              selected: {prefs.theme},
              onSelectionChanged: (s) =>
                  rp.updatePrefs(prefs.copyWith(theme: s.first)),
            ),
          ),
        ],
      ),
    );
  }
}
