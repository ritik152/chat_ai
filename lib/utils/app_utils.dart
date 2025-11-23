
import 'package:flutter/material.dart';

class AppUtils {
  static ThemeMode currentTheme = ThemeMode.light;

  static void changeTheme(bool isDark) {
    currentTheme = isDark ? ThemeMode.dark : ThemeMode.light;
  }
}