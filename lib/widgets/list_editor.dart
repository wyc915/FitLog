import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../providers/settings_provider.dart';
import '../providers/workout_provider.dart';
import '../theme.dart';
import 'common.dart';
import 'exercise_icon.dart';
import 'flow_editor.dart' show DashedAddTile;

/// Box/grid editor: no ordering, just everything trained that day,
/// grouped by body part.
class ListEditor extends StatelessWidget {
  const ListEditor({
    super.key,
    required this.date,
    required this.header,
    required this.footer,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final DateTime date;
  final Widget header;
  final Widget footer;
  final VoidCallback onAdd;
  final ValueChanged<WorkoutEntry> onEdit;
  final ValueChanged<WorkoutEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WorkoutProvider>();
    final entries = w.entriesFor(date);
    final groups = <MuscleGroup, List<WorkoutEntry>>{};
    for (final e in entries) {
      groups.putIfAbsent(w.exercise(e.exerciseId).group, () => []).add(e);
    }
    final ordered = MuscleGroup.values.where(groups.containsKey).toList();
    var n = 0;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: header),
        if (entries.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: DashedAddTile(
                label: context.tr('addExercise'),
                hint: context.tr('emptyDayList'),
                height: 120,
                onTap: onAdd,
              ),
            ).animate().fadeIn(duration: 300.ms).scaleXY(begin: 0.97),
          ),
        for (final g in ordered) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                      color: AppColors.indigo,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    groupLabel(context, g),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(width: 6),
                  Text('${groups[g]!.length}', style: TextStyle(color: AppColors.subtle)),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisExtent: 150,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              delegate: SliverChildListDelegate([
                for (final e in groups[g]!)
                  _Tile(entry: e, onTap: () => onEdit(e), onDelete: () => onDelete(e))
                      .animate(key: ValueKey('t${e.id}'))
                      .fadeIn(duration: 280.ms, delay: (40 * n++).ms)
                      .scaleXY(begin: 0.9, curve: Curves.easeOutBack),
              ]),
            ),
          ),
        ],
        if (entries.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: DashedAddTile(label: context.tr('addExercise'), onTap: onAdd),
            ),
          ),
        SliverToBoxAdapter(child: footer),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.entry, required this.onTap, required this.onDelete});
  final WorkoutEntry entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ex = context.watch<WorkoutProvider>().exercise(entry.exerciseId);
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        onLongPress: () async {
          HapticFeedback.mediumImpact();
          final ok = await confirmDialog(
            context,
            title: context.trr('delete'),
            message: ex.name(context.read<SettingsProvider>().lang),
            action: context.trr('delete'),
          );
          if (ok) onDelete();
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExerciseIcon(ex, size: 46),
                  const Spacer(),
                  if (context.watch<WorkoutProvider>().prEntryIds.contains(entry.id))
                    const PrBadge()
                  else
                    Icon(Icons.check_circle_rounded, color: AppColors.indigo, size: 20),
                ],
              ),
              const Spacer(),
              Text(
                ex.name(context.lang),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.2),
              ),
              const SizedBox(height: 4),
              Text(
                entrySummary(context, ex, entry),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.subtle, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
