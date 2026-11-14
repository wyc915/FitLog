// FitLog home server: serves the web build and keeps the data on this PC.
//
//   flutter build web
//   dart run bin/fitlog_server.dart            # http://127.0.0.1:8787
//   tailscale serve --bg --https=8443 http://127.0.0.1:8787
//                                              # https://<pc>.<tailnet>.ts.net:8443
// (Always pass --https=8443: without it serve takes port 443 and replaces
// whatever else this PC already serves there.)
//
// Options: --port 8787  --host 127.0.0.1  --data <dir>  --web build/web
//
// It listens on localhost only by default, so nothing on the LAN can reach
// it; Tailscale (`tailscale serve`) is the only way in from the phone.
//
// Data API (all requests need the header `X-FitLog: 1`):
//   GET    /api/kv          -> {"rev": g, "data": {key: value}, "revs": {key: rev}}
//   GET    /api/rev         -> {"rev": g}
//   PUT    /api/kv/<key>?rev=<expected>   body = value (UTF-8 text)
//   DELETE /api/kv/<key>?rev=<expected>
// A write whose expected rev doesn't match the stored one gets 409, so a
// stale tab can't silently overwrite newer data from another device.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

const _maxBody = 16 * 1024 * 1024;
const _keepSnapshots = 30;
final _keyRe = RegExp(r'^[A-Za-z0-9._:-]{1,200}$');

const _types = {
  'html': 'text/html; charset=utf-8',
  'js': 'text/javascript; charset=utf-8',
  'mjs': 'text/javascript; charset=utf-8',
  'json': 'application/json',
  'css': 'text/css; charset=utf-8',
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'svg': 'image/svg+xml',
  'ico': 'image/x-icon',
  'wasm': 'application/wasm',
  'otf': 'font/otf',
  'ttf': 'font/ttf',
  'woff2': 'font/woff2',
  'txt': 'text/plain; charset=utf-8',
};

/// Key/value store persisted as one JSON file, written atomically, with a
/// daily snapshot kept in `<data>/snapshots`.
class KvStore {
  KvStore(this.dir) {
    dir.createSync(recursive: true);
    final f = _file;
    if (f.existsSync()) {
      final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      rev = (j['rev'] as num?)?.toInt() ?? 0;
      (j['items'] as Map? ?? {}).forEach((k, v) {
        final m = v as Map;
        values[k as String] = m['v'] as String;
        revs[k] = (m['r'] as num).toInt();
      });
    }
  }

  final Directory dir;
  final values = <String, String>{};
  final revs = <String, int>{};
  int rev = 0;

  File get _file => File('${dir.path}${Platform.pathSeparator}fitlog-data.json');

  /// Returns the key's new rev, or null when [expected] is stale.
  int? put(String key, String value, int expected) {
    if ((revs[key] ?? 0) != expected) return null;
    final r = expected + 1;
    values[key] = value;
    revs[key] = r;
    rev++;
    _save();
    return r;
  }

  bool delete(String key, int expected) {
    if ((revs[key] ?? 0) != expected) return false;
    if (values.remove(key) != null) {
      revs.remove(key);
      rev++;
      _save();
    }
    return true;
  }

  void _save() {
    _snapshot();
    final tmp = File('${_file.path}.tmp');
    tmp.writeAsStringSync(
      jsonEncode({
        'rev': rev,
        'items': {
          for (final k in values.keys) k: {'v': values[k], 'r': revs[k]},
        },
      }),
      flush: true,
    );
    tmp.renameSync(_file.path);
  }

  /// Before the first write of each day, keep a copy of yesterday's file.
  void _snapshot() {
    if (!_file.existsSync()) return;
    final snaps = Directory('${dir.path}${Platform.pathSeparator}snapshots')
      ..createSync(recursive: true);
    final d = DateTime.now();
    final day =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final target = File('${snaps.path}${Platform.pathSeparator}fitlog-data-$day.json');
    if (target.existsSync()) return;
    _file.copySync(target.path);
    final all = snaps.listSync().whereType<File>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final f in all.take((all.length - _keepSnapshots).clamp(0, all.length))) {
      f.deleteSync();
    }
  }
}

class FitLogServer {
  FitLogServer({required this.store, required this.webRoot});

  final KvStore store;
  final Directory webRoot;

  Future<void> handle(HttpRequest req) async {
    final res = req.response;
    res.headers
      ..set('X-Content-Type-Options', 'nosniff')
      ..set('Referrer-Policy', 'no-referrer')
      ..set('X-Frame-Options', 'DENY');
    try {
      final path = req.uri.path;
      if (path == '/api' || path.startsWith('/api/')) {
        await _api(req, path.substring(4));
      } else if (req.method == 'GET' || req.method == 'HEAD') {
        await _static(req, path);
      } else {
        _status(res, HttpStatus.methodNotAllowed);
      }
    } catch (e) {
      stderr.writeln('error: $e');
      try {
        _status(res, HttpStatus.internalServerError);
      } catch (_) {}
    }
    await res.close();
  }

  Future<void> _api(HttpRequest req, String sub) async {
    final res = req.response;
    res.headers.set('Cache-Control', 'no-store');
    // A custom header can't be sent cross-origin without a CORS preflight,
    // which this server never approves -> other sites can't write here.
    if (req.headers.value('X-FitLog') != '1') return _status(res, HttpStatus.forbidden);

    if (sub == '/kv' && req.method == 'GET') {
      return _json(res, {'rev': store.rev, 'data': store.values, 'revs': store.revs});
    }
    if (sub == '/rev' && req.method == 'GET') return _json(res, {'rev': store.rev});

    if (sub.startsWith('/kv/')) {
      final key = Uri.decodeComponent(sub.substring(4));
      final expected = int.tryParse(req.uri.queryParameters['rev'] ?? '');
      if (!_keyRe.hasMatch(key) || expected == null || expected < 0) {
        return _status(res, HttpStatus.badRequest);
      }
      if (req.method == 'PUT') {
        final body = await _readBody(req);
        if (body == null) return _status(res, HttpStatus.requestEntityTooLarge);
        final String value;
        try {
          value = utf8.decode(body);
        } on FormatException {
          return _status(res, HttpStatus.badRequest);
        }
        final r = store.put(key, value, expected);
        if (r == null) return _conflict(res, key);
        return _json(res, {'rev': r, 'global': store.rev});
      }
      if (req.method == 'DELETE') {
        if (!store.delete(key, expected)) return _conflict(res, key);
        return _json(res, {'rev': 0, 'global': store.rev});
      }
    }
    _status(res, HttpStatus.notFound);
  }

  void _conflict(HttpResponse res, String key) {
    res.statusCode = HttpStatus.conflict;
    _json(res, {'rev': store.revs[key] ?? 0, 'global': store.rev}, status: HttpStatus.conflict);
  }

  Future<List<int>?> _readBody(HttpRequest req) async {
    if (req.contentLength > _maxBody) return null;
    final out = BytesBuilder(copy: false);
    await for (final chunk in req) {
      out.add(chunk);
      if (out.length > _maxBody) return null;
    }
    return out.takeBytes();
  }

  Future<void> _static(HttpRequest req, String path) async {
    final res = req.response;
    final segs = Uri.decodeComponent(path).split('/').where((s) => s.isNotEmpty).toList();
    if (segs.any((s) => s == '..' || s.contains('\\') || s.contains(':'))) {
      return _status(res, HttpStatus.badRequest);
    }
    var file = File([webRoot.path, ...segs].join(Platform.pathSeparator));
    if (segs.isEmpty || FileSystemEntity.isDirectorySync(file.path)) {
      file = File('${file.path}${Platform.pathSeparator}index.html');
    }
    if (!file.existsSync()) return _status(res, HttpStatus.notFound);
    final name = file.path.split(Platform.pathSeparator).last;
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    res.headers
      ..set('Content-Type', _types[ext] ?? 'application/octet-stream')
      // Always revalidate so a new build reaches the phone right away.
      ..set('Cache-Control', 'no-cache');
    if (req.method == 'HEAD') return;
    await res.addStream(file.openRead());
  }

  void _json(HttpResponse res, Object body, {int status = HttpStatus.ok}) {
    res.statusCode = status;
    res.headers.contentType = ContentType.json;
    res.write(jsonEncode(body));
  }

  void _status(HttpResponse res, int code) => res.statusCode = code;
}

String _defaultDataDir() {
  final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '.';
  return '$home${Platform.pathSeparator}FitLogData';
}

Future<void> main(List<String> args) async {
  String opt(String name, String fallback) {
    final i = args.indexOf('--$name');
    return i >= 0 && i + 1 < args.length ? args[i + 1] : fallback;
  }

  final port = int.parse(opt('port', '8787'));
  final host = opt('host', '127.0.0.1');
  final dataDir = Directory(opt('data', _defaultDataDir()));
  final webRoot = Directory(opt('web', 'build${Platform.pathSeparator}web'));
  if (!File('${webRoot.path}${Platform.pathSeparator}index.html').existsSync()) {
    stderr.writeln('No web build at ${webRoot.absolute.path} - run `flutter build web` first.');
    exit(1);
  }
  final server = FitLogServer(store: KvStore(dataDir), webRoot: webRoot);
  final HttpServer http;
  try {
    http = await HttpServer.bind(host, port);
  } on SocketException catch (e) {
    stderr
      ..writeln("Can't listen on $host:$port (${e.osError?.message ?? e.message}).")
      ..writeln('Another program is probably using this port. Pick another one, e.g.:')
      ..writeln('  dart run bin/fitlog_server.dart --port 8788')
      ..writeln('  tailscale serve --bg --https=8443 http://127.0.0.1:8788');
    exit(1);
  }
  stdout
    ..writeln('FitLog server on http://$host:$port')
    ..writeln('  data: ${dataDir.absolute.path}')
    ..writeln('  web:  ${webRoot.absolute.path}');
  await for (final req in http) {
    // One request at a time keeps writes strictly ordered.
    await server.handle(req);
  }
}
