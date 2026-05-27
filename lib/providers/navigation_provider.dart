import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NavigationProvider extends ChangeNotifier {
  List<String> _selectedTabs = ['Library', 'Recent', 'Favourites', 'Bookmarks', 'Folder', 'Preferences'];
  int _selectedIndex = 0;

  List<String> get selectedTabs => List.unmodifiable(_selectedTabs);
  int get selectedIndex => _selectedIndex;

  NavigationProvider() {
    _loadSelectedTabs();
  }

  void setIndex(int index) {
    _selectedIndex = index.clamp(0, _selectedTabs.length - 1);
    notifyListeners();
  }

  Future<void> _loadSelectedTabs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('selectedTabs');
    if (saved != null && saved.isNotEmpty) {
      _selectedTabs = saved;
    }
    notifyListeners();
  }

  Future<void> _saveSelectedTabs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('selectedTabs', _selectedTabs);
  }

  void updateTabs(List<String> newTabs) {
    _selectedTabs = newTabs;
    _selectedIndex = 0;
    _saveSelectedTabs();
    notifyListeners();
  }

  void toggleTab(String tab) {
    if (_selectedTabs.contains(tab)) {
      if (_selectedTabs.length <= 2) return; // keep at least 2 tabs
      _selectedTabs = List.from(_selectedTabs)..remove(tab);
    } else {
      _selectedTabs = [..._selectedTabs, tab];
    }
    _selectedIndex = _selectedIndex.clamp(0, _selectedTabs.length - 1);
    _saveSelectedTabs();
    notifyListeners();
  }
}
