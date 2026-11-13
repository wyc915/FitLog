import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../providers/settings_provider.dart';
import '../providers/workout_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_icon.dart';
import '../widgets/line_chart.dart';
import 'day_screen.dart';

/// Which number a session is reduced to for the trend line.
enum _Metric { weight, reps, seconds, distance, duration }

double? _value(_Metric m, WorkoutEntry e) {
  double? maxOf(Iterable<num?> xs) {
    final v = xs.whereType<num>().where((x) => x > 0);
    return v.isEmpty ? null : v.reduce((a, b) => a > b ? a : b).toDouble();
  }

  return switch (m) {
    _Metric.weight => maxOf(e.sets.map((s) => s.weight)),
    _Metric.reps => maxOf(e.sets.map((s) => s.reps)),
    _Metric.seconds => maxOf(e.sets.map((s) => s.seconds)),
    _Metric.distance => (e.distanceKm ?? 0) > 0 ? e.distanceKm : null,
    _Metric.duration => (e.durationMin ?? 0) > 0 ? e.durationMin : null,
  };
}

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, required this.exerciseId});
  final String exerciseId;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _range = 3; // 0=3M 1=6M 2=1Y 3=all

  _Metric _metricFor(Exercise ex, List<(DateTime, WorkoutEntry)> h) {
    bool any(_Metric m) => h.any((x) => _value(m, x.$2) != null);
    switch (ex.type) {
      case TrackType.weightReps:
        return any(_Metric.weight) || !any(_Metric.reps) ? _Metric.weight : _Metric.reps;
      case TrackType.reps:
        return any(_Metric.weight) ? _Metric.weight : _Metric.reps;
      case TrackType.time:
        return _Metric.seconds;
      case TrackType.cardio:
        return any(_Metric.distance) ? _Metric.distance : _Metric.duration;
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WorkoutProvider>();
    final s = context.watch<SettingsProvider>();
    final ex = w.exercise(widget.exerciseId);
    final all = w.history(widget.exerciseId);
    final metric = _metricFor(ex, all);
    final unit = switch (metric) {
      _Metric.weight => 'kg',
      _Metric.reps => context.tr('timesUnit'),
      _Metric.seconds => context.tr('sec'),
      _Metric.distance => 'km',
      _Metric.duration => context.tr('min'),
    };
    final metricLabel = context.tr(switch (metric) {
      _Metric.weight => 'mMaxWeight',
      _Metric.reps => 'mMaxReps',
      _Metric.seconds => 'mMaxSec',
      _Metric.distance => 'mDistance',
      _Metric.duration => 'mDuration',
    });

    // Merge same-day sessions (keep the best value of the day).
    final byDay = <DateTime, double>{};
    for (final (d, e) in all) {
      final v = _value(metric, e);
      if (v == null) continue;
      byDay[d] = (byDay[d] ?? 0) > v ? byDay[d]! : v;
    }
    final now = DateTime.now();
    final from = switch (_range) {
      0 => DateTime(now.year, now.month - 3, now.day),
      1 => DateTime(now.year, now.month - 6, now.day),
      2 => DateTime(now.year - 1, now.month, now.day),
      _ => DateTime(1970),
    };
    final pts = [
      for (final e in byDay.entries)
        if (!e.key.isBefore(from)) ChartPoint(e.key, e.value),
    ]..sort((a, b) => a.x.compareTo(b.x));

    int? bestIdx;
    for (var i = 0; i < pts.length; i++) {
      if (bestIdx == null || pts[i].y > pts[bestIdx].y) bestIdx = i;
    }
    final allVals = byDay.values;
    final best = allVals.isEmpty ? null : allVals.reduce((a, b) => a > b ? a : b);
    final firstVal = pts.isEmpty ? null : pts.first.y;
    final change = pts.length < 2 ? null : pts.last.y - pts.first.y;
    final short = DateFormat(s.lang == 'en' ? 'MMM d' : 'M/d', s.dateLocale);
    final shortY = DateFormat(s.lang == 'en' ? 'MMM d, y' : 'y/M/d', s.dateLocale);
    final prIds = w.prEntryIds;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('progress'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Row(
            children: [
              ExerciseIcon(ex, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ex.name(s.lang),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${groupLabel(context, ex.group)} · $metricLabel',
                      style: TextStyle(color: AppColors.subtle),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (all.isEmpty)
            _Empty(text: context.tr('pEmpty'))
          else ...[
            Row(
              children: [
                _Stat(
                  label: context.tr('pBest'),
                  value: best == null ? '—' : '${fmtNum(best)} $unit',
                  accent: true,
                ),
                const SizedBox(width: 10),
                _Stat(
                  label: context.tr('pChange'),
                  value: change == null ? '—' : '${change >= 0 ? '+' : ''}${fmtNum(change)} $unit',
                  good: change != null && change > 0,
                ),
                const SizedBox(width: 10),
                _Stat(label: context.tr('pSessions'), value: '${all.length}'),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
              decoration: cardDecoration(radius: 22),
              child: Column(
                children: [
                  PillSwitch(
                    labels: [
                      context.tr('range3m'),
                      context.tr('range6m'),
                      context.tr('range1y'),
                      context.tr('rangeAll'),
                    ],
                    index: _range,
                    onChanged: (i) => setState(() => _range = i),
                  ),
                  const SizedBox(height: 12),
                  if (pts.isEmpty)
                    _Empty(text: context.tr('pEmpty'), height: 210)
                  else
                    TrendChart(
                      key: ValueKey('$_range-${metric.name}'),
                      points: pts,
                      unit: unit,
                      highlightIndex: pts.length > 1 ? bestIdx : null,
                      formatDate: (d) =>
                          (pts.first.x.year != pts.last.x.year ? shortY : short).format(d),
                    ),
                  if (pts.length == 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        context.tr('pNeedMore'),
                        style: TextStyle(color: AppColors.subtle, fontSize: 12.5),
                      ),
                    ),
                  if (firstVal != null && pts.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${context.tr('pFirst')} ${fmtNum(firstVal)} $unit  →  ${fmtNum(pts.last.y)} $unit',
                        style: TextStyle(color: AppColors.subtle, fontSize: 12.5),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                context.tr('pHistory'),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
            for (final (i, (d, e)) in all.reversed.indexed)
              _HistoryRow(
                    date: shortY.format(d),
                    summary: entrySummary(context, ex, e),
                    pr: prIds.contains(e.id),
                    onTap: () =>
                        Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => DayScreen(date: d))),
                  )
                  .animate(delay: (30 * i.clamp(0, 12)).ms)
                  .fadeIn(duration: 250.ms)
                  .slideY(begin: 0.1),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.accent = false, this.good = false});
  final String label, value;
  final bool accent, good;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: cardDecoration(radius: 18, color: accent ? AppColors.indigoSoft : AppColors.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: AppColors.subtle, fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: accent
                    ? AppColors.indigo
                    : good
                    ? const Color(0xFF10B981)
                    : AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.date,
    required this.summary,
    required this.pr,
    required this.onTap,
  });
  final String date, summary;
  final bool pr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            children: [
              SizedBox(
                width: 92,
                child: Text(date, style: TextStyle(color: AppColors.subtle, fontSize: 13)),
              ),
              Expanded(
                child: Text(summary, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              if (pr) const PrBadge(),
              Icon(Icons.chevron_right_rounded, color: AppColors.subtle),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text, this.height = 160});
  final String text;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.show_chart_rounded, size: 40, color: AppColors.indigoLine),
          const SizedBox(height: 8),
          Text(text, style: TextStyle(color: AppColors.subtle)),
        ],
      ),
    ),
  );
}
