import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/navigation_provider.dart';

class NavigationSelectionDialog extends StatelessWidget {
  const NavigationSelectionDialog({super.key});

  final List<String> allTabs = const [
    'Library',
    'Recent',
    'Favorites',
    'Bookmarks',
    'Folder',
    'Preferences',
  ];

  @override
  Widget build(BuildContext context) {
    final navProvider = context.watch<NavigationProvider>();
    final selected = navProvider.selectedTabs;

    return AlertDialog(
      title: const Text("Select Tabs"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: allTabs.map((tab) {
            final isSelected = selected.contains(tab);
            return CheckboxListTile(
              title: Text(tab),
              value: isSelected,
              onChanged: (_) => navProvider.toggleTab(tab),
            );
          }).toList(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Done"),
        ),
      ],
    );
  }
}
