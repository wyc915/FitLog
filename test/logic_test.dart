import 'dart:convert';

import 'package:fitlog/data/report.dart';
import 'package:fitlog/models/models.dart';
import 'package:fitlog/providers/auth_provider.dart';
import 'package:fitlog/providers/body_provider.dart';
import 'package:fitlog/providers/lock_provider.dart';
import 'package:fitlog/services/backup.dart';
import 'package:fitlog/providers/workout_provider.dart';
import 'package:fitlog/services/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Storage.init();
  });

  test('register, logout, login, wrong password', () async {
    final a = AuthProvider()..load();
    await a.register(username: 'alice', password: 'secret123');
    expect(a.user?.username, 'alice');
    await a.logout();
    expect(a.loggedIn, false);
    await expectLater(a.login('alice', 'nope'), throwsA(isA<AuthException>()));
    await a.login('ALICE', 'secret123');
    expect(a.loggedIn, true);
    await expectLater(a.register(username: 'Alice', password: 'secret123'),
        throwsA(isA<AuthException>()));
  });

  test('report: period ranges and heaviest set per exercise', () {
    final (ws, we) = periodRange(ReportPeriod.week, DateTime(2026, 11, 12));
    expect(ws, DateTime(2026, 11, 9)); // Monday
    expect(we, DateTime(2026, 11, 16));
    final (ss, _) = periodRange(ReportPeriod.week, DateTime(2026, 11, 12), weekStartsMonday: false);
    expect(ss, DateTime(2026, 11, 8)); // Sunday

    final w = WorkoutProvider()..bindUser('r1');
    final a = w.newEntry('bench_press')
      ..sets = [SetRecord(weight: 40, reps: 10), SetRecord(weight: 50, reps: 5)];
    final b = w.newEntry('bench_press')..sets = [SetRecord(weight: 45, reps: 8)];
    w.addEntries(DateTime(2026, 11, 3), [a, w.newEntry('push_up')]);
    w.addEntries(DateTime(2026, 11, 20), [b]);
    w.addEntries(DateTime(2026, 10, 30), [w.newEntry('bench_press')..sets = [SetRecord(weight: 99, reps: 1)]]);

    final r = buildReport(w, ReportPeriod.month, DateTime(2026, 11, 15));
    expect(r.trainingDays, 2);
    expect(r.buckets.length, 30);
    expect(r.buckets[2], 2);
    final bench = r.bests.firstWhere((x) => x.exercise.id == 'bench_press');
    expect(bench.maxWeight, 50);
    expect(bench.maxWeightDate, DateTime(2026, 11, 3));
    expect(bench.sessions, 2);
    final year = buildReport(w, ReportPeriod.year, DateTime(2026, 6, 1));
    expect(year.buckets[10], 2);
    expect(year.buckets[9], 1);
  });

  test('workouts persist per user and reorder works', () async {
    final d = DateTime(2026, 11, 12);
    final w = WorkoutProvider()..bindUser('u1');
    final a = w.newEntry('bench_press', time: '09:00');
    final b = w.newEntry('squat', time: '09:30');
    final c = w.newEntry('running', time: '10:00');
    w.addEntries(d, [a, b, c]);
    w.reorder(d, 2, 0);
    expect(w.entriesFor(d).map((e) => e.exerciseId), ['running', 'bench_press', 'squat']);
    w.sortByTimeIfComplete(d);
    expect(w.entriesFor(d).first.exerciseId, 'bench_press');
    expect(w.entriesFor(d).first.volume, 200); // 20kg × 10

    await Future<void>.delayed(Duration.zero);
    final reloaded = WorkoutProvider()..bindUser('u1');
    expect(reloaded.entriesFor(d).length, 3);
    final other = WorkoutProvider()..bindUser('u2');
    expect(other.entriesFor(d), isEmpty);

    reloaded.removeEntry(d, a.id);
    reloaded.removeEntry(d, b.id);
    reloaded.removeEntry(d, c.id);
    expect(reloaded.day(d), isNull);
  });

  test('last-time prefill and PR detection', () {
    final w = WorkoutProvider()..bindUser('p1');
    final e1 = w.newEntry('bench_press')..sets = [SetRecord(weight: 40, reps: 8)];
    w.addEntries(DateTime(2026, 11, 1), [e1]);
    final e2 = w.newEntry('bench_press')..sets = [SetRecord(weight: 50, reps: 5), SetRecord(weight: 45, reps: 8)];
    w.addEntries(DateTime(2026, 11, 5), [e2]);

    // New entry on 11/10 copies the 11/05 sets.
    final n = w.newEntry('bench_press', date: DateTime(2026, 11, 11));
    expect(n.sets.map((s) => s.weight), [50, 45]);
    expect(n.id, isNot(e2.id));
    // Before 11/05 it copies 11/01 instead.
    expect(w.newEntry('bench_press', date: DateTime(2026, 11, 3)).sets.single.weight, 40);
    expect(w.lastBefore('bench_press', DateTime(2026, 11, 1)), isNull);

    expect(w.prEntryIds, {e2.id}); // first session never counts
    expect(w.bestWeight('bench_press', excludeId: e2.id), 40);
    n.sets = [SetRecord(weight: 52.5, reps: 3)];
    expect(w.isNewRecord(n), true);
    w.addEntries(DateTime(2026, 11, 10), [n]);
    expect(w.prEntryIds, {e2.id, n.id});
    expect(w.history('bench_press').length, 3);
  });

  test('body records and backup round-trip', () async {
    final w = WorkoutProvider()..bindUser('b1');
    w.addEntries(DateTime(2026, 11, 2), [w.newEntry('squat')]);
    w.addCustomExercise('Sled push', MuscleGroup.legs, TrackType.weightReps);
    final b = BodyProvider()..bindUser('b1');
    b.upsert(BodyRecord(date: '2026-11-01', weight: 72.4, bodyFat: 18));
    b.upsert(BodyRecord(date: '2026-11-08', weight: 71.9));
    expect(b.latestWith(BodyMetric.bodyFat)?.date, '2026-11-01');
    expect(b.records.map((r) => r.date), ['2026-11-01', '2026-11-08']);
    await Future<void>.delayed(Duration.zero);

    final bytes = utf8.encode(jsonEncode(Backup.build('b1', username: 'bob')));
    final parsed = Backup.parse(bytes);
    final sum = Backup.summarize(parsed);
    expect((sum.days, sum.entries, sum.bodyRecords, sum.customExercises), (1, 1, 2, 1));

    // Restore into a different account.
    await Backup.restore('b2', parsed);
    final w2 = WorkoutProvider()..bindUser('b2');
    final b2 = BodyProvider()..bindUser('b2');
    expect(w2.entriesFor(DateTime(2026, 11, 2)).single.exerciseId, 'squat');
    expect(w2.customExercises.single.zh, 'Sled push');
    expect(b2.records.last.weight, 71.9);

    expect(() => Backup.parse(utf8.encode('{"foo":1}')), throwsA(isA<BackupException>()));
    expect(() => Backup.parse(utf8.encode('not json')), throwsA(isA<BackupException>()));
    expect(Backup.csv(w, 'en').split('\r\n').length, 2);
  });

  test('PIN lock', () async {
    final l = LockProvider()..bindUser('l1');
    expect(l.enabled, false);
    expect(l.locked, false);
    await l.setPin('1234');
    expect(l.mode, LockMode.pin);
    expect(await l.tryUnlock('0000'), false);
    expect(l.failed, 1);
    expect(await l.tryUnlock('1234'), true);
    expect(l.failed, 0);

    // A fresh launch with the session restored starts locked.
    final launch = LockProvider()..bindUser('l1');
    expect(launch.locked, true);
    // Logging out and back in with the password does not.
    launch
      ..bindUser(null)
      ..bindUser('l1');
    expect(launch.locked, false);
    await launch.setMode(LockMode.off);
    expect((LockProvider()..bindUser('l1')).enabled, false);
  });
}
