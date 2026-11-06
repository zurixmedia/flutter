import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  // initially, lightmode
  ThemeMode _themeData = ThemeMode.light;

  //get current theme
  ThemeMode get themeData => _themeData;

  // is current theme dark mode
  bool get isDarkMode => _themeData == ThemeMode.dark;

  // set theme
  void setTheme(ThemeMode themeMode) {
    _themeData = themeMode;
    notifyListeners();
  }

  void toggleTheme() {
    if (_themeData == ThemeMode.light) {
      _themeData = ThemeMode.dark;
    } else {
      _themeData = ThemeMode.light;
    }
    notifyListeners();
  }
}
