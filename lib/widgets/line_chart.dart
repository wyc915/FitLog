import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'common.dart';

class ChartPoint {
  final DateTime x;
  final double y;
  const ChartPoint(this.x, this.y);
}

/// Animated time-series line chart with a soft gradient fill, tap / drag to
/// inspect a point, and an optional highlighted (record) point.
class TrendChart extends StatefulWidget {
  const TrendChart({
    super.key,
    required this.points,
    required this.unit,
    required this.formatDate,
    this.highlightIndex,
    this.height = 210,
    this.color,
  });

  final List<ChartPoint> points;
  final String unit;
  final String Function(DateTime) formatDate;
  final int? highlightIndex;
  final double height;
  final Color? color;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> with SingleTickerProviderStateMixin {
  late final _ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..forward();
  int? _sel;

  @override
  void didUpdateWidget(TrendChart old) {
    super.didUpdateWidget(old);
    if (old.points.length != widget.points.length ||
        (old.points.isNotEmpty &&
            widget.points.isNotEmpty &&
            (old.points.first.x != widget.points.first.x ||
                old.points.last.y != widget.points.last.y))) {
      _sel = null;
      _ac.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  void _pick(Offset local, Size size) {
    final pts = widget.points;
    if (pts.isEmpty) return;
    final geo = _Geo(pts, size);
    var best = 0;
    var bestD = double.infinity;
    for (var i = 0; i < pts.length; i++) {
      final d = (geo.px(pts[i]).dx - local.dx).abs();
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    if (best != _sel) {
      HapticFeedback.selectionClick();
      setState(() => _sel = best);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? AppColors.indigo;
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, c) {
          final size = Size(c.maxWidth, widget.height);
          final sel = _sel;
          Widget? tip;
          if (sel != null && sel < widget.points.length) {
            final p = widget.points[sel];
            final pos = _Geo(widget.points, size).px(p);
            const w = 116.0;
            tip = Positioned(
              left: (pos.dx - w / 2).clamp(0, size.width - w),
              top: math.max(0, pos.dy - 58),
              width: w,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppColors.p.dark ? AppColors.fill2 : AppColors.ink,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${fmtNum(p.y)} ${widget.unit}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        widget.formatDate(p.x),
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _pick(d.localPosition, size),
            onHorizontalDragUpdate: (d) => _pick(d.localPosition, size),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _ac,
                    builder: (_, _) => CustomPaint(
                      painter: _TrendPainter(
                        points: widget.points,
                        t: Curves.easeOutCubic.transform(_ac.value),
                        color: color,
                        grid: AppColors.border,
                        label: AppColors.subtle,
                        card: AppColors.card,
                        selected: _sel,
                        highlight: widget.highlightIndex,
                        formatDate: widget.formatDate,
                      ),
                    ),
                  ),
                ),
                ?tip,
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Maps data to pixels; shared by painter and hit-testing.
class _Geo {
  _Geo(this.pts, this.size) {
    var lo = pts.map((p) => p.y).reduce(math.min);
    var hi = pts.map((p) => p.y).reduce(math.max);
    if (hi - lo < 1e-6) {
      lo -= 1;
      hi += 1;
    }
    final pad = (hi - lo) * 0.18;
    minY = lo - pad;
    maxY = hi + pad;
    if (lo >= 0 && minY < 0) minY = 0;
    x0 = pts.first.x.millisecondsSinceEpoch.toDouble();
    x1 = pts.last.x.millisecondsSinceEpoch.toDouble();
  }

  final List<ChartPoint> pts;
  final Size size;
  late double minY, maxY, x0, x1;
  static const left = 40.0, right = 14.0, top = 16.0, bottom = 26.0;

  Rect get plot => Rect.fromLTRB(left, top, size.width - right, size.height - bottom);

  Offset px(ChartPoint p) {
    final r = plot;
    final fx = x1 == x0 ? 0.5 : (p.x.millisecondsSinceEpoch - x0) / (x1 - x0);
    final fy = (p.y - minY) / (maxY - minY);
    return Offset(r.left + fx * r.width, r.bottom - fy * r.height);
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.t,
    required this.color,
    required this.grid,
    required this.label,
    required this.card,
    required this.selected,
    required this.highlight,
    required this.formatDate,
  });

  final List<ChartPoint> points;
  final double t;
  final Color color, grid, label, card;
  final int? selected, highlight;
  final String Function(DateTime) formatDate;

  void _text(Canvas c, String s, Offset at, {TextAlign align = TextAlign.left}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(color: label, fontSize: 10.5),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    var dx = at.dx;
    if (align == TextAlign.right) dx -= tp.width;
    if (align == TextAlign.center) dx -= tp.width / 2;
    tp.paint(c, Offset(dx, at.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final g = _Geo(points, size);
    final r = g.plot;

    // grid + y labels
    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = r.bottom - r.height * i / 3;
      canvas.drawLine(Offset(r.left, y), Offset(r.right, y), gp);
      _text(
        canvas,
        fmtNum(_nice(g.minY + (g.maxY - g.minY) * i / 3)),
        Offset(r.left - 8, y),
        align: TextAlign.right,
      );
    }
    // x labels
    final y = size.height - 10;
    _text(canvas, formatDate(points.first.x), Offset(r.left, y));
    if (points.length > 1) {
      _text(canvas, formatDate(points.last.x), Offset(r.right, y), align: TextAlign.right);
    }

    final px = [for (final p in points) g.px(p)];

    // reveal clip (left → right)
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, r.left + (r.width + 12) * t, size.height));

    final line = Path()..moveTo(px.first.dx, px.first.dy);
    for (var i = 1; i < px.length; i++) {
      final a = px[i - 1], b = px[i];
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    if (px.length > 1) {
      final fill = Path.from(line)
        ..lineTo(px.last.dx, r.bottom)
        ..lineTo(px.first.dx, r.bottom)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.0)],
          ).createShader(r),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
    }

    final dense = px.length > 40;
    for (var i = 0; i < px.length; i++) {
      final hl = i == highlight, sel = i == selected;
      if (dense && !hl && !sel && i != px.length - 1) continue;
      final rad = sel ? 6.0 : (hl ? 5.5 : 3.6);
      canvas.drawCircle(px[i], rad + 2, Paint()..color = card);
      canvas.drawCircle(px[i], rad, Paint()..color = hl ? AppColors.gold : color);
    }
    canvas.restore();

    if (selected != null && selected! < px.length) {
      final p = px[selected!];
      canvas.drawLine(
        Offset(p.dx, r.top),
        Offset(p.dx, r.bottom),
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..strokeWidth = 1.2,
      );
    }
  }

  double _nice(double v) => (v * 10).roundToDouble() / 10;

  @override
  bool shouldRepaint(_TrendPainter o) =>
      o.t != t ||
      o.points != points ||
      o.selected != selected ||
      o.color != color ||
      o.highlight != highlight;
}
