import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:local_auth/local_auth.dart';

import '../services/crypto_utils.dart';
import '../services/secure_window.dart';
import '../services/storage.dart';

enum LockMode { off, pin, biometric }

/// Per-user app lock: a 4-digit PIN, optionally unlocked with biometrics
/// (the PIN always stays as the fallback).
class LockProvider extends ChangeNotifier {
  LockProvider({LocalAuthentication? auth}) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;
  static const pinLength = 4;
  static const maxAttempts = 5;

  /// PIN hashing cost. A 4-digit PIN can't resist an offline attacker no
  /// matter what; this mainly slows them down while keeping unlock snappy.
  static const pinIterations = 60000;

  /// Re-lock when the app was in the background for longer than this.
  static const relockAfter = Duration(seconds: 30);

  /// Upper bound for a "suspended" background trip (file picker, share
  /// sheet, biometric prompt): past this the app locks anyway.
  static const suspendMax = Duration(minutes: 5);

  /// Optional clock override for tests.
  @visibleForTesting
  DateTime Function() now = DateTime.now;

  String? _uid;
  LockMode _mode = LockMode.off;
  String? _salt;
  String? _hash;
  String? _kdf;
  bool _locked = false;
  bool _first = true;
  int _failed = 0;
  DateTime? _backgroundAt;
  bool _checking = false;

  /// While a system dialog (biometric prompt, file picker, share sheet) is up
  /// the app goes to the background; allow a longer grace period then.
  bool suspendAutoLock = false;

  LockMode get mode => _mode;
  bool get enabled => _mode != LockMode.off && _hash != null;
  bool get hasPin => _hash != null;
  bool get locked => _locked && enabled;
  int get failed => _failed;
  bool get tooManyAttempts => _failed >= maxAttempts;
  bool get checking => _checking;

  /// The first bind (session restored on launch) starts locked; later binds
  /// come from a fresh password login, which counts as unlocking and resets
  /// the PIN failure counter.
  void bindUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _mode = LockMode.off;
    _salt = _hash = _kdf = null;
    _failed = 0;
    if (uid != null) {
      final j = Storage.I.getJson('lock.$uid');
      if (j is Map) {
        _mode = LockMode.values.where((m) => m.name == j['mode']).firstOrNull ?? LockMode.off;
        _salt = j['salt'] as String?;
        _hash = j['hash'] as String?;
        _kdf = j['kdf'] as String?;
        _failed = (j['failed'] as num?)?.toInt() ?? 0;
      }
      if (!_first && _failed != 0) {
        _failed = 0;
        _save();
      }
    }
    _locked = _first && enabled;
    _first = false;
    _applySecureWindow();
    notifyListeners();
  }

  Future<void> _save() async {
    if (_uid == null) return;
    await Storage.I.setJson('lock.$_uid', {
      'mode': _mode.name,
      'salt': ?_salt,
      'hash': ?_hash,
      'kdf': ?_kdf,
      if (_failed > 0) 'failed': _failed,
    });
  }

  /// Hide app content from screenshots / the recent-apps preview while a
  /// lock is set (Android FLAG_SECURE).
  void _applySecureWindow() => SecureWindow.set(enabled);

  /// v1 PIN digest, only used to verify (then upgrade) old PINs.
  static String _legacyDigest(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin:fitlog-pin')).toString();

  Future<bool> _checkPin(String pin) async {
    if (_hash == null || _salt == null) return false;
    final h = _kdf == kdfName
        ? await hashSecret(pin, _salt!, iterations: pinIterations)
        : _legacyDigest(pin, _salt!);
    return constantTimeEquals(h, _hash!);
  }

  Future<void> setPin(String pin) async {
    if (pin.length != pinLength || int.tryParse(pin) == null) {
      throw ArgumentError('PIN must be $pinLength digits');
    }
    _salt = newSalt();
    _hash = await hashSecret(pin, _salt!, iterations: pinIterations);
    _kdf = kdfName;
    _failed = 0;
    if (_mode == LockMode.off) _mode = LockMode.pin;
    _applySecureWindow();
    notifyListeners();
    await _save();
  }

  Future<void> setMode(LockMode m) async {
    _mode = m;
    if (m == LockMode.off) _salt = _hash = _kdf = null;
    _applySecureWindow();
    notifyListeners();
    await _save();
  }

  /// Returns true and unlocks when [pin] matches. The failure counter is
  /// persisted, so restarting the app doesn't grant fresh attempts.
  Future<bool> tryUnlock(String pin) async {
    if (tooManyAttempts || _checking) return false;
    _checking = true;
    notifyListeners();
    try {
      if (await _checkPin(pin)) {
        if (_kdf != kdfName) await setPin(pin); // upgrade old PIN hash
        unlock();
        return true;
      }
      _failed++;
      await _save();
      return false;
    } finally {
      _checking = false;
      notifyListeners();
    }
  }

  void unlock() {
    _locked = false;
    if (_failed != 0) {
      _failed = 0;
      _save();
    }
    notifyListeners();
  }

  // ---- biometrics ----

  /// Whether the device has biometrics enrolled.
  Future<bool> biometricsAvailable() async {
    try {
      if (!await _auth.isDeviceSupported()) return false;
      if (!await _auth.canCheckBiometrics) return false;
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Shows the system biometric prompt. Returns true on success.
  Future<bool> authenticateBiometric(String reason) async {
    if (tooManyAttempts) return false;
    suspendAutoLock = true;
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    } finally {
      // The prompt itself triggers pause/resume; let that settle first.
      Future.delayed(const Duration(milliseconds: 600), () => suspendAutoLock = false);
    }
  }

  // ---- lifecycle ----

  void onLifecycle(AppLifecycleState s) {
    if (!enabled) return;
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) {
      _backgroundAt ??= now();
    } else if (s == AppLifecycleState.resumed) {
      final t = _backgroundAt;
      _backgroundAt = null;
      if (t == null) return;
      final away = now().difference(t);
      if (away >= (suspendAutoLock ? suspendMax : relockAfter)) {
        _locked = true;
        notifyListeners();
      }
    }
  }
}
