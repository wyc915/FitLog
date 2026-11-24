import 'dart:js_interop';

import 'package:flutter/widgets.dart';

@JS('fitlogSafeArea')
external JSArray<JSNumber>? _fitlogSafeArea();

/// Top / bottom safe-area insets from CSS `env(safe-area-inset-*)`, read by
/// the helper in web/index.html. Flutter web doesn't put them in
/// MediaQuery.padding itself.
EdgeInsets webSafeArea() {
  try {
    final v = _fitlogSafeArea()?.toDart;
    if (v == null || v.length < 2) return EdgeInsets.zero;
    return EdgeInsets.only(top: v[0].toDartDouble, bottom: v[1].toDartDouble);
  } catch (_) {
    return EdgeInsets.zero; // helper script missing
  }
}
