import 'package:flutter/material.dart';

class DepthBackdrop extends StatelessWidget {
  const DepthBackdrop({super.key});

  @override
  Widget build(BuildContext context) => const RepaintBoundary(
        child: ColoredBox(
            color: Color(0xFFF8F9FF), child: CustomPaint(painter: _Backdrop())),
      );
}

class _Backdrop extends CustomPainter {
  const _Backdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width;
    final h = size.height;
    final paint = Paint();
    void wash(Offset center, double radius, Color color) {
      paint.shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawRect(rect, paint);
    }

    wash(Offset(w * .04, h * .13), h * .69, const Color(0xE6C5D9FF));
    wash(Offset(w * 1.05, h * .84), h * .62, const Color(0xDAFFD9BC));
    wash(Offset(w * .1, h * .96), h * .44, const Color(0x88FFF3C6));
    wash(Offset(w * .89, h * .18), w * .66, const Color(0x65FFF6E8));
    // A pair of quiet crescents behind the top corners.
    for (final (center, radius) in [
      (Offset(w * .945, h * .19), w * .089),
      (Offset(w * .035, h * .28), w * .048)
    ]) {
      final cut = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
          Path()
            ..addOval(Rect.fromCircle(
                center: center + Offset(radius * .43, -radius * .21),
                radius: radius * .88)));
      canvas.drawPath(cut, Paint()..color = const Color(0x30FFFFFF));
    }
  }

  @override
  bool shouldRepaint(_Backdrop old) => false;
}
