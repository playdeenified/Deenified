import 'dart:ui' as ui;

import 'package:flutter/material.dart';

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
    if (adaptSurface) {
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
