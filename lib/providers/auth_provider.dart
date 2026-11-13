import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../services/crypto_utils.dart';
import '../services/storage.dart';

/// Result codes are i18n keys so the UI can translate them.
class AuthException implements Exception {
  final String code;
  final Map<String, Object>? args;
  AuthException(this.code, [this.args]);
}

/// Local-only accounts. Passwords are hashed with salted PBKDF2-HMAC-SHA256
/// on a background isolate; nothing leaves the device.
class AuthProvider extends ChangeNotifier {
  final List<AppUser> _users = [];
  AppUser? _current;

  static const minPasswordLength = 8;
  static const maxUsernameLength = 32;

  /// Failed logins allowed before a temporary lockout.
  static const freeAttempts = 5;

  /// Optional clock override for tests.
  @visibleForTesting
  DateTime Function() now = DateTime.now;

  AppUser? get user => _current;
  bool get loggedIn => _current != null;

  void load() {
    final list = Storage.I.getJson('users');
    if (list is List) {
      _users
        ..clear()
        ..addAll(list.map((e) => AppUser.fromJson(Map<String, dynamic>.from(e))));
    }
    final sid = Storage.I.getString('session');
    if (sid != null) {
      _current = _users.where((u) => u.id == sid).firstOrNull;
    }
  }

  Future<void> _saveUsers() => Storage.I.setJson('users', _users.map((u) => u.toJson()).toList());

  /// Original v1 scheme, kept only to verify (and then upgrade) old accounts.
  static String _legacyHash(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    var digest = sha256.convert(bytes);
    for (var i = 0; i < 4999; i++) {
      digest = sha256.convert([...digest.bytes, ...bytes]);
    }
    return digest.toString();
  }

  Future<bool> _verify(AppUser u, String password) async {
    final h = u.kdf == kdfName
        ? await hashSecret(password, u.salt, iterations: u.iterations ?? kdfIterations)
        : _legacyHash(password, u.salt);
    return constantTimeEquals(h, u.passwordHash);
  }

  Future<void> _setPassword(AppUser u, String password) async {
    u.salt = newSalt();
    u.passwordHash = await hashSecret(password, u.salt);
    u.kdf = kdfName;
    u.iterations = kdfIterations;
  }

  // ---- brute-force throttling (persisted, per username) ----

  Map<String, dynamic> _throttle() {
    final j = Storage.I.getJson('authThrottle');
    return j is Map ? Map<String, dynamic>.from(j) : {};
  }

  /// Seconds the user must still wait, or 0.
  int _waitSeconds(String key) {
    final t = _throttle()[key];
    if (t is! Map) return 0;
    final until = DateTime.tryParse(t['until'] as String? ?? '');
    if (until == null) return 0;
    final s = until.difference(now()).inSeconds;
    return s > 0 ? s + 1 : 0;
  }

  Future<void> _recordFailure(String key) async {
    final all = _throttle();
    final t = all[key] is Map ? Map<String, dynamic>.from(all[key]) : <String, dynamic>{};
    final n = ((t['n'] as num?)?.toInt() ?? 0) + 1;
    t['n'] = n;
    if (n >= freeAttempts) {
      // 30 s, 60 s, 120 s … capped at 15 minutes.
      final secs = (30 * (1 << (n - freeAttempts).clamp(0, 5))).clamp(30, 900);
      t['until'] = now().add(Duration(seconds: secs)).toIso8601String();
    }
    all[key] = t;
    await Storage.I.setJson('authThrottle', all);
  }

  Future<void> _clearFailures(String key) async {
    final all = _throttle()..remove(key);
    await Storage.I.setJson('authThrottle', all);
  }

  void _checkThrottle(String key) {
    final w = _waitSeconds(key);
    if (w > 0) throw AuthException('errTooManyAttempts', {'s': w});
  }

  // ---- public API ----

  Future<void> register({
    required String username,
    required String password,
    String? displayName,
  }) async {
    final name = username.trim();
    if (name.length < 3) throw AuthException('errUsernameShort');
    if (name.length > maxUsernameLength) throw AuthException('errUsernameLong');
    if (password.length < minPasswordLength) throw AuthException('errPasswordShort');
    if (_users.any((u) => u.username.toLowerCase() == name.toLowerCase())) {
      throw AuthException('errUserExists');
    }
    final dn = displayName?.trim() ?? '';
    final u = AppUser(
      id: const Uuid().v4(),
      username: name,
      displayName: dn.isNotEmpty ? (dn.length > 40 ? dn.substring(0, 40) : dn) : name,
      salt: '',
      passwordHash: '',
      createdAt: now(),
    );
    await _setPassword(u, password);
    _users.add(u);
    await _saveUsers();
    await _setSession(u);
  }

  Future<void> login(String username, String password) async {
    final key = username.trim().toLowerCase();
    _checkThrottle(key);
    final u = _users.where((u) => u.username.toLowerCase() == key).firstOrNull;
    var ok = false;
    if (u == null) {
      // Hash anyway so response time doesn't reveal which usernames exist.
      await hashSecret(password, 'fitlog-dummy-salt');
    } else {
      ok = await _verify(u, password);
    }
    if (!ok || u == null) {
      await _recordFailure(key);
      throw AuthException('errBadCredentials');
    }
    await _clearFailures(key);
    if (u.kdf != kdfName || (u.iterations ?? 0) < kdfIterations) {
      // Transparently upgrade accounts created with the old hash.
      await _setPassword(u, password);
      await _saveUsers();
    }
    await _setSession(u);
  }

  Future<void> _setSession(AppUser u) async {
    _current = u;
    await Storage.I.setString('session', u.id);
    notifyListeners();
  }

  Future<void> logout() async {
    _current = null;
    await Storage.I.remove('session');
    notifyListeners();
  }

  Future<void> updateDisplayName(String name) async {
    final n = name.trim();
    if (_current == null || n.isEmpty) return;
    _current!.displayName = n.length > 40 ? n.substring(0, 40) : n;
    await _saveUsers();
    notifyListeners();
  }
}
