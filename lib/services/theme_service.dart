import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemeService extends ChangeNotifier {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  ThemeService._internal();

  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  Future<void> loadTheme() async {
    const storage = FlutterSecureStorage();
    final themeStr = await storage.read(key: 'theme_mode');
    final themeIndex = themeStr != null ? int.parse(themeStr) : 0; // 0: System, 1: Light, 2: Dark
    _themeMode = ThemeMode.values[themeIndex];
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    const storage = FlutterSecureStorage();
    await storage.write(key: 'theme_mode', value: mode.index.toString());
  }
}
