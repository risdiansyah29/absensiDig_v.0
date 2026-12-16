import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengelola mode tampilan (System / Light / Dark) dan menyimpannya ke lokal.
/// Selaras dengan `src/context/ThemeContext.jsx`.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider() {
    _loadSaved();
  }

  static const String _storageKey = 'binekas_mobile_theme';

  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  bool isDarkEffective(BuildContext context) {
    if (_mode == ThemeMode.dark) return true;
    if (_mode == ThemeMode.light) return false;
    return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_storageKey);
      final next = switch (saved) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      };
      if (next != _mode) {
        _mode = next;
        notifyListeners();
      }
    } catch (_) {
      // Abaikan jika preferences tidak tersedia (mis. di unit test)
    }
  }

  Future<void> setThemeMode(ThemeMode nextMode) async {
    if (_mode == nextMode) return;
    _mode = nextMode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = switch (nextMode) {
        ThemeMode.dark => 'dark',
        ThemeMode.light => 'light',
        ThemeMode.system => 'system',
      };
      await prefs.setString(_storageKey, value);
    } catch (_) {
      // Abaikan jika preferences tidak tersedia
    }
  }

  Future<void> toggleDarkLight(BuildContext context) async {
    final currentlyDark = isDarkEffective(context);
    await setThemeMode(currentlyDark ? ThemeMode.light : ThemeMode.dark);
  }
}
