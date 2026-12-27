import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../shared/widgets/app_page.dart';

/// A clipped blur and a directional reflection, shared across Impostor.
class RoundGlass extends StatelessWidget {
  const RoundGlass({
    super.key,
    required this.child,
    this.radius = 1000,
    this.adaptSurface = true,
    this.blur = 12,
    this.rimOpacity = 1,
    this.gradientOpacity = 1,
    this.tint = const Color(0x33282420),
  });
  final Widget child;
  final bool adaptSurface;
  final double radius;
  final double blur;
  final double rimOpacity;
  final double gradientOpacity;
  final Color tint;

  static const _reflection = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x32FFFFFF),
      Color(0x0AFFFFFF),
      Color(0x14000000),
      Color(0x1AFFFFFF)
    ],
    stops: [0, .4, .74, 1],
  );

  @override
  Widget build(BuildContext context) {
    if (previewAppStyle && adaptSurface) {
      return Container(
        clipBehavior: Clip.antiAlias,
        decoration:
            AppPage.card.copyWith(borderRadius: BorderRadius.circular(radius)),
        child: child,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        enabled: blur > 0,
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: CustomPaint(
          foregroundPainter: _GlassRim(radius, rimOpacity),
          child: ColoredBox(
              color: tint,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: gradientOpacity == 1
                      ? _reflection
                      : _reflection.scale(gradientOpacity),
                ),
                child: child,
              )),
        ),
      ),
    );
  }
}

class _GlassRim extends CustomPainter {
  const _GlassRim(this.radius, this.opacity);
  final double opacity;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const thickness = 1.0;
    final bounds = Offset.zero & size;
    canvas.drawRRect(
        RRect.fromRectAndRadius(bounds, Radius.circular(radius))
            .deflate(thickness / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..color = Colors.white.withValues(alpha: opacity)
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0x60FFF8E7),
              Color(0x10FFFFFF),
              Color(0x18FFE6AF),
              Color(0x4AFFF3D4)
            ],
            stops: [0, .42, .7, 1],
          ).createShader(bounds));
  }

  @override
  bool shouldRepaint(_GlassRim old) =>
      old.radius != radius || old.opacity != opacity;
}

/// Broad, stationary folds of light remain visible through the frosted table.
class RoundBackdrop extends CustomPainter {
  const RoundBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final paint = Paint();
    final w = size.width;
    final h = size.height;
    canvas.drawColor(const Color(0xFF090A0E), BlendMode.srcOver);
    void glow(Offset center, double radius, Color color) {
      paint.shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawRect(bounds, paint);
    }

    glow(Offset(w, h * .33), w * .72, const Color(0x69775620));
    glow(Offset(0, h * .67), w * .78, const Color(0x75513A12));
    glow(Offset(w * .9, h * .95), w * .8, const Color(0x573D2233));

    // A soft gold sweep runs behind the table, with a cooler shadow below.
    final curve = Path()
      ..moveTo(-w * .15, h * .68)
      ..cubicTo(w * .32, h * .57, w * .69, h * .63, w * 1.15, h * .21);
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0x90906023), Color(0xF8FFCE62), Color(0x995C3411)],
      ).createShader(bounds)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30)
      ..strokeWidth = w * .19;
    canvas.drawPath(curve, paint);
    paint
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3)
      ..strokeWidth = 1.6;
    canvas.drawPath(curve, paint);
    final shadow = Path()
      ..moveTo(-w * .12, h * .84)
      ..cubicTo(w * .28, h * .45, w * .70, h * .8, w * 1.15, h * .47);
    paint
      ..shader = const LinearGradient(
        colors: [Color(0x383D4557), Color(0xA16B7386), Color(0x20212939)],
      ).createShader(bounds)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20)
      ..strokeWidth = w * .13;
    canvas.drawPath(shadow, paint);
  }

  @override
  bool shouldRepaint(RoundBackdrop old) => false;
}
