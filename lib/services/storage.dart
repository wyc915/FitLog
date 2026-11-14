import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'remote_store.dart';

/// Thin JSON wrapper over the app's key/value data.
///
/// On Android / iOS everything lives on the device (SharedPreferences).
/// The web build keeps the data on the home PC instead, through
/// `bin/fitlog_server.dart` ([remote]); only the login session stays in the
/// browser, so each device signs in on its own.
class Storage {
  Storage._(this._prefs, this.remote);
  final SharedPreferences _prefs;

  /// Server-backed store (web build only), or null for on-device storage.
  final RemoteStore? remote;

  static Storage? _instance;
  static Storage get I => _instance!;

  /// Build with `--dart-define=FITLOG_LOCAL=true` to keep a web build's data
  /// in the browser instead (no server).
  static const _forceLocal = bool.fromEnvironment('FITLOG_LOCAL');
  static bool get usesServer => kIsWeb && !_forceLocal;

  /// Keys that stay on this device even when a server is used.
  static const _deviceKeys = {'session'};

  /// Throws on the web build when the server can't be reached.
  static Future<Storage> init({RemoteStore? remote}) async {
    if (_instance != null) return _instance!;
    final prefs = await SharedPreferences.getInstance();
    RemoteStore? r = remote;
    if (r == null && usesServer) r = RemoteStore(Uri.base);
    await r?.load();
    return _instance = Storage._(prefs, r);
  }

  @visibleForTesting
  static void reset() => _instance = null;

  static const _p = 'fitlog.';

  bool _onServer(String key) => remote != null && !_deviceKeys.contains(key);

  String? getString(String key) =>
      _onServer(key) ? remote!.cache['$_p$key'] : _prefs.getString('$_p$key');

  Future<void> setString(String key, String v) async {
    if (_onServer(key)) return remote!.put('$_p$key', v);
    await _prefs.setString('$_p$key', v);
  }

  Future<void> remove(String key) async {
    if (_onServer(key)) return remote!.delete('$_p$key');
    await _prefs.remove('$_p$key');
  }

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
