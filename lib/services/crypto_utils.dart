import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Current password / PIN hashing scheme.
const kdfName = 'pbkdf2-sha256';

/// PBKDF2 iteration count. Pure-Dart PBKDF2 is slower than native code, so
/// this is tuned to stay well under a second on a mid-range phone.
const kdfIterations = 120000;

/// PBKDF2-HMAC-SHA256 (RFC 8018).
Uint8List pbkdf2(List<int> password, List<int> salt, int iterations, int length) {
  final hmac = Hmac(sha256, password);
  final out = BytesBuilder(copy: false);
  for (var block = 1; out.length < length; block++) {
    var u = hmac.convert([
      ...salt,
      (block >> 24) & 0xff,
      (block >> 16) & 0xff,
      (block >> 8) & 0xff,
      block & 0xff,
    ]).bytes;
    final t = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < t.length; j++) {
        t[j] ^= u[j];
      }
    }
    out.add(t);
  }
  return Uint8List.sublistView(out.takeBytes(), 0, length);
}

String _hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

/// Hashes a secret with PBKDF2 on a background isolate so the UI stays smooth.
Future<String> hashSecret(String secret, String salt, {int iterations = kdfIterations}) async {
  // Isolates aren't available on the web build (browser preview only).
  if (kIsWeb) return hashSecretSync(secret, salt, iterations: iterations);
  return Isolate.run(() => _hex(pbkdf2(utf8.encode(secret), utf8.encode(salt), iterations, 32)));
}

/// Synchronous variant (tests / tiny iteration counts).
String hashSecretSync(String secret, String salt, {int iterations = kdfIterations}) =>
    _hex(pbkdf2(utf8.encode(secret), utf8.encode(salt), iterations, 32));

/// Compares two strings in time independent of where they first differ.
bool constantTimeEquals(String a, String b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}

String newSalt([int bytes = 16]) {
  final r = Random.secure();
  return base64Url.encode(List<int>.generate(bytes, (_) => r.nextInt(256)));
}
