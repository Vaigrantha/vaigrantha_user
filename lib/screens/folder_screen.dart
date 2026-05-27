import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/library_provider.dart';

class FolderScreen extends StatelessWidget {
  const FolderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Scan Folders',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (library.isScanning)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  FilledButton.tonal(
                    onPressed: library.scanFolders.isEmpty
                        ? null
                        : library.runScan,
                    child: const Text('Scan now'),
                  ),
              ],
            ),
          ),
          if (library.scanFolders.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.folder_open, size: 64),
                    const SizedBox(height: 16),
                    const Text('No scan folders added'),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () => _addFolder(context, library),
                      child: const Text('Add folder'),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: library.scanFolders.length,
                itemBuilder: (ctx, i) {
                  final folder = library.scanFolders[i];
                  return ListTile(
                    leading: const Icon(Icons.folder),
                    title: Text(folder, maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => library.removeScanFolder(folder),
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add scan folder'),
                onPressed: () => _addFolder(context, library),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addFolder(BuildContext context, LibraryProvider library) async {
    String? folder;
    if (Platform.isAndroid || Platform.isIOS) {
      folder = await FilePicker.platform.getDirectoryPath();
    } else {
      folder = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Select books folder',
      );
    }
    if (folder != null) {
      await library.addScanFolder(folder);
    }
  }
}
