import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/navigation_provider.dart';
import 'library_screen.dart';
import 'recents_screen.dart';
import 'favourites_screen.dart';
import 'bookmarks_screen.dart';
import 'folder_screen.dart';
import 'preferences_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _allScreens = {
    'Library': LibraryScreen(),
    'Recent': RecentsScreen(),
    'Favourites': FavouritesScreen(),
    'Bookmarks': BookmarksScreen(),
    'Folder': FolderScreen(),
    'Preferences': PreferencesScreen(),
  };

  static const _allIcons = {
    'Library': Icons.library_books,
    'Recent': Icons.history,
    'Favourites': Icons.favorite,
    'Bookmarks': Icons.bookmark,
    'Folder': Icons.folder,
    'Preferences': Icons.settings,
  };

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavigationProvider>();
    final tabs = nav.selectedTabs;
    final idx = nav.selectedIndex;
    final currentTab = tabs.isNotEmpty ? tabs[idx.clamp(0, tabs.length - 1)] : 'Library';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;

        if (isWide) {
          return _WideShell(
            tabs: tabs,
            selectedIndex: idx,
            currentTab: currentTab,
          );
        }

        return _NarrowShell(
          tabs: tabs,
          selectedIndex: idx,
          currentTab: currentTab,
        );
      },
    );
  }
}

class _NarrowShell extends StatelessWidget {
  final List<String> tabs;
  final int selectedIndex;
  final String currentTab;

  const _NarrowShell({
    required this.tabs,
    required this.selectedIndex,
    required this.currentTab,
  });

  @override
  Widget build(BuildContext context) {
    final nav = context.read<NavigationProvider>();
    final screen = HomeScreen._allScreens[currentTab] ?? const LibraryScreen();

    return Scaffold(
      appBar: AppBar(
        title: Text(currentTab),
        centerTitle: false,
      ),
      body: screen,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex.clamp(0, tabs.length - 1),
        onDestinationSelected: nav.setIndex,
        destinations: tabs.map((t) {
          return NavigationDestination(
            icon: Icon(HomeScreen._allIcons[t] ?? Icons.circle),
            label: t,
          );
        }).toList(),
      ),
    );
  }
}

class _WideShell extends StatelessWidget {
  final List<String> tabs;
  final int selectedIndex;
  final String currentTab;

  const _WideShell({
    required this.tabs,
    required this.selectedIndex,
    required this.currentTab,
  });

  @override
  Widget build(BuildContext context) {
    final nav = context.read<NavigationProvider>();
    final screen = HomeScreen._allScreens[currentTab] ?? const LibraryScreen();
    final isVeryWide = MediaQuery.of(context).size.width >= 1200;

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: isVeryWide,
            selectedIndex: selectedIndex.clamp(0, tabs.length - 1),
            onDestinationSelected: nav.setIndex,
            destinations: tabs.map((t) {
              return NavigationRailDestination(
                icon: Icon(HomeScreen._allIcons[t] ?? Icons.circle),
                label: Text(t),
              );
            }).toList(),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Scaffold(
              appBar: AppBar(
                title: Text(currentTab),
                centerTitle: false,
                automaticallyImplyLeading: false,
              ),
              body: screen,
            ),
          ),
        ],
      ),
    );
  }
}
