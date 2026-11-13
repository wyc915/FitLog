import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../providers/settings_provider.dart';
import '../providers/workout_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/entry_editor.dart';
import '../widgets/exercise_picker.dart';
import '../widgets/flow_editor.dart';
import '../widgets/list_editor.dart';

class DayScreen extends StatefulWidget {
  const DayScreen({super.key, required this.date});
  final DateTime date;

  @override
  State<DayScreen> createState() => _DayScreenState();
}

class _DayScreenState extends State<DayScreen> {
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(
      text: context.read<WorkoutProvider>().day(widget.date)?.note ?? '',
    );
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _isToday => DateUtils.isSameDay(widget.date, DateTime.now());

  String _nowTime() => DateFormat('HH:mm').format(DateTime.now());

  /// Flow mode: pick one exercise, fill it in, append to the chain.
  Future<void> _addNext() async {
    final w = context.read<WorkoutProvider>();
    final id = await showExercisePicker(context, multi: false);
    if (id == null || id.isEmpty || !mounted) return;
    final entries = w.entriesFor(widget.date);
    final entry = w.newEntry(
      id.first,
      date: _nextDay,
      time: _isToday ? _nowTime() : (entries.isNotEmpty ? entries.last.time : null),
    );
    final res = await showEntryEditor(
      context,
      entry: entry,
      date: widget.date,
      showTime: true,
      isNew: true,
    );
    if (res == null || res.deleted || !mounted) return;
    final prev = w.bestWeight(res.entry.exerciseId, excludeId: res.entry.id);
    w.upsertEntry(widget.date, res.entry);
    _celebrateIfRecord(res.entry, prev, 0);
  }

  DateTime get _nextDay => widget.date.add(const Duration(days: 1));

  /// Shows the record dialog when [e] beats the previous best [prev] and
  /// wasn't already above it before this edit ([before]).
  void _celebrateIfRecord(WorkoutEntry e, double prev, double before) {
    final w = e.maxWeight;
    if (prev <= 0 || w <= prev || before > prev || !mounted) return;
    final name = context
        .read<WorkoutProvider>()
        .exercise(e.exerciseId)
        .name(context.read<SettingsProvider>().lang);
    showRecordCelebration(context, name: name, weight: w, previous: prev);
  }

  /// List mode: multi-select, all get added with defaults.
  Future<void> _addMany() async {
    final w = context.read<WorkoutProvider>();
    final existing = w.entriesFor(widget.date).map((e) => e.exerciseId).toSet();
    final ids = await showExercisePicker(context, multi: true, alreadyAdded: existing);
    if (ids == null || ids.isEmpty || !mounted) return;
    w.addEntries(widget.date, [for (final id in ids) w.newEntry(id, date: _nextDay)]);
  }

  Future<void> _edit(WorkoutEntry e) async {
    final w = context.read<WorkoutProvider>();
    final flow = context.read<SettingsProvider>().editMode == EditMode.flow;
    final res = await showEntryEditor(context, entry: e.copy(), date: widget.date, showTime: flow);
    if (res == null || !mounted) return;
    if (res.deleted) {
      _delete(e);
    } else {
      final timeChanged = res.entry.time != e.time;
      final prev = w.bestWeight(e.exerciseId, excludeId: e.id);
      final before = e.maxWeight;
      w.upsertEntry(widget.date, res.entry);
      if (timeChanged) w.sortByTimeIfComplete(widget.date);
      _celebrateIfRecord(res.entry, prev, before);
    }
  }

  void _delete(WorkoutEntry e) {
    final w = context.read<WorkoutProvider>();
    final list = w.entriesFor(widget.date);
    final idx = list.indexWhere((x) => x.id == e.id);
    w.removeEntry(widget.date, e.id);
    HapticFeedback.mediumImpact();
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${context.trr('deleted')}：${w.exercise(e.exerciseId).name(context.read<SettingsProvider>().lang)}',
        ),
        persist: false,
        action: SnackBarAction(
          label: context.trr('undo'),
          textColor: const Color(0xFFC7D2FE),
          onPressed: () {
            w.upsertEntry(widget.date, e);
            final now = w.entriesFor(widget.date);
            final from = now.length - 1;
            if (idx >= 0 && idx < from) w.reorder(widget.date, from, idx);
          },
        ),
      ),
    );
  }

  Future<void> _clearDay() async {
    final ok = await confirmDialog(
      context,
      title: context.trr('clearDay'),
      message: context.trr('clearDayConfirm'),
      action: context.trr('delete'),
    );
    if (!ok || !mounted) return;
    context.read<WorkoutProvider>().clearDay(widget.date);
    _note.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final w = context.watch<WorkoutProvider>();
    final entries = w.entriesFor(widget.date);
    final flow = s.editMode == EditMode.flow;
    final volume = entries.fold<double>(0, (a, e) => a + e.volume);

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Row(
        children: [
          _Chip(
            icon: Icons.format_list_numbered_rounded,
            text: context.tr('itemsCount', {'n': entries.length}),
          ),
          const SizedBox(width: 8),
          if (volume > 0)
            _Chip(
              icon: Icons.scale_rounded,
              text: '${context.tr('totalVolume')} ${fmtNum(volume)} kg',
            ),
        ],
      ),
    );

    final noteField = Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        decoration: cardDecoration(radius: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.edit_note_rounded, color: AppColors.indigo, size: 20),
                const SizedBox(width: 6),
                Text(context.tr('dayNote'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            TextField(
              controller: _note,
              minLines: 2,
              maxLines: 6,
              onChanged: (v) => context.read<WorkoutProvider>().setNote(widget.date, v),
              decoration: InputDecoration(
                hintText: context.tr('dayNoteHint'),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat(s.lang == 'en' ? 'MMM d, y' : 'y年M月d日', s.dateLocale).format(widget.date),
            ),
            Text(
              _isToday
                  ? '${context.tr('today')} · ${DateFormat('EEEE', s.dateLocale).format(widget.date)}'
                  : DateFormat('EEEE', s.dateLocale).format(widget.date),
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.subtle,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Tooltip(
            message: flow ? context.tr('listMode') : context.tr('flowMode'),
            child: IconButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                s.setEditMode(flow ? EditMode.list : EditMode.flow);
              },
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) => RotationTransition(
                  turns: Tween(begin: 0.75, end: 1.0).animate(a),
                  child: FadeTransition(opacity: a, child: c),
                ),
                child: Icon(
                  flow ? Icons.account_tree_rounded : Icons.grid_view_rounded,
                  key: ValueKey(flow),
                  color: AppColors.indigo,
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: AppColors.card,
            onSelected: (v) {
              if (v == 'clear') _clearDay();
            },
            itemBuilder: (c) => [
              PopupMenuItem(
                value: 'clear',
                enabled: entries.isNotEmpty || _note.text.isNotEmpty,
                child: Row(
                  children: [
                    const Icon(Icons.delete_sweep_outlined, color: AppColors.danger),
                    const SizedBox(width: 10),
                    Text(c.tr('clearDay')),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(a),
            child: child,
          ),
        ),
        child: flow
            ? FlowEditor(
                key: const ValueKey('flow'),
                date: widget.date,
                header: header,
                footer: noteField,
                onAdd: _addNext,
                onEdit: _edit,
                onDelete: _delete,
              )
            : ListEditor(
                key: const ValueKey('list'),
                date: widget.date,
                header: header,
                footer: noteField,
                onAdd: _addMany,
                onEdit: _edit,
                onDelete: _delete,
              ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: const Duration(milliseconds: 250),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.indigoSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.indigo),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(fontSize: 12.5, color: AppColors.indigo, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}
