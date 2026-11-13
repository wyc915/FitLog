import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fitlog/models/models.dart';
import 'package:fitlog/providers/auth_provider.dart';
import 'package:fitlog/providers/lock_provider.dart';
import 'package:fitlog/providers/workout_provider.dart';
import 'package:fitlog/services/backup.dart';
import 'package:fitlog/services/crypto_utils.dart';
import 'package:fitlog/services/storage.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Storage.init();
  });

  test('PBKDF2 matches RFC test vectors', () {
    expect(_hex(pbkdf2(utf8.encode('password'), utf8.encode('salt'), 1, 32)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b');
    expect(_hex(pbkdf2(utf8.encode('password'), utf8.encode('salt'), 4096, 32)),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a');
    expect(constantTimeEquals('abc', 'abc'), true);
    expect(constantTimeEquals('abc', 'abd'), false);
    expect(constantTimeEquals('abc', 'abcd'), false);
  });

  test('passwords use PBKDF2; legacy hashes verify and get upgraded', () async {
    final a = AuthProvider()..load();
    await expectLater(
        a.register(username: 'shorty', password: '1234567'),
        throwsA(isA<AuthException>().having((e) => e.code, 'code', 'errPasswordShort')));
    await a.register(username: 'carol', password: 'longpassword');
    final stored = (Storage.I.getJson('users') as List).first as Map;
    expect(stored['kdf'], kdfName);
    expect(stored['iter'], kdfIterations);

    // An account created by v1 (iterated SHA-256, no kdf field).
    String legacy(String pw, String salt) {
      final bytes = utf8.encode('$salt:$pw');
      var d = sha256.convert(bytes);
      for (var i = 0; i < 4999; i++) {
        d = sha256.convert([...d.bytes, ...bytes]);
      }
      return d.toString();
    }

    await Storage.I.setJson('users', [
      {
        'id': 'old1',
        'username': 'olduser',
        'displayName': 'Old',
        'salt': 'abc',
        'hash': legacy('oldpass1', 'abc'),
        'createdAt': '2026-01-01T00:00:00.000',
      },
    ]);
    final b = AuthProvider()..load();
    await b.login('olduser', 'oldpass1');
    final up = (Storage.I.getJson('users') as List).first as Map;
    expect(up['kdf'], kdfName);
    expect(up['salt'], isNot('abc'));
    await b.logout();
    await b.login('olduser', 'oldpass1'); // still works after the upgrade
    expect(b.loggedIn, true);
  });

  test('login is throttled after repeated failures, across restarts', () async {
    var t = DateTime(2026, 11, 13, 10);
    final a = AuthProvider()
      ..now = (() => t)
      ..load();
    await a.register(username: 'dave', password: 'correcthorse');
    await a.logout();
    for (var i = 0; i < AuthProvider.freeAttempts; i++) {
      await expectLater(a.login('dave', 'wrong-pass'), throwsA(isA<AuthException>()));
    }
    // A fresh provider (= app restart) still sees the lockout.
    final b = AuthProvider()
      ..now = (() => t)
      ..load();
    await expectLater(
        b.login('dave', 'correcthorse'),
        throwsA(isA<AuthException>().having((e) => e.code, 'code', 'errTooManyAttempts')));
    t = t.add(const Duration(seconds: 31));
    await b.login('dave', 'correcthorse');
    expect(b.loggedIn, true);
  });

  test('PIN failures persist across restarts and block further tries', () async {
    final l = LockProvider()..bindUser('p9');
    await l.setPin('2468');
    for (var i = 0; i < 3; i++) {
      expect(await l.tryUnlock('0000'), false);
    }
    final relaunch = LockProvider()..bindUser('p9');
    expect(relaunch.failed, 3);
    expect(relaunch.locked, true);
    await relaunch.tryUnlock('1111');
    await relaunch.tryUnlock('1111');
    expect(relaunch.tooManyAttempts, true);
    expect(await relaunch.tryUnlock('2468'), false); // even the right PIN
    // A password login (non-first bind) clears the counter.
    relaunch
      ..bindUser(null)
      ..bindUser('p9');
    expect(relaunch.failed, 0);
    expect(await relaunch.tryUnlock('2468'), true);
  });

  test('background relock with a bounded grace period for system dialogs', () async {
    var t = DateTime(2026, 11, 13, 10);
    final l = LockProvider()
      ..now = (() => t)
      ..bindUser('r9');
    await l.setPin('1357');
    l.unlock();
    l.suspendAutoLock = true; // e.g. file picker open
    l.onLifecycle(AppLifecycleState.paused);
    t = t.add(const Duration(minutes: 2));
    l.onLifecycle(AppLifecycleState.resumed);
    expect(l.locked, false);
    l.onLifecycle(AppLifecycleState.paused);
    t = t.add(const Duration(minutes: 6));
    l.onLifecycle(AppLifecycleState.resumed);
    expect(l.locked, true); // a suspension can't keep the app open forever
  });

  test('backup import rejects malformed or hostile files', () {
    List<int> enc(Object o) => utf8.encode(jsonEncode(o));
    Matcher bad(String code) =>
        throwsA(isA<BackupException>().having((e) => e.code, 'code', code));
    Map<String, dynamic> withDay(Map<String, dynamic> entry) => {
          'app': 'FitLog',
          'workouts': {
            '2026-11-12': {
              'date': '2026-11-12',
              'entries': [entry],
            },
          },
        };
    final ok = withDay({
      'id': 'e1',
      'ex': 'bench_press',
      'sets': [
        {'w': 50, 'r': 5},
      ],
      'time': '09:00',
    });
    expect(Backup.parse(enc(ok))['workouts'], isNotEmpty);
    // Unknown keys are dropped from the normalized result.
    expect(Backup.parse(enc({...ok, 'evil': 1})).containsKey('evil'), false);

    expect(() => Backup.parse(List.filled(Backup.maxBytes + 1, 32)), bad('backupTooLarge'));
    expect(() => Backup.parse(enc({...ok, 'workouts': {'../../x': {}}})), bad('backupInvalid'));
    expect(
        () => Backup.parse(enc(withDay({
              'id': 'e1',
              'ex': 'bench_press',
              'sets': [
                {'w': -5, 'r': 5},
              ],
            }))),
        bad('backupInvalid'));
    expect(
        () => Backup.parse(enc(withDay({'id': 'e1', 'ex': 'bench_press', 'time': '99:99'}))),
        bad('backupInvalid'));
    expect(
        () => Backup.parse(enc({
              ...ok,
              'customExercises': [
                {'id': 'bench_press', 'group': 'chest', 'type': 'weightReps', 'zh': 'x', 'en': 'x'},
              ],
            })),
        bad('backupInvalid')); // can't shadow a built-in exercise
    expect(() => Backup.parse(enc({...ok, 'format': 'x'})), bad('backupInvalid'));
    expect(
        () => Backup.parse(enc({
              ...ok,
              'body': {
                '2026-11-12': {'date': '2026-11-12', 'w': 'heavy'},
              },
            })),
        bad('backupInvalid'));
  });

  test('CSV export neutralises spreadsheet formulas', () {
    final w = WorkoutProvider()..bindUser('csv1');
    final ex = w.addCustomExercise('=HYPERLINK("http://x")', MuscleGroup.legs, TrackType.reps);
    w.addEntries(DateTime(2026, 11, 12), [w.newEntry(ex.id)..note = '+cmd']);
    final csv = Backup.csv(w, 'en');
    expect(csv, contains("'=HYPERLINK"));
    expect(csv, contains("'+cmd"));
    expect(csv, isNot(contains(',=HYPERLINK')));
  });
}
