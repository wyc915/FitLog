import '../models/models.dart';
import '../providers/workout_provider.dart';

enum ReportPeriod { week, month, year }

/// Start (inclusive) and end (exclusive) of the period that contains [anchor].
(DateTime, DateTime) periodRange(ReportPeriod p, DateTime anchor, {bool weekStartsMonday = true}) {
  final d = DateTime(anchor.year, anchor.month, anchor.day);
  switch (p) {
    case ReportPeriod.week:
      final firstWeekday = weekStartsMonday ? DateTime.monday : DateTime.sunday;
      final back = (d.weekday - firstWeekday) % 7;
      final start = DateTime(d.year, d.month, d.day - back);
      return (start, DateTime(start.year, start.month, start.day + 7));
    case ReportPeriod.month:
      return (DateTime(d.year, d.month, 1), DateTime(d.year, d.month + 1, 1));
    case ReportPeriod.year:
      return (DateTime(d.year, 1, 1), DateTime(d.year + 1, 1, 1));
  }
}

/// Moves the anchor one period forward (+1) or back (-1).
DateTime shiftPeriod(ReportPeriod p, DateTime anchor, int delta) => switch (p) {
      ReportPeriod.week => DateTime(anchor.year, anchor.month, anchor.day + 7 * delta),
      ReportPeriod.month => DateTime(anchor.year, anchor.month + delta, 1),
      ReportPeriod.year => DateTime(anchor.year + delta, 1, 1),
    };

/// Best performance of one exercise inside the period.
class ExerciseBest {
  final Exercise exercise;

  /// Heaviest single set (kg); 0 when the move was never loaded.
  double maxWeight = 0;
  DateTime? maxWeightDate;

  /// Fallbacks for moves without load.
  int maxReps = 0;
  int maxSeconds = 0;
  double maxDistance = 0;
  double maxDuration = 0;
  DateTime? bestDate;

  /// Number of days this exercise was trained.
  int sessions = 0;
  double volume = 0;

  ExerciseBest(this.exercise);
}

class ReportData {
  final DateTime start;
  final DateTime end;

  /// One bucket per day (week/month) or per month (year).
  final List<double> buckets;
  final int trainingDays;
  final int entryCount;
  final double totalVolume;
  final double cardioMinutes;
  final Map<MuscleGroup, int> groupCounts;
  final List<ExerciseBest> bests;

  ReportData({
    required this.start,
    required this.end,
    required this.buckets,
    required this.trainingDays,
    required this.entryCount,
    required this.totalVolume,
    required this.cardioMinutes,
    required this.groupCounts,
    required this.bests,
  });
}

ReportData buildReport(WorkoutProvider w, ReportPeriod p, DateTime anchor,
    {bool weekStartsMonday = true}) {
  final (start, end) = periodRange(p, anchor, weekStartsMonday: weekStartsMonday);
  final days = w.daysInRange(start, end);

  final nBuckets = switch (p) {
    ReportPeriod.week => 7,
    ReportPeriod.month => DateTime(start.year, start.month + 1, 0).day,
    ReportPeriod.year => 12,
  };
  final buckets = List<double>.filled(nBuckets, 0);

  var entryCount = 0;
  var volume = 0.0;
  var cardio = 0.0;
  final groups = <MuscleGroup, int>{};
  final bests = <String, ExerciseBest>{};

  for (final day in days) {
    final date = parseDayKey(day.date);
    // Week & month: number of exercises that day. Year: training days per month.
    switch (p) {
      case ReportPeriod.week:
        buckets[DateTime(date.year, date.month, date.day).difference(start).inDays.clamp(0, 6)] +=
            day.entries.length;
      case ReportPeriod.month:
        buckets[date.day - 1] += day.entries.length;
      case ReportPeriod.year:
        buckets[date.month - 1] += 1;
    }

    final seenToday = <String>{};
    for (final e in day.entries) {
      entryCount++;
      volume += e.volume;
      if (e.durationMin != null) cardio += e.durationMin!;
      final ex = w.exercise(e.exerciseId);
      groups[ex.group] = (groups[ex.group] ?? 0) + 1;

      final b = bests.putIfAbsent(ex.id, () => ExerciseBest(ex));
      if (seenToday.add(ex.id)) b.sessions++;
      b.volume += e.volume;
      for (final s in e.sets) {
        final wgt = s.weight ?? 0;
        if (wgt > b.maxWeight) {
          b.maxWeight = wgt;
          b.maxWeightDate = date;
        }
        if ((s.reps ?? 0) > b.maxReps) {
          b.maxReps = s.reps!;
          if (b.maxWeight == 0) b.bestDate = date;
        }
        if ((s.seconds ?? 0) > b.maxSeconds) {
          b.maxSeconds = s.seconds!;
          b.bestDate = date;
        }
      }
      if ((e.distanceKm ?? 0) > b.maxDistance) {
        b.maxDistance = e.distanceKm!;
        b.bestDate = date;
      }
      if ((e.durationMin ?? 0) > b.maxDuration) {
        b.maxDuration = e.durationMin!;
        if (b.maxDistance == 0) b.bestDate = date;
      }
    }
  }

  final list = bests.values.toList()
    ..sort((a, b) {
      final g = a.exercise.group.index.compareTo(b.exercise.group.index);
      if (g != 0) return g;
      return b.maxWeight.compareTo(a.maxWeight);
    });

  return ReportData(
    start: start,
    end: end,
    buckets: buckets,
    trainingDays: days.length,
    entryCount: entryCount,
    totalVolume: volume,
    cardioMinutes: cardio,
    groupCounts: groups,
    bests: list,
  );
}
