import 'package:flutter/material.dart';

/// How an exercise is tracked.
enum TrackType {
  /// Sets of weight (kg) × reps — barbell / dumbbell / machine work.
  weightReps,

  /// Sets of reps only (optional added weight) — bodyweight moves.
  reps,

  /// Sets of seconds — isometric holds such as plank.
  time,

  /// One block of duration / distance / calories — cardio.
  cardio,
}

enum MuscleGroup { chest, back, legs, shoulders, arms, core, cardio, other }

class Exercise {
  final String id;
  final MuscleGroup group;
  final TrackType type;
  final String zh;
  final String en;
  final IconData icon;
  final bool custom;

  const Exercise({
    required this.id,
    required this.group,
    required this.type,
    required this.zh,
    required this.en,
    required this.icon,
    this.custom = false,
  });

  String name(String lang) => lang == 'en' ? en : zh;

  Map<String, dynamic> toJson() => {
        'id': id,
        'group': group.name,
        'type': type.name,
        'zh': zh,
        'en': en,
      };
}

class SetRecord {
  double? weight;
  int? reps;
  int? seconds;

  SetRecord({this.weight, this.reps, this.seconds});

  SetRecord copy() => SetRecord(weight: weight, reps: reps, seconds: seconds);

  Map<String, dynamic> toJson() => {
        if (weight != null) 'w': weight,
        if (reps != null) 'r': reps,
        if (seconds != null) 's': seconds,
      };

  factory SetRecord.fromJson(Map<String, dynamic> j) => SetRecord(
        weight: (j['w'] as num?)?.toDouble(),
        reps: (j['r'] as num?)?.toInt(),
        seconds: (j['s'] as num?)?.toInt(),
      );
}

class WorkoutEntry {
  final String id;
  final String exerciseId;
  List<SetRecord> sets;
  double? durationMin;
  double? distanceKm;
  int? calories;
  String note;

  /// Start time "HH:mm" — used by the flow (timeline) mode.
  String? time;

  WorkoutEntry({
    required this.id,
    required this.exerciseId,
    List<SetRecord>? sets,
    this.durationMin,
    this.distanceKm,
    this.calories,
    this.note = '',
    this.time,
  }) : sets = sets ?? [];

  WorkoutEntry copy() => WorkoutEntry(
        id: id,
        exerciseId: exerciseId,
        sets: sets.map((s) => s.copy()).toList(),
        durationMin: durationMin,
        distanceKm: distanceKm,
        calories: calories,
        note: note,
        time: time,
      );

  /// Heaviest set weight (0 when none).
  double get maxWeight =>
      sets.fold(0.0, (m, s) => (s.weight ?? 0) > m ? s.weight! : m);

  /// Total lifted volume in kg (weight × reps).
  double get volume => sets.fold(
      0, (sum, s) => sum + (s.weight ?? 0) * (s.reps ?? 0).toDouble());

  Map<String, dynamic> toJson() => {
        'id': id,
        'ex': exerciseId,
        'sets': sets.map((s) => s.toJson()).toList(),
        if (durationMin != null) 'dur': durationMin,
        if (distanceKm != null) 'dist': distanceKm,
        if (calories != null) 'cal': calories,
        if (note.isNotEmpty) 'note': note,
        if (time != null) 'time': time,
      };

  factory WorkoutEntry.fromJson(Map<String, dynamic> j) => WorkoutEntry(
        id: j['id'] as String,
        exerciseId: j['ex'] as String,
        sets: ((j['sets'] as List?) ?? [])
            .map((e) => SetRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        durationMin: (j['dur'] as num?)?.toDouble(),
        distanceKm: (j['dist'] as num?)?.toDouble(),
        calories: (j['cal'] as num?)?.toInt(),
        note: (j['note'] as String?) ?? '',
        time: j['time'] as String?,
      );
}

class WorkoutDay {
  /// yyyy-MM-dd
  final String date;
  List<WorkoutEntry> entries;
  String note;

  WorkoutDay({required this.date, List<WorkoutEntry>? entries, this.note = ''})
      : entries = entries ?? [];

  bool get isEmpty => entries.isEmpty && note.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'date': date,
        'entries': entries.map((e) => e.toJson()).toList(),
        if (note.isNotEmpty) 'note': note,
      };

  factory WorkoutDay.fromJson(Map<String, dynamic> j) => WorkoutDay(
        date: j['date'] as String,
        entries: ((j['entries'] as List?) ?? [])
            .map((e) => WorkoutEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        note: (j['note'] as String?) ?? '',
      );
}

class AppUser {
  final String id;
  final String username;
  String displayName;
  String salt;
  String passwordHash;

  /// Hashing scheme of [passwordHash]; null = legacy iterated SHA-256.
  String? kdf;
  int? iterations;
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.salt,
    required this.passwordHash,
    required this.createdAt,
    this.kdf,
    this.iterations,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'displayName': displayName,
        'salt': salt,
        'hash': passwordHash,
        'kdf': ?kdf,
        'iter': ?iterations,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as String,
        username: j['username'] as String,
        displayName: (j['displayName'] as String?) ?? j['username'] as String,
        salt: j['salt'] as String,
        passwordHash: j['hash'] as String,
        kdf: j['kdf'] as String?,
        iterations: (j['iter'] as num?)?.toInt(),
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// Body measurements for one day. All fields optional.
class BodyRecord {
  /// yyyy-MM-dd
  final String date;
  double? weight; // kg
  double? bodyFat; // %
  double? waist; // cm
  String note;

  BodyRecord({required this.date, this.weight, this.bodyFat, this.waist, this.note = ''});

  bool get isEmpty => weight == null && bodyFat == null && waist == null && note.trim().isEmpty;

  BodyRecord copy() =>
      BodyRecord(date: date, weight: weight, bodyFat: bodyFat, waist: waist, note: note);

  Map<String, dynamic> toJson() => {
        'date': date,
        if (weight != null) 'w': weight,
        if (bodyFat != null) 'bf': bodyFat,
        if (waist != null) 'waist': waist,
        if (note.isNotEmpty) 'note': note,
      };

  factory BodyRecord.fromJson(Map<String, dynamic> j) => BodyRecord(
        date: j['date'] as String,
        weight: (j['w'] as num?)?.toDouble(),
        bodyFat: (j['bf'] as num?)?.toDouble(),
        waist: (j['waist'] as num?)?.toDouble(),
        note: (j['note'] as String?) ?? '',
      );
}
