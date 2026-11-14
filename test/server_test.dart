import 'dart:convert';
import 'dart:io';

import 'package:fitlog/services/remote_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../bin/fitlog_server.dart';

void main() {
  late Directory tmp;
  late HttpServer server;
  late Uri base;

  Future<void> start() async {
    final web = Directory('${tmp.path}/web')..createSync(recursive: true);
    File('${web.path}/index.html').writeAsStringSync('<h1>FitLog</h1>');
    File('${tmp.path}/secret.txt').writeAsStringSync('nope');
    final app = FitLogServer(store: KvStore(Directory('${tmp.path}/data')), webRoot: web);
    server = await HttpServer.bind('127.0.0.1', 0);
    server.listen(app.handle);
    base = Uri.parse('http://127.0.0.1:${server.port}/');
  }

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('fitlog_srv');
    await start();
  });

  tearDown(() async {
    await server.close(force: true);
    tmp.deleteSync(recursive: true);
  });

  test('writes reach the server and survive a restart', () async {
    final a = RemoteStore(base);
    await a.load();
    a.put('fitlog.users', '[1]');
    a.put('fitlog.workouts.u1', '{"x":1}');
    a.put('fitlog.workouts.u1', '{"x":2}');
    a.delete('fitlog.users');
    await a.flush();
    expect(a.status.value, SyncStatus.ok);

    await server.close(force: true);
    await start(); // reload from disk
    final b = RemoteStore(base);
    await b.load();
    expect(b.cache, {'fitlog.workouts.u1': '{"x":2}'});
  });

  test('a stale copy gets a conflict instead of overwriting', () async {
    final phone = RemoteStore(base);
    final pc = RemoteStore(base);
    await phone.load();
    await pc.load();
    pc.put('fitlog.body.u1', 'from pc');
    await pc.flush();

    expect(await phone.changedElsewhere(), isTrue);
    phone.put('fitlog.body.u1', 'stale phone');
    await phone.flush();
    expect(phone.status.value, SyncStatus.conflict);

    final fresh = RemoteStore(base);
    await fresh.load();
    expect(fresh.cache['fitlog.body.u1'], 'from pc');
  });

  test('offline writes are retried', () async {
    final a = RemoteStore(base)..retryDelay = const Duration(milliseconds: 50);
    await a.load();
    final port = server.port;
    await server.close(force: true);
    a.put('fitlog.settings', 'v1');
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(a.status.value, SyncStatus.offline);

    final web = Directory('${tmp.path}/web');
    final app = FitLogServer(store: KvStore(Directory('${tmp.path}/data')), webRoot: web);
    server = await HttpServer.bind('127.0.0.1', port);
    server.listen(app.handle);
    await a.flush();
    expect(a.status.value, SyncStatus.ok);
  });

  test('API needs the X-FitLog header and valid keys', () async {
    final c = http.Client();
    expect((await c.get(base.resolve('api/kv'))).statusCode, 403);
    final h = {'X-FitLog': '1'};
    expect((await c.put(base.resolve('api/kv/a%2Fb?rev=0'), headers: h, body: 'x')).statusCode, 400);
    expect((await c.put(base.resolve('api/kv/ok?rev=x'), headers: h, body: 'x')).statusCode, 400);
    expect((await c.put(base.resolve('api/kv/ok?rev=0'), headers: h, body: 'x')).statusCode, 200);
    expect((await c.put(base.resolve('api/kv/ok?rev=0'), headers: h, body: 'y')).statusCode, 409);
    c.close();
  });

  test('static files stay inside the web folder', () async {
    final c = http.Client();
    final home = await c.get(base);
    expect(home.statusCode, 200);
    expect(home.body, contains('FitLog'));
    // Raw request so the client can't normalise the "..".
    final s = await Socket.connect('127.0.0.1', server.port);
    s.write('GET /../secret.txt HTTP/1.1\r\nHost: x\r\nConnection: close\r\n\r\n');
    final raw = await utf8.decoder.bind(s).join();
    expect(raw, isNot(contains('nope')));
    expect((await c.get(base.resolve('%2e%2e/secret.txt'))).body, isNot(contains('nope')));
    c.close();
  });

  test('snapshot is kept before the first write of the day', () async {
    final a = RemoteStore(base);
    await a.load();
    a.put('k1', 'v');
    await a.flush();
    a.put('k2', 'v');
    await a.flush();
    final snaps = Directory('${tmp.path}/data/snapshots').listSync();
    expect(snaps, hasLength(1));
  });
}
