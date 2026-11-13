import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../data/exercise_catalog.dart';
import '../data/report.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../providers/settings_provider.dart';
import '../providers/workout_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_icon.dart';
import 'progress_screen.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  ReportPeriod _period = ReportPeriod.month;
  DateTime _anchor = DateTime.now();
  int _dir = 1; // slide direction for the period switch animation

  void _shift(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _dir = delta;
      _anchor = shiftPeriod(_period, _anchor, delta);
    });
  }

  bool _isCurrent(ReportData r) {
    final now = DateTime.now();
    return !now.isBefore(r.start) && now.isBefore(r.end);
  }

  String _title(ReportData r, SettingsProvider s) {
    final loc = s.dateLocale;
    final en = s.lang == 'en';
    switch (_period) {
      case ReportPeriod.week:
        final last = r.end.subtract(const Duration(days: 1));
        final f = DateFormat(en ? 'MMM d' : 'M/d', loc);
        return '${f.format(r.start)} – ${f.format(last)}';
      case ReportPeriod.month:
        return DateFormat(en ? 'MMMM y' : 'y年M月', loc).format(r.start);
      case ReportPeriod.year:
        return DateFormat(en ? 'y' : 'y年', loc).format(r.start);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final w = context.watch<WorkoutProvider>();
    final r = buildReport(w, _period, _anchor, weekStartsMonday: s.weekStartsMonday);
    final current = _isCurrent(r);
    final key = ValueKey('${_period.name}-${r.start.toIso8601String()}');

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('report'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: PillSwitch(
              labels: [context.tr('pWeek'), context.tr('pMonth'), context.tr('pYear')],
              index: _period.index,
              onChanged: (i) => setState(() {
                _period = ReportPeriod.values[i];
                _anchor = DateTime.now();
                _dir = 1;
              }),
            ),
          ),
          // Period navigator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.chevron_left_rounded, color: AppColors.indigo),
                  onPressed: () => _shift(-1),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Column(
                      key: key,
                      children: [
                        Text(
                          _title(r, s),
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        if (current)
                          Text(
                            context.tr(switch (_period) {
                              ReportPeriod.week => 'thisWeek',
                              ReportPeriod.month => 'thisMonth',
                              ReportPeriod.year => 'thisYear',
                            }),
                            style: TextStyle(
                              color: AppColors.indigo,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    color: current ? AppColors.border : AppColors.indigo,
                  ),
                  onPressed: current ? null : () => _shift(1),
                ),
              ],
            ),
          ),
          Expanded(
            child: GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v > 300) _shift(-1);
                if (v < -300 && !current) _shift(1);
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, a) {
                  final incoming = child.key == key;
                  final dx = (incoming ? 0.12 : -0.12) * _dir;
                  return FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(a),
                      child: child,
                    ),
                  );
                },
                child: _ReportBody(key: key, report: r, period: _period),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({super.key, required this.report, required this.period});
  final ReportData report;
  final ReportPeriod period;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final s = context.watch<SettingsProvider>();
    var i = 0;
    Widget enter(Widget w) => w
        .animate()
        .fadeIn(delay: (70 * i++).ms, duration: 320.ms)
        .slideY(begin: 0.06, curve: Curves.easeOutCubic);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
      children: [
        enter(
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.1,
            children: [
              _Metric(
                icon: Icons.event_available_rounded,
                label: context.tr('rTrainingDays'),
                value: r.trainingDays.toDouble(),
                unit: context.tr('dayUnit'),
              ),
              _Metric(
                icon: Icons.format_list_bulleted_rounded,
                label: context.tr('rEntries'),
                value: r.entryCount.toDouble(),
                unit: context.tr('timesUnit'),
              ),
              _Metric(
                icon: Icons.scale_rounded,
                label: context.tr('rVolume'),
                value: r.totalVolume,
                unit: 'kg',
              ),
              _Metric(
                icon: Icons.timer_outlined,
                label: context.tr('rCardio'),
                value: r.cardioMinutes,
                unit: context.tr('min'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        enter(
          _Card(
            title: context.tr('rFrequency'),
            subtitle: context.tr(period == ReportPeriod.year ? 'rFreqHintMonth' : 'rFreqHintDay'),
            child: _BarChart(
              values: r.buckets,
              labels: _labels(r, s),
              showLabel: (idx) => switch (period) {
                ReportPeriod.week || ReportPeriod.year => true,
                ReportPeriod.month => idx == 0 || (idx + 1) % 5 == 0,
              },
              highlight: _todayIndex(r),
            ),
          ),
        ),
        if (r.groupCounts.isNotEmpty) ...[
          const SizedBox(height: 14),
          enter(
            _Card(
              title: context.tr('rGroups'),
              child: _GroupBars(counts: r.groupCounts),
            ),
          ),
        ],
        const SizedBox(height: 14),
        enter(
          _Card(
            title: context.tr('rBests'),
            subtitle: r.bests.isEmpty ? null : context.tr('rBestsHint'),
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: r.bests.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.insights_rounded,
                            size: 44,
                            color: AppColors.indigo.withValues(alpha: 0.25),
                          ),
                          const SizedBox(height: 8),
                          Text(context.tr('rEmpty'), style: TextStyle(color: AppColors.subtle)),
                        ],
                      ),
                    ),
                  )
                : Column(children: [for (final b in r.bests) _BestRow(best: b)]),
          ),
        ),
      ],
    );
  }

  int? _todayIndex(ReportData r) {
    final now = DateTime.now();
    if (now.isBefore(r.start) || !now.isBefore(r.end)) return null;
    return switch (period) {
      ReportPeriod.week => DateTime(now.year, now.month, now.day).difference(r.start).inDays,
      ReportPeriod.month => now.day - 1,
      ReportPeriod.year => now.month - 1,
    };
  }

  List<String> _labels(ReportData r, SettingsProvider s) {
    final loc = s.dateLocale;
    switch (period) {
      case ReportPeriod.week:
        return List.generate(7, (i) {
          final d = DateTime(r.start.year, r.start.month, r.start.day + i);
          return DateFormat(s.lang == 'en' ? 'E' : 'EEEEE', loc).format(d);
        });
      case ReportPeriod.month:
        return List.generate(r.buckets.length, (i) => '${i + 1}');
      case ReportPeriod.year:
        return List.generate(
          12,
          (i) =>
              s.lang == 'en' ? DateFormat('MMMMM', loc).format(DateTime(2000, i + 1)) : '${i + 1}月',
        );
    }
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child, this.subtitle, this.padding});
  final String title;
  final String? subtitle;
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? const EdgeInsets.all(16),
    decoration: cardDecoration(radius: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle!, style: TextStyle(fontSize: 12, color: AppColors.subtle)),
        ],
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label, required this.value, required this.unit});
  final IconData icon;
  final String label;
  final double value;
  final String unit;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: cardDecoration(radius: 18),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.indigoSoft,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: AppColors.indigo),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (c, v, _) => Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: fmtNum(value == value.roundToDouble() ? v.roundToDouble() : v),
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                      TextSpan(
                        text: ' $unit',
                        style: TextStyle(fontSize: 12, color: AppColors.subtle),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: AppColors.subtle),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Animated vertical bar chart; tap a bar to see its value.
class _BarChart extends StatefulWidget {
  const _BarChart({
    required this.values,
    required this.labels,
    required this.showLabel,
    this.highlight,
  });
  final List<double> values;
  final List<String> labels;
  final bool Function(int) showLabel;
  final int? highlight;

  @override
  State<_BarChart> createState() => _BarChartState();
}

class _BarChartState extends State<_BarChart> {
  int? _sel;

  @override
  Widget build(BuildContext context) {
    final maxV = widget.values.fold<double>(0, (a, b) => b > a ? b : a);
    final top = maxV <= 0 ? 1.0 : maxV;
    const chartH = 140.0;
    final n = widget.values.length;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => Column(
        children: [
          SizedBox(
            height: chartH + 24,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < n; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _sel = _sel == i ? null : i);
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AnimatedOpacity(
                            opacity: _sel == i ? 1 : 0,
                            duration: const Duration(milliseconds: 150),
                            child: Text(
                              fmtNum(widget.values[i]),
                              maxLines: 1,
                              overflow: TextOverflow.visible,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.indigo,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: EdgeInsets.symmetric(
                              horizontal: n > 20 ? 1.5 : (n > 8 ? 4 : 8),
                            ),
                            height: widget.values[i] <= 0
                                ? 4
                                : (chartH * widget.values[i] / top * t).clamp(6, chartH),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(n > 20 ? 3 : 6),
                              color: widget.values[i] <= 0
                                  ? AppColors.fill2
                                  : (_sel == i || widget.highlight == i)
                                  ? AppColors.indigo
                                  : AppColors.indigo.withValues(alpha: 0.45),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: widget.showLabel(i)
                      ? Text(
                          widget.labels[i],
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: widget.highlight == i ? FontWeight.w800 : FontWeight.w500,
                            color: widget.highlight == i ? AppColors.indigo : AppColors.subtle,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GroupBars extends StatelessWidget {
  const _GroupBars({required this.counts});
  final Map<MuscleGroup, int> counts;

  @override
  Widget build(BuildContext context) {
    final entries = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxV = entries.first.value;
    return Column(
      children: [
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    groupLabel(context, e.key),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (c, box) => Stack(
                      children: [
                        Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: AppColors.fill,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: e.value / maxV),
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeOutCubic,
                          builder: (c, v, _) => Container(
                            height: 12,
                            width: box.maxWidth * v,
                            decoration: BoxDecoration(
                              color: groupColors[e.key],
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: 36,
                  child: Text(
                    '${e.value}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BestRow extends StatelessWidget {
  const _BestRow({required this.best});
  final ExerciseBest best;

  @override
  Widget build(BuildContext context) {
    final b = best;
    final s = context.watch<SettingsProvider>();
    final date = b.maxWeight > 0 ? b.maxWeightDate : (b.bestDate ?? b.maxWeightDate);

    // Big value on the right: heaviest weight, or a sensible fallback.
    String big;
    String? small;
    if (b.maxWeight > 0) {
      big = '${fmtNum(b.maxWeight)} kg';
      small = context.tr('rTop');
    } else if (b.exercise.type == TrackType.cardio) {
      big = b.maxDistance > 0
          ? context.tr('rMaxKm', {'n': fmtNum(b.maxDistance)})
          : context.tr('rMaxMin', {'n': fmtNum(b.maxDuration)});
    } else if (b.exercise.type == TrackType.time) {
      big = context.tr('rMaxSec', {'n': b.maxSeconds});
    } else {
      big = context.tr('rBodyweight');
      small = b.maxReps > 0 ? context.tr('rMaxReps', {'n': b.maxReps}) : null;
    }
    final weighted = b.maxWeight > 0;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => ProgressScreen(exerciseId: b.exercise.id))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            ExerciseIcon(b.exercise, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.exercise.name(s.lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      context.tr('rTimes', {'n': b.sessions}),
                      if (date != null)
                        DateFormat(s.lang == 'en' ? 'MMM d' : 'M/d', s.dateLocale).format(date),
                    ].join(' · '),
                    style: TextStyle(fontSize: 12, color: AppColors.subtle),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (small != null && weighted)
                  Text(small, style: TextStyle(fontSize: 11, color: AppColors.subtle)),
                Text(
                  big,
                  style: TextStyle(
                    fontSize: weighted ? 18 : 14,
                    fontWeight: FontWeight.w800,
                    color: weighted ? AppColors.indigo : AppColors.ink,
                  ),
                ),
                if (small != null && !weighted)
                  Text(small, style: TextStyle(fontSize: 11, color: AppColors.subtle)),
              ],
            ),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.border),
          ],
        ),
      ),
    );
  }
}
