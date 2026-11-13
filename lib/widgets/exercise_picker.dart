import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../providers/settings_provider.dart';
import '../providers/workout_provider.dart';
import '../theme.dart';
import 'exercise_icon.dart';

/// Returns the chosen exercise ids (single mode → one id), or null.
Future<List<String>?> showExercisePicker(
  BuildContext context, {
  required bool multi,
  Set<String> alreadyAdded = const {},
}) => showModalBottomSheet<List<String>>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _Picker(multi: multi, alreadyAdded: alreadyAdded),
);

class _Picker extends StatefulWidget {
  const _Picker({required this.multi, required this.alreadyAdded});
  final bool multi;
  final Set<String> alreadyAdded;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  MuscleGroup? _group;
  String _q = '';
  final List<String> _picked = [];

  void _tap(Exercise ex) {
    HapticFeedback.selectionClick();
    if (!widget.multi) {
      Navigator.pop(context, [ex.id]);
      return;
    }
    if (widget.alreadyAdded.contains(ex.id)) return;
    setState(() => _picked.contains(ex.id) ? _picked.remove(ex.id) : _picked.add(ex.id));
  }

  Future<void> _custom() async {
    final w = context.read<WorkoutProvider>();
    final ex = await showDialog<Exercise>(
      context: context,
      builder: (_) => _CustomDialog(initialName: _q, initialGroup: _group),
    );
    if (ex == null || !mounted) return;
    final created = w.addCustomExercise(ex.zh, ex.group, ex.type);
    _tap(created);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WorkoutProvider>();
    final lang = context.watch<SettingsProvider>().lang;
    final q = _q.trim().toLowerCase();
    final list = w.allExercises.where((e) {
      if (_group != null && e.group != _group) return false;
      if (q.isEmpty) return true;
      return e.zh.toLowerCase().contains(q) || e.en.toLowerCase().contains(q);
    }).toList();

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.88,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(widget.multi ? 'chooseExercises' : 'chooseExercise'),
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton.icon(
                  onPressed: _custom,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(context.tr('customExercise')),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: context.tr('search'),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              children: [
                _GroupChip(
                  label: context.tr('all'),
                  selected: _group == null,
                  onTap: () => setState(() => _group = null),
                ),
                for (final g in MuscleGroup.values)
                  if (g != MuscleGroup.other || w.customExercises.any((e) => e.group == g))
                    _GroupChip(
                      label: groupLabel(context, g),
                      selected: _group == g,
                      onTap: () => setState(() => _group = g),
                    ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off_rounded, size: 44, color: AppColors.indigoLine),
                        const SizedBox(height: 8),
                        Text(context.tr('noResult'), style: TextStyle(color: AppColors.subtle)),
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          onPressed: _custom,
                          icon: const Icon(Icons.add_rounded),
                          label: Text(context.tr('customExercise')),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    key: ValueKey('${_group?.name}-$q'),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 130,
                      mainAxisExtent: 124,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                    ),
                    itemCount: list.length,
                    itemBuilder: (c, i) {
                      final ex = list[i];
                      final added = widget.alreadyAdded.contains(ex.id);
                      final picked = _picked.contains(ex.id);
                      return _ExerciseTile(
                            ex: ex,
                            lang: lang,
                            picked: picked,
                            added: added,
                            addedLabel: context.tr('added'),
                            onTap: () => _tap(ex),
                          )
                          .animate()
                          .fadeIn(duration: 220.ms, delay: (12 * i.clamp(0, 30)).ms)
                          .scaleXY(begin: 0.94, curve: Curves.easeOutCubic);
                    },
                  ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: widget.multi && _picked.isNotEmpty
                ? SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context, List<String>.from(_picked)),
                        child: Text(context.tr('addN', {'n': _picked.length})),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  const _GroupChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.indigo : AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppColors.indigo : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
    ),
  );
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({
    required this.ex,
    required this.lang,
    required this.picked,
    required this.added,
    required this.addedLabel,
    required this.onTap,
  });
  final Exercise ex;
  final String lang;
  final bool picked;
  final bool added;
  final String addedLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: picked ? 0.96 : 1,
      duration: const Duration(milliseconds: 180),
      child: Material(
        color: picked ? AppColors.indigoSoft : AppColors.card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: added ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: picked ? AppColors.indigo : AppColors.border,
                width: picked ? 1.8 : 1,
              ),
            ),
            child: Opacity(
              opacity: added ? 0.45 : 1,
              child: Stack(
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ExerciseIcon(ex, size: 50),
                      const SizedBox(height: 8),
                      Text(
                        ex.name(lang),
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: AnimatedScale(
                      scale: picked || added ? 1 : 0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutBack,
                      child: Icon(Icons.check_circle_rounded, color: AppColors.indigo, size: 20),
                    ),
                  ),
                  if (added)
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Text(
                        addedLabel,
                        style: TextStyle(fontSize: 10.5, color: AppColors.indigo),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomDialog extends StatefulWidget {
  const _CustomDialog({required this.initialName, this.initialGroup});
  final String initialName;
  final MuscleGroup? initialGroup;

  @override
  State<_CustomDialog> createState() => _CustomDialogState();
}

class _CustomDialogState extends State<_CustomDialog> {
  late final _name = TextEditingController(text: widget.initialName);
  late MuscleGroup _g = widget.initialGroup ?? MuscleGroup.chest;
  late TrackType _t = _g == MuscleGroup.cardio ? TrackType.cardio : TrackType.weightReps;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('customExercise')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            decoration: InputDecoration(hintText: context.tr('customName')),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<MuscleGroup>(
            initialValue: _g,
            decoration: InputDecoration(labelText: context.tr('group')),
            items: [
              for (final g in MuscleGroup.values)
                DropdownMenuItem(value: g, child: Text(groupLabel(context, g))),
            ],
            onChanged: (v) => setState(() {
              _g = v!;
              if (_g == MuscleGroup.cardio) _t = TrackType.cardio;
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<TrackType>(
            key: ValueKey(_t),
            initialValue: _t,
            decoration: InputDecoration(labelText: context.tr('trackType')),
            items: [
              for (final t in TrackType.values)
                DropdownMenuItem(value: t, child: Text(context.tr('t_${t.name}'))),
            ],
            onChanged: (v) => setState(() => _t = v!),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: () {
            final n = _name.text.trim();
            if (n.isEmpty) return;
            Navigator.pop(
              context,
              Exercise(id: '', group: _g, type: _t, zh: n, en: n, icon: Icons.star, custom: true),
            );
          },
          child: Text(context.tr('add')),
        ),
      ],
    );
  }
}
