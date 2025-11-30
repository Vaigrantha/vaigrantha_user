import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme_provider.dart';

class NavigationProvider extends ChangeNotifier {
  List<String> _selectedTabs = ['Library', 'Recent', 'Favorites'];
  List<String> get selectedTabs => _selectedTabs;

  late ThemeProvider themeProvider;

  NavigationProvider() {
    _loadSelectedTabs();
    themeProvider = ThemeProvider(); // include theme provider inside navigation
  }

  Future<void> _loadSelectedTabs() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedTabs = prefs.getStringList('selectedTabs') ?? _selectedTabs;
    notifyListeners();
  }

  Future<void> _saveSelectedTabs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('selectedTabs', _selectedTabs);
  }

  void updateTabs(List<String> newTabs) {
    _selectedTabs = newTabs;
    _saveSelectedTabs();
    notifyListeners();
  }

  void toggleTab(String tab) {
    if (_selectedTabs.contains(tab)) {
      _selectedTabs.remove(tab);
    } else {
      _selectedTabs.add(tab);
    }
    _saveSelectedTabs();
    notifyListeners();
  }
}
