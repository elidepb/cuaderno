import 'package:shared_preferences/shared_preferences.dart';

import '../theme/note_fonts.dart';

class SettingsStore {
  static const defaultFontKey = 'defaultFontFamily';

  Future<String> defaultFontFamily() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(defaultFontKey);
    return NoteFonts.byKey(stored).key;
  }

  Future<void> setDefaultFontFamily(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(defaultFontKey, NoteFonts.byKey(key).key);
  }
}
