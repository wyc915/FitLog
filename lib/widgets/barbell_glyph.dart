import 'package:flutter/widgets.dart';

/// FitLog's logo mark: a side-on barbell (bar, collars and two plates per
/// side). Drawn in a [size] × [size] square, centred, so it lines up with
/// the app icon renders in tool/render_icon_test.dart.
class BarbellGlyph extends StatelessWidget {
  const BarbellGlyph({super.key, required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _BarbellPainter(color));
}

class _BarbellPainter extends CustomPainter {
  _BarbellPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final paint = Paint()..color = color;

    // Centred rounded rect, in fractions of s.
    void box(double cx, double w, double h, double r) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c + Offset(cx * s, 0), width: w * s, height: h * s),
          Radius.circular(r * s),
        ),
        paint,
      );
    }

    box(0, 0.96, 0.07, 0.035); // bar
    for (final side in const [-1.0, 1.0]) {
      box(side * 0.215, 0.045, 0.17, 0.015); // collar
      box(side * 0.29, 0.10, 0.56, 0.035); // big plate
      box(side * 0.385, 0.075, 0.38, 0.03); // small plate
    }
  }

  @override
  bool shouldRepaint(_BarbellPainter old) => old.color != color;
}
