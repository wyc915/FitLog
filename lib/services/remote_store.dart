import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

enum SyncStatus {
  /// Everything is saved on the server.
  ok,

  /// The server can't be reached; changes are kept and retried.
  offline,

  /// Another device changed the same data; this copy must reload.
  conflict,
}

class _Op {
  _Op(this.key, this.value);
  final String key;
  String? value; // null = delete
}

/// Mirror of the server's key/value data (see `bin/fitlog_server.dart`).
///
/// Reads come from memory; writes update memory at once and are sent to the
/// server in order in the background, each tagged with the revision it was
/// based on so a stale copy can never overwrite newer data.
class RemoteStore {
  RemoteStore(this.base, {http.Client? client}) : _client = client ?? http.Client();

  /// The app's base URL; the API lives at `<base>api/...`.
  final Uri base;
  final http.Client _client;

  final cache = <String, String>{};
  final _revs = <String, int>{};
  int _globalRev = 0;

  final status = ValueNotifier(SyncStatus.ok);
  final _queue = <_Op>[];
  bool _running = false;
  Duration retryDelay = const Duration(seconds: 5);

  static const _headers = {'X-FitLog': '1'};

  bool get hasPending => _queue.isNotEmpty;

  Uri _u(String path, [Map<String, String>? q]) =>
      base.resolve('api/$path').replace(queryParameters: q);

  /// Downloads everything. Throws when the server can't be reached.
  Future<void> load() async {
    final r = await _client.get(_u('kv'), headers: _headers).timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) throw http.ClientException('HTTP ${r.statusCode}');
    final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    cache
      ..clear()
      ..addAll(Map<String, String>.from(j['data'] as Map));
    _revs
      ..clear()
      ..addAll((j['revs'] as Map).map((k, v) => MapEntry(k as String, (v as num).toInt())));
    _globalRev = (j['rev'] as num).toInt();
  }

  void put(String key, String value) {
    cache[key] = value;
    _enqueue(key, value);
  }

  void delete(String key) {
    cache.remove(key);
    _enqueue(key, null);
  }

  void _enqueue(String key, String? value) {
    // Coalesce with a queued (not yet sent) write of the same key.
    final pending = _queue.skip(_running ? 1 : 0).where((o) => o.key == key).firstOrNull;
    if (pending != null) {
      pending.value = value;
    } else {
      _queue.add(_Op(key, value));
    }
    _drain();
  }

  Future<void> _drain() async {
    if (_running || status.value == SyncStatus.conflict) return;
    _running = true;
    try {
      while (_queue.isNotEmpty) {
        final op = _queue.first;
        final q = {'rev': '${_revs[op.key] ?? 0}'};
        final uri = _u('kv/${Uri.encodeComponent(op.key)}', q);
        http.Response r;
        try {
          r = await (op.value == null
                  ? _client.delete(uri, headers: _headers)
                  : _client.put(
                      uri,
                      headers: {..._headers, 'Content-Type': 'text/plain; charset=utf-8'},
                      body: utf8.encode(op.value!),
                    ))
              .timeout(const Duration(seconds: 20));
        } catch (_) {
          status.value = SyncStatus.offline;
          await Future<void>.delayed(retryDelay);
          continue;
        }
        if (r.statusCode == 409) {
          status.value = SyncStatus.conflict;
          return;
        }
        if (r.statusCode != 200) {
          status.value = SyncStatus.offline;
          await Future<void>.delayed(retryDelay);
          continue;
        }
        final j = jsonDecode(r.body) as Map<String, dynamic>;
        if (op.value == null) {
          _revs.remove(op.key);
        } else {
          _revs[op.key] = (j['rev'] as num).toInt();
        }
        _globalRev = (j['global'] as num).toInt();
        _queue.removeAt(0);
        if (_queue.isEmpty) status.value = SyncStatus.ok;
      }
    } finally {
      _running = false;
    }
  }

  /// True when another device has saved something since this copy loaded.
  /// Only meaningful with nothing pending; returns false when offline.
  Future<bool> changedElsewhere() async {
    if (hasPending || status.value != SyncStatus.ok) return false;
    try {
      final r = await _client.get(_u('rev'), headers: _headers).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return false;
      final rev = ((jsonDecode(r.body) as Map)['rev'] as num).toInt();
      return rev != _globalRev && !hasPending;
    } catch (_) {
      return false;
    }
  }

  /// Waits until every queued write reached the server (tests).
  @visibleForTesting
  Future<void> flush() async {
    while (_queue.isNotEmpty && status.value != SyncStatus.conflict) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }
}
