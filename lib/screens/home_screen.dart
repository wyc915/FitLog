import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../l10n/strings.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/workout_provider.dart';
import '../theme.dart';
import '../widgets/exercise_icon.dart';
import 'body_screen.dart';
import 'day_screen.dart';
import 'report_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _focused = DateTime.now();

  /// Starts from the user's preferred view (Settings); the format button
  /// then cycles as usual for this session.
  late CalendarView _view = context.read<SettingsProvider>().calendarView;
  late CalendarFormat _format = _formatOf(_view);

  static CalendarFormat _formatOf(CalendarView v) => switch (v) {
    CalendarView.month => CalendarFormat.month,
    CalendarView.twoWeeks => CalendarFormat.twoWeeks,
    CalendarView.week => CalendarFormat.week,
  };

  /// Start of the week containing [d] (date only).
  static DateTime _weekStart(DateTime d, bool monday) {
    final day = DateTime(d.year, d.month, d.day);
    final back = monday ? (day.weekday - DateTime.monday) : (day.weekday % 7);
    return day.subtract(Duration(days: back));
  }

  /// table_calendar lays out 2-week pages on a fixed grid counted from
  /// `firstDay`. Anchoring `firstDay` to this week's start (minus a multiple
  /// of 14 days) makes the page that contains today begin with this week.
  static DateTime _anchoredFirstDay(bool monday) =>
      _weekStart(DateTime.now(), monday).subtract(const Duration(days: 14 * 400));

  void _changeFormat(CalendarFormat f, bool monday) {
    setState(() {
      if (f != CalendarFormat.month) {
        final now = DateTime.now();
        // Looking at the current month: jump to this week.
        if (_focused.year == now.year && _focused.month == now.month) {
          _focused = now;
        }
      }
      _format = f;
    });
  }

  void _openDay(DateTime d) {
    HapticFeedback.lightImpact();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => DayScreen(date: DateTime(d.year, d.month, d.day))));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    if (settings.calendarView != _view) {
      // Preference changed in Settings: show it right away.
      _view = settings.calendarView;
      _format = _formatOf(_view);
      final now = DateTime.now();
      if (_format != CalendarFormat.month &&
          _focused.year == now.year &&
          _focused.month == now.month) {
        _focused = now;
      }
    }
    final w = context.watch<WorkoutProvider>();
    final user = context.watch<AuthProvider>().user;
    final monthDays = w.daysInMonth(_focused);
    final monthItems = monthDays.fold<int>(0, (s, d) => s + d.entries.length);
    final today = DateTime.now();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openDay(today),
        backgroundColor: AppColors.indigo,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('trainToday'), style: const TextStyle(fontWeight: FontWeight.w600)),
      ).animate().scale(delay: 300.ms, duration: 400.ms, curve: Curves.easeOutBack),
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat(
                              settings.lang == 'en' ? 'EEEE, MMM d' : 'M月d日 EEEE',
                              settings.dateLocale,
                            ).format(today),
                            style: TextStyle(color: AppColors.subtle, fontSize: 13.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr('hi', {'name': user?.displayName ?? ''}),
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: context.tr('body'),
                      style: IconButton.styleFrom(backgroundColor: AppColors.indigoSoft),
                      icon: Icon(Icons.monitor_weight_outlined, color: AppColors.indigo),
                      onPressed: () =>
                          Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => const BodyScreen())),
                    ),
                    const SizedBox(width: 4),
                    IconButton.filledTonal(
                      tooltip: context.tr('report'),
                      style: IconButton.styleFrom(backgroundColor: AppColors.indigoSoft),
                      icon: Icon(Icons.insights_rounded, color: AppColors.indigo),
                      onPressed: () =>
                          Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => const ReportScreen())),
                    ),
                    const SizedBox(width: 4),
                    IconButton.filledTonal(
                      tooltip: context.tr('settings'),
                      style: IconButton.styleFrom(backgroundColor: AppColors.indigoSoft),
                      icon: Icon(Icons.tune_rounded, color: AppColors.indigo),
                      onPressed: () =>
                          Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.15),
            ),
            // ── Calendar ──
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                decoration: cardDecoration(radius: 24),
                child: TableCalendar(
                  locale: settings.dateLocale,
                  firstDay: _anchoredFirstDay(settings.weekStartsMonday),
                  lastDay: DateTime(2100, 12, 31),
                  focusedDay: _focused,
                  calendarFormat: _format,
                  availableCalendarFormats: {
                    CalendarFormat.month: settings.lang == 'en' ? 'Month' : '月',
                    CalendarFormat.twoWeeks: settings.lang == 'en' ? '2 weeks' : '雙週',
                    CalendarFormat.week: settings.lang == 'en' ? 'Week' : '週',
                  },
                  onFormatChanged: (f) => _changeFormat(f, settings.weekStartsMonday),
                  startingDayOfWeek: settings.weekStartsMonday
                      ? StartingDayOfWeek.monday
                      : StartingDayOfWeek.sunday,
                  rowHeight: 50,
                  daysOfWeekHeight: 28,
                  eventLoader: w.entriesFor,
                  onDaySelected: (sel, foc) {
                    setState(() => _focused = foc);
                    _openDay(sel);
                  },
                  onPageChanged: (f) => setState(() => _focused = f),
                  headerStyle: HeaderStyle(
                    titleCentered: false,
                    titleTextFormatter: (d, loc) =>
                        DateFormat(settings.lang == 'en' ? 'MMM y' : 'y年M月', loc).format(d),
                    formatButtonVisible: true,
                    formatButtonShowsNext: false,
                    titleTextStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    formatButtonDecoration: BoxDecoration(
                      color: AppColors.indigoSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    formatButtonTextStyle: TextStyle(
                      color: AppColors.indigo,
                      fontWeight: FontWeight.w600,
                    ),
                    leftChevronIcon: Icon(Icons.chevron_left_rounded, color: AppColors.indigo),
                    rightChevronIcon: Icon(Icons.chevron_right_rounded, color: AppColors.indigo),
                  ),
                  daysOfWeekStyle: DaysOfWeekStyle(
                    weekdayStyle: TextStyle(color: AppColors.subtle, fontSize: 12.5),
                    weekendStyle: TextStyle(color: AppColors.indigo, fontSize: 12.5),
                  ),
                  calendarBuilders: CalendarBuilders(
                    defaultBuilder: (c, day, _) => _DayCell(day: day, w: w),
                    todayBuilder: (c, day, _) => _DayCell(day: day, w: w, isToday: true),
                    outsideBuilder: (c, day, _) => _DayCell(day: day, w: w, outside: true),
                    markerBuilder: (c, day, events) => const SizedBox.shrink(),
                  ),
                ),
              ).animate().fadeIn(delay: 80.ms, duration: 400.ms).slideY(begin: 0.06),
            ),
            // ── Stats ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Row(
                  children: [
                    _Stat(
                      value: monthDays.length,
                      label: context.tr('monthDays'),
                      icon: Icons.event_available_rounded,
                    ),
                    const SizedBox(width: 10),
                    _Stat(
                      value: monthItems,
                      label: context.tr('monthItems'),
                      icon: Icons.format_list_bulleted_rounded,
                    ),
                    const SizedBox(width: 10),
                    _Stat(
                      value: w.streak,
                      label: context.tr('streak'),
                      icon: Icons.local_fire_department_rounded,
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 160.ms, duration: 400.ms).slideY(begin: 0.1),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  context.tr('monthLog'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (monthDays.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.calendar_month_rounded,
                        size: 48,
                        color: AppColors.indigo.withValues(alpha: 0.25),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        context.tr('noMonthLog'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.subtle),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 200.ms),
              )
            else
              SliverList.builder(
                itemCount: monthDays.length,
                itemBuilder: (c, i) {
                  final d = monthDays[i];
                  final date = parseDayKey(d.date);
                  return _MonthRow(date: date, onTap: () => _openDay(date))
                      .animate(key: ValueKey(d.date))
                      .fadeIn(delay: (40 * i).ms, duration: 300.ms)
                      .slideX(begin: 0.08, curve: Curves.easeOutCubic);
                },
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.w, this.isToday = false, this.outside = false});
  final DateTime day;
  final WorkoutProvider w;
  final bool isToday;
  final bool outside;

  @override
  Widget build(BuildContext context) {
    final n = w.entriesFor(day).length;
    final has = n > 0;
    final Color bg = has
        ? (outside ? AppColors.indigo.withValues(alpha: 0.35) : AppColors.indigo)
        : Colors.transparent;
    final Color fg = has
        ? Colors.white
        : outside
        ? AppColors.subtle.withValues(alpha: 0.4)
        : isToday
        ? AppColors.indigo
        : AppColors.ink;
    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: isToday && !has ? Border.all(color: AppColors.indigo, width: 1.6) : null,
          boxShadow: has && !outside
              ? [
                  BoxShadow(
                    color: AppColors.indigo.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '${day.day}',
              style: TextStyle(
                color: fg,
                fontWeight: has || isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            if (has)
              Positioned(
                bottom: 4,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    n.clamp(1, 3),
                    (_) => Container(
                      width: 3.5,
                      height: 3.5,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: const BoxDecoration(
                        color: Colors.white70,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.icon});
  final int value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        decoration: cardDecoration(radius: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: AppColors.indigo),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value.toDouble()),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (c, v, _) => Text(
                '${v.round()}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: AppColors.subtle),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthRow extends StatelessWidget {
  const _MonthRow({required this.date, required this.onTap});
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WorkoutProvider>();
    final s = context.watch<SettingsProvider>();
    final entries = w.entriesFor(date);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.indigoSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.indigo,
                        ),
                      ),
                      Text(
                        DateFormat('E', s.dateLocale).format(date),
                        style: TextStyle(fontSize: 11.5, color: AppColors.indigo),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entries
                            .map((e) => w.exercise(e.exerciseId).name(s.lang))
                            .join(s.lang == 'en' ? ', ' : '、'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          for (final e in entries.take(5))
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: ExerciseIcon(w.exercise(e.exerciseId), size: 24),
                            ),
                          if (entries.length > 5)
                            Text(
                              '+${entries.length - 5}',
                              style: TextStyle(fontSize: 12, color: AppColors.subtle),
                            ),
                          const Spacer(),
                          Text(
                            context.tr('itemsCount', {'n': entries.length}),
                            style: TextStyle(fontSize: 12, color: AppColors.subtle),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: AppColors.subtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
