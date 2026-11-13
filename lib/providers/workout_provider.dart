import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../data/exercise_catalog.dart';
import '../models/models.dart';
import '../services/storage.dart';

final _keyFmt = DateFormat('yyyy-MM-dd');
String dayKey(DateTime d) => _keyFmt.format(d);
DateTime parseDayKey(String k) => _keyFmt.parse(k);

/// All workout data for the signed-in user, persisted on-device.
class WorkoutProvider extends ChangeNotifier {
  String? _uid;
  final Map<String, WorkoutDay> _days = {};
  final List<Exercise> _custom = [];

  String? get uid => _uid;
  List<Exercise> get customExercises => List.unmodifiable(_custom);
  List<Exercise> get allExercises => [...builtInExercises, ..._custom];

  /// Called by the proxy provider whenever the auth user changes.
  void bindUser(String? uid, {bool force = false}) {
    if (uid == _uid && !force) return;
    _uid = uid;
    _prCache = null;
    _days.clear();
    _custom.clear();
    if (uid != null) {
      final j = Storage.I.getJson('workouts.$uid');
      if (j is Map) {
        j.forEach((k, v) => _days[k as String] = WorkoutDay.fromJson(Map<String, dynamic>.from(v)));
      }
      final c = Storage.I.getJson('customEx.$uid');
      if (c is List) {
        _custom.addAll(c.map((e) => customFromJson(Map<String, dynamic>.from(e))));
      }
    }
    notifyListeners();
  }

  /// Re-reads everything from storage (after a backup restore).
  void reload() => bindUser(_uid, force: true);

  @override
  void notifyListeners() {
    _prCache = null;
    super.notifyListeners();
  }

  Future<void> _save() async {
    if (_uid == null) return;
    await Storage.I.setJson('workouts.$_uid', _days.map((k, v) => MapEntry(k, v.toJson())));
  }

  Exercise exercise(String id) =>
      builtInById(id) ??
      _custom.where((e) => e.id == id).firstOrNull ??
      Exercise(
        id: id,
        group: MuscleGroup.other,
        type: TrackType.weightReps,
        zh: id,
        en: id,
        icon: groupIcons[MuscleGroup.other]!,
      );

  WorkoutDay? day(DateTime d) => _days[dayKey(d)];
  List<WorkoutEntry> entriesFor(DateTime d) => _days[dayKey(d)]?.entries ?? const [];
  bool hasWorkout(DateTime d) => entriesFor(d).isNotEmpty;

  /// Days with entries in a given month, newest first.
  List<WorkoutDay> daysInMonth(DateTime month) {
    final prefix = DateFormat('yyyy-MM').format(month);
    final list =
        _days.values.where((d) => d.date.startsWith(prefix) && d.entries.isNotEmpty).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  /// Days with entries in [start, end) (date-only), oldest first.
  List<WorkoutDay> daysInRange(DateTime start, DateTime end) {
    final a = dayKey(start), b = dayKey(end);
    final list =
        _days.values
            .where(
              (d) => d.entries.isNotEmpty && d.date.compareTo(a) >= 0 && d.date.compareTo(b) < 0,
            )
            .toList()
          ..sort((x, y) => x.date.compareTo(y.date));
    return list;
  }

  /// Consecutive days with workouts ending today (or yesterday).
  int get streak {
    var d = DateTime.now();
    if (!hasWorkout(d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (hasWorkout(d)) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  WorkoutDay _ensure(DateTime d) => _days.putIfAbsent(dayKey(d), () => WorkoutDay(date: dayKey(d)));

  void _cleanup(DateTime d) {
    final k = dayKey(d);
    if (_days[k]?.isEmpty ?? false) _days.remove(k);
  }

  /// Every logged session of an exercise, oldest first.
  List<(DateTime, WorkoutEntry)> history(String exerciseId) {
    final days = _days.values.toList()..sort((a, b) => a.date.compareTo(b.date));
    return [
      for (final d in days)
        for (final e in d.entries)
          if (e.exerciseId == exerciseId) (parseDayKey(d.date), e),
    ];
  }

  /// The most recent session of [exerciseId] strictly before [date].
  (DateTime, WorkoutEntry)? lastBefore(String exerciseId, DateTime date, {String? excludeId}) {
    final k = dayKey(date);
    final keys = _days.keys.where((x) => x.compareTo(k) < 0).toList()..sort();
    for (final key in keys.reversed) {
      final e = _days[key]!.entries.lastWhere(
        (x) => x.exerciseId == exerciseId && x.id != excludeId,
        orElse: () => _none,
      );
      if (!identical(e, _none)) return (parseDayKey(key), e);
    }
    return null;
  }

  static final _none = WorkoutEntry(id: '', exerciseId: '');

  /// Heaviest weight across all sessions, ignoring [excludeId].
  double bestWeight(String exerciseId, {String? excludeId}) {
    var best = 0.0;
    for (final d in _days.values) {
      for (final e in d.entries) {
        if (e.exerciseId != exerciseId || e.id == excludeId) continue;
        for (final st in e.sets) {
          if ((st.weight ?? 0) > best) best = st.weight!;
        }
      }
    }
    return best;
  }

  /// True when [e] lifts more than every *other* session of the exercise
  /// (and there is at least one earlier weighted session to beat).
  bool isNewRecord(WorkoutEntry e) {
    final w = e.maxWeight;
    if (w <= 0) return false;
    final prev = bestWeight(e.exerciseId, excludeId: e.id);
    return prev > 0 && w > prev;
  }

  Set<String>? _prCache;

  /// Ids of entries that set a new heaviest-weight record at the time they
  /// were done (chronological; the very first session doesn't count).
  Set<String> get prEntryIds {
    if (_prCache != null) return _prCache!;
    final best = <String, double>{};
    final out = <String>{};
    final keys = _days.keys.toList()..sort();
    for (final k in keys) {
      for (final e in _days[k]!.entries) {
        final w = e.maxWeight;
        if (w <= 0) continue;
        final prev = best[e.exerciseId];
        if (prev != null && w > prev) out.add(e.id);
        if (prev == null || w > prev) best[e.exerciseId] = w;
      }
    }
    return _prCache = out;
  }

  /// New entry, pre-filled with the previous session's sets when there is one.
  WorkoutEntry newEntry(String exerciseId, {String? time, DateTime? date}) {
    final ex = exercise(exerciseId);
    final last = lastBefore(exerciseId, date ?? DateTime.now().add(const Duration(days: 1)));
    if (last != null) {
      final p = last.$2;
      return WorkoutEntry(
        id: const Uuid().v4(),
        exerciseId: exerciseId,
        sets: p.sets.map((x) => x.copy()).toList(),
        durationMin: p.durationMin,
        distanceKm: p.distanceKm,
        calories: p.calories,
        time: time,
      );
    }
    final sets = switch (ex.type) {
      TrackType.cardio => <SetRecord>[],
      TrackType.time => [SetRecord(seconds: 60)],
      TrackType.reps => [SetRecord(reps: 10)],
      TrackType.weightReps => [SetRecord(weight: 20, reps: 10)],
    };
    return WorkoutEntry(
      id: const Uuid().v4(),
      exerciseId: exerciseId,
      sets: sets,
      durationMin: ex.type == TrackType.cardio ? 30 : null,
      time: time,
    );
  }

  void upsertEntry(DateTime d, WorkoutEntry e) {
    final day = _ensure(d);
    final i = day.entries.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      day.entries[i] = e;
    } else {
      day.entries.add(e);
    }
    notifyListeners();
    _save();
  }

  void addEntries(DateTime d, List<WorkoutEntry> list) {
    _ensure(d).entries.addAll(list);
    notifyListeners();
    _save();
  }

  void removeEntry(DateTime d, String entryId) {
    _days[dayKey(d)]?.entries.removeWhere((x) => x.id == entryId);
    _cleanup(d);
    notifyListeners();
    _save();
  }

  void reorder(DateTime d, int oldIndex, int newIndex) {
    final list = _days[dayKey(d)]?.entries;
    if (list == null) return;
    list.insert(newIndex, list.removeAt(oldIndex));
    notifyListeners();
    _save();
  }

  /// Sorts by start time when every entry has one (flow mode).
  void sortByTimeIfComplete(DateTime d) {
    final list = _days[dayKey(d)]?.entries;
    if (list == null || list.any((e) => e.time == null)) return;
    list.sort((a, b) => a.time!.compareTo(b.time!));
    notifyListeners();
    _save();
  }

  void setNote(DateTime d, String note) {
    _ensure(d).note = note;
    _cleanup(d);
    notifyListeners();
    _save();
  }

  void clearDay(DateTime d) {
    _days.remove(dayKey(d));
    notifyListeners();
    _save();
  }

  Future<void> clearAll() async {
    _days.clear();
    notifyListeners();
    await _save();
  }

  Exercise addCustomExercise(String name, MuscleGroup g, TrackType t) {
    final ex = Exercise(
      id: 'custom_${const Uuid().v4().substring(0, 8)}',
      group: g,
      type: t,
      zh: name,
      en: name,
      icon: groupIcons[g]!,
      custom: true,
    );
    _custom.add(ex);
    if (_uid != null) {
      Storage.I.setJson('customEx.$_uid', _custom.map((e) => e.toJson()).toList());
    }
    notifyListeners();
    return ex;
  }
}
