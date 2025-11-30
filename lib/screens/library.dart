import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/dialogue.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  TabController? _tabController;
  bool _initialized = false;

  final List<String> allBooks = [
    "A Late-Start Tamer’s Laid-Back Life: Volume 1",
    "A Late-Start Tamer’s Laid-Back Life: Volume 2",
    "A Late-Start Tamer’s Laid-Back Life: Volume 3",
    "Another Book Example",
  ];

  final List<Map<String, dynamic>> allNavigation = [
    {'icon': Icons.menu_book, 'text': "Library"},
    {'icon': Icons.history, 'text': "Recent"},
    {'icon': Icons.folder, 'text': "Folder"},
    {'icon': Icons.star, 'text': "Favorites"},
    {'icon': Icons.bookmark, 'text': "Bookmarks"},
    {'icon': Icons.settings, 'text': "Preferences"},
  ];

  List<String> filteredBooks = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final navProvider = context.read<NavigationProvider>();
      _setupTabs(navProvider.selectedTabs);
      _initialized = true;
    }
  }

  void _setupTabs(List<String> selectedTabs) {
    _tabController?.dispose();
    _tabController = TabController(length: selectedTabs.length, vsync: this);
    filteredBooks = List.from(allBooks);
  }

  void _filterBooks(String query) {
    setState(() {
      filteredBooks = allBooks
          .where((book) => book.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final navProvider = context.watch<NavigationProvider>();
    final selectedNavigation = navProvider.selectedTabs;

    if (_tabController == null ||
        _tabController!.length != selectedNavigation.length) {
      _setupTabs(selectedNavigation);
    }

    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          flexibleSpace: Align(
            alignment: Alignment.centerLeft,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelPadding: const EdgeInsets.symmetric(horizontal: 16),
              indicatorSize: TabBarIndicatorSize.label,
              tabs: allNavigation
                  .where((nav) => selectedNavigation.contains(nav['text']))
                  .map((nav) => Tab(icon: Icon(nav['icon']), text: nav['text']))
                  .toList(),
            ),
          ),
        ),
        body: Column(
          children: [
            // 🔍 Search + Theme + Sort + Settings
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: "Search books...",
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onChanged: _filterBooks,
                    ),
                  ),
                  // 🌗 Theme toggle
                  Consumer<ThemeProvider>(
                    builder: (context, themeProvider, _) {
                      final isDark =
                          themeProvider.themeMode == ThemeMode.dark ||
                          (themeProvider.themeMode == ThemeMode.system &&
                              MediaQuery.of(context).platformBrightness ==
                                  Brightness.dark);
                      return IconButton(
                        icon: Icon(
                          isDark ? Icons.nightlight_round : Icons.wb_sunny,
                        ),
                        onPressed: () {
                          themeProvider.setTheme(
                            isDark ? ThemeMode.light : ThemeMode.dark,
                          );
                        },
                      );
                    },
                  ),
                  IconButton(onPressed: () {}, icon: const Icon(Icons.refresh)),
                  PopupMenuButton(
                    icon: Icon(
                      Icons.sort,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: "filename",
                        child: Text("Sort by Filename"),
                      ),
                      PopupMenuItem(
                        value: "title",
                        child: Text("Sort by Title"),
                      ),
                      PopupMenuItem(
                        value: "author",
                        child: Text("Sort by Author"),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => const NavigationSelectionDialog(),
                      );
                    },
                  ),
                ],
              ),
            ),

            // 📚 Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: selectedNavigation
                    .map((tab) => _buildBookList(filteredBooks))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookList(List<String> books) {
    return ListView.separated(
      itemCount: books.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        return ListTile(
          title: Text(books[index]),
          trailing: const Icon(Icons.more_vert),
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }
}
