import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';

/// A frosted silhouette over a gold disc, isolated from the page behind it.
class GlassMosque extends StatelessWidget {
  const GlassMosque({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox.square(
            dimension: size,
            child: FittedBox(
              child: SizedBox.square(
                dimension: 200,
                child: CustomPaint(
                  painter: const _GoldDisc(),
                  foregroundPainter: const _Reflections(),
                  child: ClipPath(
                    clipper: const _Mosque(),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white,
                              Color(0xCDFFFFFF),
                              Color(0x9EFFFFFF),
                              Color(0x7FFFFFFF),
                              Color(0xF2FFFFFF)
                            ],
                            stops: [.28, .494, .5, .61, .78],
                          ),
                        ),
                        child: SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

const _disc = Rect.fromLTRB(13, 7, 187, 181);

class _GoldDisc extends CustomPainter {
  const _GoldDisc();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawOval(
        const Rect.fromLTRB(45, 180, 155, 187),
        Paint()
          ..color = const Color(0x50AB6F05)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    canvas.drawOval(
        _disc,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.52, -.68),
            radius: .95,
            colors: [
              Color(0xFFFFF2B8),
              AppColors.softGold,
              AppColors.metallicGold,
              Color(0xFFDA990A)
            ],
            stops: [0, .36, .72, 1],
          ).createShader(_disc));
    canvas.save();
    canvas.clipPath(Path()..addOval(_disc));
    // Two sweeps give the frosted foreground something to refract.
    canvas.drawPath(
        Path()
          ..moveTo(0, 113)
          ..cubicTo(88, 66, 92, 146, 200, 86)
          ..lineTo(200, 200)
          ..lineTo(0, 200)
          ..close(),
        Paint()
          ..shader = const LinearGradient(colors: [
            Color(0xFFFFD146),
            Color(0x80B67900),
            Color(0xFFFFE584)
          ]).createShader(_disc));
    canvas.drawPath(
        Path()
          ..moveTo(0, 134)
          ..cubicTo(64, 180, 129, 75, 200, 126)
          ..lineTo(200, 200)
          ..lineTo(0, 200)
          ..close(),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFEA92), Color(0xC0EDAB15), Color(0xFFFFD859)],
            stops: [.62, .85, 1],
          ).createShader(_disc));
    canvas.drawPath(
        _Mosque.silhouette.shift(const Offset(0, 4)),
        Paint()
          ..color = const Color(0x62945B00)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GoldDisc oldDelegate) => false;
}

class _Mosque extends CustomClipper<Path> {
  const _Mosque();

  static final silhouette = _build();

  static Path _build() {
    final shape = Path()
      ..moveTo(40, 137)
      ..lineTo(40, 90)
      ..lineTo(38, 86)
      ..lineTo(38, 78)
      ..quadraticBezierTo(38, 72, 46, 65)
      ..quadraticBezierTo(54, 72, 54, 78)
      ..lineTo(54, 86)
      ..lineTo(52, 90)
      ..lineTo(52, 111)
      ..lineTo(64, 111)
      ..lineTo(64, 104)
      ..cubicTo(58, 77, 82, 74, 100, 58)
      ..cubicTo(118, 74, 142, 77, 136, 104)
      ..lineTo(136, 111)
      ..lineTo(148, 111)
      ..lineTo(148, 90)
      ..lineTo(146, 86)
      ..lineTo(146, 78)
      ..quadraticBezierTo(146, 72, 154, 65)
      ..quadraticBezierTo(162, 72, 162, 78)
      ..lineTo(162, 86)
      ..lineTo(160, 90)
      ..lineTo(160, 137)
      ..quadraticBezierTo(160, 144, 153, 144);
    // Trace the doorway and windows as part of the same edge.
    for (final (x, w, y) in [
      (129.0, 6.0, 121.0),
      (100.0, 12.0, 111.0),
      (71.0, 6.0, 121.0),
    ]) {
      shape
        ..lineTo(x + w, 144)
        ..lineTo(x + w, y + w)
        ..quadraticBezierTo(x + w, y + w * .45, x, y)
        ..quadraticBezierTo(x - w, y + w * .45, x - w, y + w)
        ..lineTo(x - w, 144);
    }
    return shape
      ..lineTo(47, 144)
      ..quadraticBezierTo(40, 144, 40, 137)
      ..close();
  }

  @override
  Path getClip(Size size) => silhouette;

  @override
  bool shouldReclip(_Mosque oldClipper) => false;
}

class _Reflections extends CustomPainter {
  const _Reflections();

  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()..color = Colors.white;
    final moon = Path.combine(
        PathOperation.difference,
        Path()..addOval(const Rect.fromLTRB(90, 35, 110, 55)),
        Path()..addOval(const Rect.fromLTRB(95, 32, 113, 50)));
    canvas.drawPath(moon, light);
    canvas.drawLine(
        const Offset(100, 53), const Offset(100, 60), light..strokeWidth = 1.8);
    light
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0x41FFFFFF), Colors.white],
          stops: [.38, .59, .81]).createShader(_disc);
    canvas.drawPath(_Mosque.silhouette, light);
    canvas.drawOval(
        _disc.deflate(2.4),
        light
          ..strokeWidth = 2.2
          ..shader = const SweepGradient(
            colors: [
              Color(0x14FFFFFF),
              Color(0xBCFFFFFF),
              Color(0x14FFFFFF),
              Color(0xE6FFFFFF),
              Color(0x14FFFFFF),
            ],
            stops: [0, .17, .4, .64, 1],
          ).createShader(_disc));
  }

  @override
  bool shouldRepaint(_Reflections oldDelegate) => false;
}
