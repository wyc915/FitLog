import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;

/// Toggles Android's FLAG_SECURE, which hides the app from screenshots,
/// screen recording and the recent-apps preview. No-op elsewhere (iOS uses
/// the in-app privacy cover instead).
class SecureWindow {
  static const _ch = MethodChannel('fitlog/secure_window');
  static bool? _last;

  static Future<void> set(bool secure) async {
    if (_last == secure) return;
    _last = secure;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _ch.invokeMethod('set', secure);
    } catch (_) {
      // Unit tests / no native side yet: purely a privacy hardening.
    }
  }
}
