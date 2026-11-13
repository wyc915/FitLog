import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../providers/workout_provider.dart';
import '../screens/progress_screen.dart';
import '../theme.dart';
import 'common.dart';
import 'exercise_icon.dart';

class EntryEditResult {
  final WorkoutEntry entry;
  final bool deleted;
  EntryEditResult(this.entry, {this.deleted = false});
}

Future<EntryEditResult?> showEntryEditor(
  BuildContext context, {
  required WorkoutEntry entry,
  required DateTime date,
  bool showTime = false,
  bool isNew = false,
}) => showModalBottomSheet<EntryEditResult>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _EntryEditor(entry: entry, date: date, showTime: showTime, isNew: isNew),
);

class _EntryEditor extends StatefulWidget {
  const _EntryEditor({
    required this.entry,
    required this.date,
    required this.showTime,
    required this.isNew,
  });
  final WorkoutEntry entry;
  final DateTime date;
  final bool showTime;
  final bool isNew;

  @override
  State<_EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends State<_EntryEditor> {
  late WorkoutEntry e = widget.entry;
  late final _note = TextEditingController(text: e.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    e.note = _note.text.trim();
    Navigator.pop(context, EntryEditResult(e));
  }

  Future<void> _pickTime() async {
    final parts = e.time?.split(':');
    final initial = parts == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    final t = await showTimePicker(context: context, initialTime: initial);
    if (t != null) {
      setState(
        () =>
            e.time = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WorkoutProvider>();
    final ex = w.exercise(e.exerciseId);
    final last = w.lastBefore(
      e.exerciseId,
      widget.date.add(const Duration(days: 1)),
      excludeId: e.id,
    );
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
              child: Row(
                children: [
                  Hero(tag: 'ex-${e.id}', child: ExerciseIcon(ex, size: 52)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ex.name(context.lang),
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          groupLabel(context, ex.group),
                          style: TextStyle(color: AppColors.subtle),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('progress'),
                    icon: Icon(Icons.show_chart_rounded, color: AppColors.indigo),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ProgressScreen(exerciseId: e.exerciseId)),
                    ),
                  ),
                  if (!widget.isNew)
                    IconButton(
                      tooltip: context.tr('delete'),
                      icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                      onPressed: () => Navigator.pop(context, EntryEditResult(e, deleted: true)),
                    ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                children: [
                  if (last != null) ...[
                    _LastTime(
                      label: context.tr('lastTime', {
                        'date': DateFormat(
                          context.lang == 'en' ? 'MMM d' : 'M/d',
                          context.lang == 'en' ? 'en_US' : 'zh_TW',
                        ).format(last.$1),
                      }),
                      summary: entrySummary(context, ex, last.$2),
                      detail: _setsDetail(ex, last.$2),
                      hint: widget.isNew ? context.tr('prefilledHint') : null,
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (widget.showTime) ...[
                    _TimeRow(time: e.time, onTap: _pickTime),
                    const SizedBox(height: 16),
                  ],
                  if (ex.type == TrackType.cardio)
                    _CardioFields(entry: e, onChanged: () => setState(() {}))
                  else
                    _SetsEditor(type: ex.type, sets: e.sets, onChanged: () => setState(() {})),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _note,
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(
                      hintText: context.tr('note'),
                      prefixIcon: const Icon(Icons.notes_rounded),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: FilledButton(
                  onPressed: _save,
                  child: Text(context.tr(widget.isNew ? 'add' : 'save')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "50×8 · 50×6 · 45×10" style detail of every set.
String? _setsDetail(Exercise ex, WorkoutEntry e) {
  if (e.sets.length < 2) return null;
  return e.sets
      .map((s) {
        switch (ex.type) {
          case TrackType.time:
            return '${s.seconds ?? 0}s';
          case TrackType.reps:
            return (s.weight ?? 0) > 0 ? '${fmtNum(s.weight!)}×${s.reps ?? 0}' : '${s.reps ?? 0}';
          default:
            return '${fmtNum(s.weight ?? 0)}×${s.reps ?? 0}';
        }
      })
      .join(' · ');
}

class _LastTime extends StatelessWidget {
  const _LastTime({required this.label, required this.summary, this.detail, this.hint});
  final String label, summary;
  final String? detail, hint;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
    decoration: BoxDecoration(color: AppColors.fill, borderRadius: BorderRadius.circular(14)),
    child: Row(
      children: [
        Icon(Icons.history_rounded, size: 20, color: AppColors.subtle),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$label  ',
                      style: TextStyle(color: AppColors.subtle, fontSize: 12.5),
                    ),
                    TextSpan(
                      text: summary,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                  ],
                ),
              ),
              if (detail != null)
                Text(detail!, style: TextStyle(color: AppColors.subtle, fontSize: 12.5)),
              if (hint != null)
                Text(
                  hint!,
                  style: TextStyle(
                    color: AppColors.indigo,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  ).animate().fadeIn(duration: 250.ms);
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.time, required this.onTap});
  final String? time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.indigoSoft,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, color: AppColors.indigo),
            const SizedBox(width: 10),
            Text(context.tr('startTime'), style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(
              time ?? context.tr('setTime'),
              style: TextStyle(color: AppColors.indigo, fontWeight: FontWeight.w700, fontSize: 16),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.indigo),
          ],
        ),
      ),
    ),
  );
}

class _SetsEditor extends StatelessWidget {
  const _SetsEditor({required this.type, required this.sets, required this.onChanged});
  final TrackType type;
  final List<SetRecord> sets;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final weighted = type == TrackType.weightReps;
    final timed = type == TrackType.time;
    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 56),
            if (weighted)
              Expanded(
                child: Center(
                  child: Text(
                    '${context.tr('weight')} (kg)',
                    style: TextStyle(color: AppColors.subtle, fontSize: 12.5),
                  ),
                ),
              ),
            Expanded(
              child: Center(
                child: Text(
                  context.tr(timed ? 'seconds' : 'reps'),
                  style: TextStyle(color: AppColors.subtle, fontSize: 12.5),
                ),
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < sets.length; i++)
          Padding(
            key: ObjectKey(sets[i]),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  child: Text(
                    context.tr('setN', {'n': i + 1}),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
                if (weighted)
                  Expanded(
                    child: NumberStepper(
                      value: sets[i].weight ?? 0,
                      step: 2.5,
                      decimals: true,
                      onChanged: (v) {
                        sets[i].weight = v;
                        onChanged();
                      },
                    ),
                  ),
                if (weighted) const SizedBox(width: 8),
                Expanded(
                  child: NumberStepper(
                    value: (timed ? sets[i].seconds : sets[i].reps)?.toDouble() ?? 0,
                    step: timed ? 5 : 1,
                    onChanged: (v) {
                      if (timed) {
                        sets[i].seconds = v.round();
                      } else {
                        sets[i].reps = v.round();
                      }
                      onChanged();
                    },
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: IconButton(
                    icon: Icon(Icons.remove_circle_outline, size: 20, color: AppColors.subtle),
                    onPressed: sets.length <= 1
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            sets.removeAt(i);
                            onChanged();
                          },
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 200.ms).slideX(begin: 0.05),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.indigo,
              side: BorderSide(color: AppColors.indigoLine),
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              sets.add(
                sets.isNotEmpty
                    ? sets.last.copy()
                    : SetRecord(
                        weight: weighted ? 20 : null,
                        reps: timed ? null : 10,
                        seconds: timed ? 60 : null,
                      ),
              );
              onChanged();
            },
            icon: const Icon(Icons.add_rounded),
            label: Text(context.tr('addSet')),
          ),
        ),
      ],
    );
  }
}

class _CardioFields extends StatelessWidget {
  const _CardioFields({required this.entry, required this.onChanged});
  final WorkoutEntry entry;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    Widget row(String label, IconData icon, Widget field) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.indigo, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          SizedBox(width: 170, child: field),
        ],
      ),
    );
    return Column(
      children: [
        row(
          context.tr('duration'),
          Icons.timer_outlined,
          NumberStepper(
            value: entry.durationMin ?? 0,
            step: 5,
            onChanged: (v) {
              entry.durationMin = v == 0 ? null : v;
              onChanged();
            },
          ),
        ),
        row(
          context.tr('distance'),
          Icons.straighten_rounded,
          NumberStepper(
            value: entry.distanceKm ?? 0,
            step: 0.5,
            decimals: true,
            onChanged: (v) {
              entry.distanceKm = v == 0 ? null : v;
              onChanged();
            },
          ),
        ),
        row(
          context.tr('calories'),
          Icons.local_fire_department_outlined,
          NumberStepper(
            value: (entry.calories ?? 0).toDouble(),
            step: 10,
            onChanged: (v) {
              entry.calories = v == 0 ? null : v.round();
              onChanged();
            },
          ),
        ),
      ],
    );
  }
}

/// [-] value [+] with tap-to-type. Long-press on +/- repeats.
class NumberStepper extends StatefulWidget {
  const NumberStepper({
    super.key,
    required this.value,
    required this.step,
    required this.onChanged,
    this.decimals = false,
  });
  final double value;
  final double step;
  final bool decimals;
  final ValueChanged<double> onChanged;

  @override
  State<NumberStepper> createState() => _NumberStepperState();
}

class _NumberStepperState extends State<NumberStepper> {
  late final TextEditingController _c = TextEditingController(text: _fmt(widget.value));
  final _focus = FocusNode();

  String _fmt(double v) => fmtNum(v);

  @override
  void didUpdateWidget(NumberStepper old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _fmt(widget.value) != _c.text) _c.text = _fmt(widget.value);
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _bump(double d) {
    HapticFeedback.selectionClick();
    final v = (widget.value + d).clamp(0, 9999).toDouble();
    _c.text = _fmt(v);
    widget.onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData i, double d) => InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _bump(d),
      child: SizedBox(width: 34, height: 42, child: Icon(i, size: 18, color: AppColors.indigo)),
    );
    return Container(
      height: 44,
      decoration: BoxDecoration(color: AppColors.fill, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          btn(Icons.remove_rounded, -widget.step),
          Expanded(
            child: TextField(
              controller: _c,
              focusNode: _focus,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.numberWithOptions(decimal: widget.decimals),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(widget.decimals ? r'[0-9.]' : r'[0-9]')),
              ],
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              decoration: const InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (s) => widget.onChanged(double.tryParse(s) ?? 0),
            ),
          ),
          btn(Icons.add_rounded, widget.step),
        ],
      ),
    );
  }
}
