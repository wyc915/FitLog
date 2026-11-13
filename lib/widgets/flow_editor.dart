import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../providers/workout_provider.dart';
import '../theme.dart';
import 'common.dart';
import 'exercise_icon.dart';

/// Timeline editor: exercises in time order, each arrow points to the next.
class FlowEditor extends StatelessWidget {
  const FlowEditor({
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

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: header),
        SliverToBoxAdapter(child: Column(children: [const _StartPill(), const FlowArrow()])),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverReorderableList(
            itemCount: entries.length,
            onReorderStart: (_) => HapticFeedback.mediumImpact(),
            onReorderItem: (a, b) => w.reorder(date, a, b),
            proxyDecorator: (child, i, anim) => AnimatedBuilder(
              animation: anim,
              builder: (c, ch) {
                final t = Curves.easeOut.transform(anim.value);
                return Transform.scale(
                  scale: lerpDouble(1, 1.03, t),
                  child: Material(
                    color: Colors.transparent,
                    elevation: lerpDouble(0, 10, t)!,
                    shadowColor: AppColors.indigo.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(20),
                    child: ch,
                  ),
                );
              },
              child: child,
            ),
            itemBuilder: (c, i) {
              final e = entries[i];
              return Column(
                    key: ValueKey(e.id),
                    children: [
                      _FlowNode(
                        index: i,
                        entry: e,
                        onTap: () => onEdit(e),
                        onDelete: () => onDelete(e),
                      ),
                      const FlowArrow(),
                    ],
                  )
                  .animate(key: ValueKey('a${e.id}'))
                  .fadeIn(duration: 300.ms, delay: (50 * i).ms)
                  .slideY(begin: 0.15, curve: Curves.easeOutCubic);
            },
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _AddNode(
              label: context.tr('addNext'),
              hint: entries.isEmpty ? context.tr('emptyDayFlow') : null,
              onTap: onAdd,
              pulse: entries.isEmpty,
            ),
          ),
        ),
        SliverToBoxAdapter(child: footer),
      ],
    );
  }
}

class _StartPill extends StatelessWidget {
  const _StartPill();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(color: AppColors.indigo, borderRadius: BorderRadius.circular(20)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 18),
        const SizedBox(width: 4),
        Text(
          context.tr('start'),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

class _FlowNode extends StatelessWidget {
  const _FlowNode({
    required this.index,
    required this.entry,
    required this.onTap,
    required this.onDelete,
  });
  final int index;
  final WorkoutEntry entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WorkoutProvider>();
    final ex = w.exercise(entry.exerciseId);
    return Dismissible(
      key: ValueKey('d${entry.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline, color: AppColors.danger),
      ),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.indigoLine.withValues(alpha: 0.6)),
            ),
            child: Row(
              children: [
                ExerciseIcon(ex, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.indigo,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: entry.time == null ? AppColors.subtle : AppColors.indigo,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            entry.time ?? context.tr('setTime'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: entry.time == null ? AppColors.subtle : AppColors.indigo,
                            ),
                          ),
                          if (context.watch<WorkoutProvider>().prEntryIds.contains(entry.id))
                            const PrBadge(),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ex.name(context.lang),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entrySummary(context, ex, entry),
                        style: TextStyle(color: AppColors.subtle, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: Padding(
                    padding: EdgeInsets.all(10),
                    child: Icon(Icons.drag_indicator_rounded, color: AppColors.subtle),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated connector that "draws" itself downward, ending in an arrowhead.
class FlowArrow extends StatelessWidget {
  const FlowArrow({super.key, this.height = 34});
  final double height;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeOutCubic,
    builder: (c, t, _) => CustomPaint(size: Size(24, height), painter: _ArrowPainter(t)),
  );
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final top = 4.0;
    final end = top + (size.height - 8 - top) * t;
    final line = Paint()
      ..color = AppColors.indigoLine
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, top), Offset(x, end), line);
    if (t > 0.6) {
      final o = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
      final head = Paint()
        ..color = AppColors.indigo.withValues(alpha: o)
        ..style = PaintingStyle.fill;
      final tip = end + 4;
      final path = Path()
        ..moveTo(x, tip)
        ..lineTo(x - 6, tip - 8)
        ..quadraticBezierTo(x, tip - 5, x + 6, tip - 8)
        ..close();
      canvas.drawPath(path, head);
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.t != t;
}

/// Dashed "+" tile used to append to the flow / list.
class _AddNode extends StatelessWidget {
  const _AddNode({required this.label, required this.onTap, this.hint, this.pulse = false});
  final String label;
  final String? hint;
  final VoidCallback onTap;
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    Widget tile = DashedAddTile(
      label: label,
      hint: hint,
      onTap: onTap,
      height: hint == null ? 64 : 92,
    );
    if (pulse) {
      tile = tile
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(begin: 1, end: 1.015, duration: 1200.ms, curve: Curves.easeInOut);
    }
    return tile;
  }
}

class DashedAddTile extends StatelessWidget {
  const DashedAddTile({
    super.key,
    required this.label,
    required this.onTap,
    this.hint,
    this.height = 64,
    this.vertical = false,
  });
  final String label;
  final String? hint;
  final VoidCallback onTap;
  final double height;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final content = vertical
        ? Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_circle_rounded, color: AppColors.indigo, size: 32),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.indigo, fontWeight: FontWeight.w700),
              ),
            ],
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_circle_rounded, color: AppColors.indigo),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      color: AppColors.indigo,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              if (hint != null) ...[
                const SizedBox(height: 6),
                Text(hint!, style: TextStyle(color: AppColors.subtle, fontSize: 12.5)),
              ],
            ],
          );
    return Material(
      color: AppColors.indigoSoft.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: CustomPaint(
          painter: _DashPainter(),
          child: SizedBox(height: height, width: double.infinity, child: content),
        ),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20)).deflate(1);
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = AppColors.indigo.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 7), paint);
        d += 12;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
