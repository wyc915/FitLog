import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../providers/settings_provider.dart';
import '../theme.dart';

/// Sliding segmented control with an animated indigo thumb.
class PillSwitch extends StatelessWidget {
  const PillSwitch({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.icons,
  });
  final List<String> labels;
  final List<IconData>? icons;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.fill, borderRadius: BorderRadius.circular(14)),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth / labels.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                left: w * index,
                top: 0,
                bottom: 0,
                width: w,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.p.dark ? const Color(0xFF343A52) : AppColors.card,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.indigo.withValues(alpha: 0.14),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i != index) {
                            HapticFeedback.selectionClick();
                            onChanged(i);
                          }
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              color: i == index ? AppColors.indigo : AppColors.subtle,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (icons != null) ...[
                                  Icon(
                                    icons![i],
                                    size: 18,
                                    color: i == index ? AppColors.indigo : AppColors.subtle,
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Text(labels[i]),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Small "中 / EN" chip that flips the app language.
class LangToggle extends StatelessWidget {
  const LangToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    return Material(
      color: AppColors.indigoSoft,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          s.toggleLang();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.translate, size: 16, color: AppColors.indigo),
              const SizedBox(width: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
                    child: c,
                  ),
                ),
                child: Text(
                  s.lang == 'en' ? 'EN' : '中文',
                  key: ValueKey(s.lang),
                  style: TextStyle(color: AppColors.indigo, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _fmtNum(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
String fmtNum(double v) => _fmtNum(v);

/// One-line summary such as "3 × 10 · 60 kg" or "30 min · 5 km".
String entrySummary(BuildContext context, Exercise ex, WorkoutEntry e) {
  final t = context.tr;
  switch (ex.type) {
    case TrackType.cardio:
      final parts = <String>[
        if (e.durationMin != null) '${_fmtNum(e.durationMin!)} ${t('min')}',
        if (e.distanceKm != null) '${_fmtNum(e.distanceKm!)} km',
        if (e.calories != null) '${e.calories} kcal',
      ];
      return parts.isEmpty ? '—' : parts.join(' · ');
    case TrackType.time:
      if (e.sets.isEmpty) return '—';
      final secs = e.sets.map((s) => s.seconds ?? 0).toSet();
      return secs.length == 1
          ? '${e.sets.length} × ${secs.first}${t('sec')}'
          : '${e.sets.length} ${t('setsUnit')}';
    case TrackType.reps:
    case TrackType.weightReps:
      if (e.sets.isEmpty) return '—';
      final reps = e.sets.map((s) => s.reps ?? 0).toSet();
      final weights = e.sets.map((s) => s.weight ?? 0).toSet();
      final maxW = weights.reduce((a, b) => a > b ? a : b);
      if (reps.length == 1 && weights.length == 1) {
        final w = maxW > 0 ? ' · ${_fmtNum(maxW)} kg' : '';
        return '${e.sets.length} × ${reps.first}$w';
      }
      final w = maxW > 0 ? ' · ${t('max')} ${_fmtNum(maxW)} kg' : '';
      return '${e.sets.length} ${t('setsUnit')}$w';
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.trr('cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            minimumSize: const Size(88, 44),
          ),
          onPressed: () => Navigator.pop(c, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Small gold "🏆 PR" tag for record-setting sessions.
class PrBadge extends StatelessWidget {
  const PrBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(left: 6),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: AppColors.gold.withValues(alpha: AppColors.p.dark ? 0.22 : 0.14),
      borderRadius: BorderRadius.circular(8),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.emoji_events_rounded, size: 13, color: AppColors.gold),
        SizedBox(width: 3),
        Text(
          'PR',
          style: TextStyle(color: Color(0xFFB45309), fontSize: 11, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

/// Trophy + confetti celebration shown when a set beats the all-time best.
Future<void> showRecordCelebration(
  BuildContext context, {
  required String name,
  required double weight,
  required double previous,
}) {
  HapticFeedback.heavyImpact();
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'pr',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 420),
    transitionBuilder: (c, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: Tween(
          begin: 0.85,
          end: 1.0,
        ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
        child: child,
      ),
    ),
    pageBuilder: (c, _, _) => _Celebration(name: name, weight: weight, previous: previous),
  );
}

class _Celebration extends StatefulWidget {
  const _Celebration({required this.name, required this.weight, required this.previous});
  final String name;
  final double weight, previous;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration> with SingleTickerProviderStateMixin {
  late final _ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
    ..forward();

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 320,
        height: 420,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _ac,
                  builder: (_, _) => CustomPaint(painter: _ConfettiPainter(_ac.value)),
                ),
              ),
            ),
            Material(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(28),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
                child: SizedBox(
                  width: 260,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScaleTransition(
                        scale: CurvedAnimation(
                          parent: _ac,
                          curve: const Interval(0.05, 0.4, curve: Curves.elasticOut),
                        ),
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.gold.withValues(alpha: 0.4),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.emoji_events_rounded,
                            color: Colors.white,
                            size: 42,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        context.tr('newPR'),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${fmtNum(widget.weight)} kg',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: AppColors.indigo,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.tr('prDesc', {
                          'name': widget.name,
                          'w': fmtNum(widget.weight),
                          'prev': fmtNum(widget.previous),
                        }),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.subtle, height: 1.4),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                        onPressed: () => Navigator.pop(context),
                        child: Text(context.tr('prNice')),
                      ),
                    ],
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

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;
  static const _colors = [
    Color(0xFF4F46E5),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFFEC4899),
    Color(0xFF0EA5E9),
    Color(0xFF8B5CF6),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.32);
    for (var i = 0; i < 46; i++) {
      // deterministic pseudo-random per particle
      final r1 = ((i * 73) % 100) / 100, r2 = ((i * 37 + 11) % 100) / 100;
      final angle = (i / 46) * 6.2832 + r1;
      final speed = 120 + 140 * r2;
      final tt = Curves.easeOutCubic.transform(t);
      final gravity = 160 * t * t;
      final p = c + Offset(_cos(angle) * speed * tt, _sin(angle) * speed * tt + gravity);
      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: (1 - t).clamp(0, 1));
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(angle + t * 8 * (r1 - 0.5));
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -2, 8, 4), const Radius.circular(1.5)),
        paint,
      );
      canvas.restore();
    }
  }

  static double _cos(double a) => math.cos(a);
  static double _sin(double a) => math.sin(a);

  @override
  bool shouldRepaint(_ConfettiPainter o) => o.t != t;
}
