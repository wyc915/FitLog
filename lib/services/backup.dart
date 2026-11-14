import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/exercise_catalog.dart' show customFromJson;
import '../models/models.dart';
import '../providers/workout_provider.dart';
import 'storage.dart';

class BackupException implements Exception {
  /// i18n key
  final String code;
  BackupException(this.code);
}

class BackupSummary {
  final int days;
  final int entries;
  final int bodyRecords;
  final int customExercises;
  final DateTime? exportedAt;
  final String? username;
  BackupSummary(
    this.days,
    this.entries,
    this.bodyRecords,
    this.customExercises,
    this.exportedAt,
    this.username,
  );
}

/// Export / restore of one user's data as a single JSON file, plus a
/// spreadsheet-friendly CSV export.
class Backup {
  static const format = 1;

  static Map<String, dynamic> build(String uid, {String? username}) => {
    'app': 'FitLog',
    'format': format,
    'exportedAt': DateTime.now().toIso8601String(),
    'username': ?username,
    'workouts': Storage.I.getJson('workouts.$uid') ?? {},
    'customExercises': Storage.I.getJson('customEx.$uid') ?? [],
    'body': Storage.I.getJson('body.$uid') ?? {},
  };

  /// Largest backup file accepted (a decade of daily logs is ~2 MB).
  static const maxBytes = 10 * 1024 * 1024;

  static final _dateKey = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final _hhmm = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  static bool _isDateKey(Object? k) =>
      k is String && _dateKey.hasMatch(k) && DateTime.tryParse(k) != null;

  static void _check(bool ok) {
    if (!ok) throw BackupException('backupInvalid');
  }

  static void _range(num? v, num max) => _check(v == null || (v.isFinite && v >= 0 && v <= max));

  static void _len(String? v, int max) => _check(v == null || v.length <= max);

  /// Parses and strictly validates a backup file, returning a normalized
  /// copy (only known fields, sane ranges). Throws [BackupException].
  ///
  /// A backup is untrusted input: it may come from anywhere, so nothing is
  /// written unless every record passes validation.
  static Map<String, dynamic> parse(List<int> bytes) {
    if (bytes.length > maxBytes) throw BackupException('backupTooLarge');
    Object? j;
    try {
      var text = utf8.decode(bytes, allowMalformed: false);
      if (text.startsWith('﻿')) text = text.substring(1);
      j = jsonDecode(text);
    } catch (_) {
      throw BackupException('backupInvalid');
    }
    if (j is! Map || j['app'] != 'FitLog' || j['workouts'] is! Map) {
      throw BackupException('backupInvalid');
    }
    final fmt = j['format'];
    if (fmt != null && fmt is! num) throw BackupException('backupInvalid');
    if ((fmt as num? ?? 1) > format) throw BackupException('backupTooNew');

    try {
      // workouts
      final workouts = <String, dynamic>{};
      (j['workouts'] as Map).forEach((k, v) {
        _check(_isDateKey(k) && v is Map);
        final day = WorkoutDay.fromJson(Map<String, dynamic>.from(v as Map));
        _check(day.date == k);
        _check(day.entries.length <= 300);
        _len(day.note, 5000);
        for (final e in day.entries) {
          _check(e.id.isNotEmpty && e.id.length <= 64);
          _check(e.exerciseId.isNotEmpty && e.exerciseId.length <= 64);
          _check(e.time == null || _hhmm.hasMatch(e.time!));
          _check(e.sets.length <= 100);
          _len(e.note, 2000);
          _range(e.durationMin, 1440);
          _range(e.distanceKm, 1000);
          _range(e.calories, 100000);
          for (final st in e.sets) {
            _range(st.weight, 2000);
            _range(st.reps, 10000);
            _range(st.seconds, 86400);
          }
        }
        workouts[k as String] = day.toJson();
      });

      // custom exercises
      final custom = <Map<String, dynamic>>[];
      final rawCustom = j['customExercises'] ?? const [];
      _check(rawCustom is List && rawCustom.length <= 500);
      for (final c in rawCustom as List) {
        _check(c is Map);
        final m = Map<String, dynamic>.from(c as Map);
        final id = m['id'];
        _check(id is String && id.startsWith('custom_') && id.length <= 64);
        _check(m['zh'] is String && m['en'] is String);
        _len(m['zh'] as String, 60);
        _len(m['en'] as String, 60);
        custom.add(customFromJson(m).toJson());
      }

      // body
      final body = <String, dynamic>{};
      final rawBody = j['body'] ?? const {};
      _check(rawBody is Map);
      (rawBody as Map).forEach((k, v) {
        _check(_isDateKey(k) && v is Map);
        final r = BodyRecord.fromJson(Map<String, dynamic>.from(v as Map));
        _check(r.date == k);
        _range(r.weight, 500);
        _range(r.bodyFat, 100);
        _range(r.waist, 300);
        _len(r.note, 500);
        body[k as String] = r.toJson();
      });

      final user = j['username'];
      final at = j['exportedAt'];
      return {
        'app': 'FitLog',
        'format': format,
        if (at is String && at.length <= 40) 'exportedAt': at,
        if (user is String && user.length <= 64) 'username': user,
        'workouts': workouts,
        'customExercises': custom,
        'body': body,
      };
    } on BackupException {
      rethrow;
    } catch (_) {
      throw BackupException('backupInvalid');
    }
  }

  static BackupSummary summarize(Map<String, dynamic> m) {
    final w = Map<String, dynamic>.from(m['workouts'] as Map);
    var entries = 0;
    for (final v in w.values) {
      entries += ((v as Map)['entries'] as List?)?.length ?? 0;
    }
    return BackupSummary(
      w.length,
      entries,
      (m['body'] as Map?)?.length ?? 0,
      (m['customExercises'] as List?)?.length ?? 0,
      DateTime.tryParse(m['exportedAt'] as String? ?? ''),
      m['username'] as String?,
    );
  }

  /// Replaces the user's data with an already [parse]d backup.
  static Future<void> restore(String uid, Map<String, dynamic> m) async {
    await Storage.I.setJson('workouts.$uid', m['workouts']);
    await Storage.I.setJson('customEx.$uid', m['customExercises'] ?? []);
    await Storage.I.setJson('body.$uid', m['body'] ?? {});
  }

  /// Deletes previously exported files from the temp folder so plain-text
  /// copies of the user's data don't linger on the device.
  static Future<void> purgeExports() async {
    if (kIsWeb) return; // nothing is written to disk on the web
    try {
      final dir = await getTemporaryDirectory();
      await for (final f in dir.list()) {
        final name = f.uri.pathSegments.isEmpty ? '' : f.uri.pathSegments.last;
        if (f is File && name.startsWith('FitLog-') &&
            (name.endsWith('.json') || name.endsWith('.csv'))) {
          await f.delete();
        }
      }
    } catch (_) {
      // Best effort.
    }
  }

  static String _stamp() => DateFormat('yyyyMMdd-HHmm').format(DateTime.now());

  static Future<File> _write(String name, List<int> bytes) async {
    await purgeExports();
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes, flush: true);
    return f;
  }

  static Future<void> shareJson(String uid, {String? username}) async {
    final data = const JsonEncoder.withIndent(' ').convert(build(uid, username: username));
    await _share('FitLog-backup-${_stamp()}.json', utf8.encode(data), 'application/json', 'FitLog backup');
  }

  /// Shares a file; the web build hands it to the browser (share sheet on
  /// iPhone, download elsewhere) instead of writing a temp file.
  static Future<void> _share(String name, List<int> bytes, String mime, String subject) async {
    final XFile file;
    if (kIsWeb) {
      file = XFile.fromData(Uint8List.fromList(bytes), name: name, mimeType: mime);
    } else {
      file = XFile((await _write(name, bytes)).path, mimeType: mime);
    }
    await SharePlus.instance.share(
      ShareParams(files: [file], fileNameOverrides: [name], subject: subject),
    );
  }

  static String csv(WorkoutProvider w, String lang) {
    String q(Object? v) {
      var s = v?.toString() ?? '';
      // Neutralise spreadsheet formulas (CSV / formula injection): a note or
      // custom exercise name like "=HYPERLINK(...)" must stay plain text.
      if (v is String && s.isNotEmpty && '=+-@\t\r'.contains(s[0])) s = "'$s";
      return (s.contains(',') || s.contains('"') || s.contains('\n'))
          ? '"${s.replaceAll('"', '""')}"'
          : s;
    }

    final rows = <List<Object?>>[
      [
        'date',
        'time',
        'exercise',
        'group',
        'set',
        'weight_kg',
        'reps',
        'seconds',
        'duration_min',
        'distance_km',
        'calories',
        'note',
      ],
    ];
    final days = w.daysInRange(DateTime(1970), DateTime(2200));
    for (final d in days) {
      for (final e in d.entries) {
        final ex = w.exercise(e.exerciseId);
        final base = [d.date, e.time, ex.name(lang), ex.group.name];
        if (e.sets.isEmpty) {
          rows.add([...base, '', '', '', '', e.durationMin, e.distanceKm, e.calories, e.note]);
        } else {
          for (var i = 0; i < e.sets.length; i++) {
            final s = e.sets[i];
            rows.add([
              ...base,
              i + 1,
              s.weight,
              s.reps,
              s.seconds,
              e.durationMin,
              e.distanceKm,
              e.calories,
              i == 0 ? e.note : '',
            ]);
          }
        }
      }
    }
    return rows.map((r) => r.map(q).join(',')).join('\r\n');
  }

  static Future<void> shareCsv(WorkoutProvider w, String lang) async {
    // BOM so Excel opens UTF-8 (Chinese names) correctly.
    await _share('FitLog-${_stamp()}.csv', utf8.encode('﻿${csv(w, lang)}'), 'text/csv', 'FitLog CSV');
  }
}
