import 'package:shared_preferences/shared_preferences.dart';

/// Local preferences (theme, locale). Not for tokens.
class LocalStorage {
  LocalStorage([SharedPreferences? prefs]) : _prefs = prefs;

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async =>
      _prefs ??= await SharedPreferences.getInstance();

  static const _keyTheme = 'theme';
  static const _keyLocale = 'locale';

  Future<String?> getTheme() => _instance.then((p) => p.getString(_keyTheme));
  Future<void> setTheme(String value) =>
      _instance.then((p) => p.setString(_keyTheme, value));

  Future<String?> getLocale() => _instance.then((p) => p.getString(_keyLocale));
  Future<void> setLocale(String value) =>
      _instance.then((p) => p.setString(_keyLocale, value));
}
