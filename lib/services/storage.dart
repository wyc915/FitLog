import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin JSON wrapper over SharedPreferences. Everything lives on-device.
class Storage {
  Storage._(this._prefs);
  final SharedPreferences _prefs;

  static Storage? _instance;
  static Storage get I => _instance!;

  static Future<Storage> init() async {
    _instance ??= Storage._(await SharedPreferences.getInstance());
    return _instance!;
  }

  static const _p = 'fitlog.';

  String? getString(String key) => _prefs.getString('$_p$key');
  Future<void> setString(String key, String v) => _prefs.setString('$_p$key', v);
  Future<void> remove(String key) => _prefs.remove('$_p$key');

  dynamic getJson(String key) {
    final s = getString(key);
    if (s == null) return null;
    try {
      return jsonDecode(s);
    } catch (_) {
      return null;
    }
  }

  Future<void> setJson(String key, Object value) => setString(key, jsonEncode(value));
}
