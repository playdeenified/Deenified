import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/router/app_router.dart';
import 'round_glass.dart';

/// Both entry points open setup, preserving the user's original tab on Back.
class ImpostorBanner extends StatelessWidget {
  const ImpostorBanner({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return RoundGlass(
        adaptSurface: false,
        radius: compact ? 16 : 24,
        tint: const Color(0xF20E0E10),
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.8, 0.1),
                radius: 1.2,
                colors: [
                  Color(0xB76B4F15),
                  Color(0x86181613),
                  Color(0x00000000)
                ],
              ),
            ),
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                context.push(AppRoutes.impostor);
              },
              child: Padding(
                padding: compact
                    ? const EdgeInsets.fromLTRB(16, 10, 12, 10)
                    : const EdgeInsets.fromLTRB(20, 19, 14, 19),
                child: Row(children: [
                  if (compact) ...[
                    const ExcludeSemantics(
                        child: Text('🥸', style: TextStyle(fontSize: 24))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text('IMPOSTOR GAME',
                            style: theme.labelLarge?.copyWith(
                                color: Colors.white,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.w800))),
                    const CircleAvatar(
                        radius: 15,
                        backgroundColor: AppColors.metallicGold,
                        child: Icon(Icons.arrow_forward_rounded,
                            size: 19, color: AppColors.heroBlack)),
                  ] else ...[
                    Expanded(
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PARTY GAME',
                            style: theme.labelSmall?.copyWith(
                                color: AppColors.softGold,
                                letterSpacing: 2,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('Impostor',
                            style: theme.headlineLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.1)),
                        const SizedBox(height: 5),
                        Text('Pass the phone • 3–100',
                            style: theme.bodySmall
                                ?.copyWith(color: Colors.white70)),
                        const SizedBox(height: 14),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('Play now',
                              style: theme.titleSmall?.copyWith(
                                  color: AppColors.softGold,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(width: 5),
                          const Icon(Icons.arrow_forward_rounded,
                              size: 18, color: AppColors.softGold),
                        ]),
                      ],
                    )),
                    SizedBox.square(
                        dimension: (MediaQuery.sizeOf(context).width * .31)
                            .clamp(74.0, 132.0),
                        child: const ImpostorArt()),
                  ],
                ]),
              ),
            ),
          ),
        ));
  }
}

/// Original paired playing cards with the same masked eyes used on private cards.
class ImpostorArt extends StatelessWidget {
  const ImpostorArt({super.key, this.maskOnly = false});
  final bool maskOnly;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _PlayingCards(maskOnly),
        size: Size.infinite,
      );
}

class _PlayingCards extends CustomPainter {
  const _PlayingCards(this.maskOnly);
  final bool maskOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 150;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    final paint = Paint();
    void mask() {
      final path = Path()
        ..moveTo(-36, -13)
        ..quadraticBezierTo(-16, -18, 0, -7)
        ..quadraticBezierTo(16, -18, 36, -13)
        ..cubicTo(33, 10, 20, 23, 4, 10)
        ..quadraticBezierTo(0, 7, -4, 10)
        ..cubicTo(-20, 23, -33, 10, -36, -13);
      canvas.drawPath(path, paint..color = AppColors.softGold);
      for (final sign in [-1.0, 1.0]) {
        canvas.save();
        canvas.scale(sign, 1);
        canvas.drawPath(
            Path()
              ..moveTo(7, 2)
              ..quadraticBezierTo(15, -6, 26, -6)
              ..quadraticBezierTo(22, 9, 7, 2),
            paint..color = AppColors.heroBlack);
        canvas.restore();
      }
    }

    if (maskOnly) {
      canvas.scale(1.72);
      mask();
      return;
    }

    void card(double x, double y, double angle, bool face) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final r = RRect.fromRectAndRadius(
          const Rect.fromLTWH(-38, -52, 76, 104), const Radius.circular(11));
      canvas.drawShadow(Path()..addRRect(r), Colors.black, 5, false);
      canvas.drawRRect(
          r,
          paint
            ..color = face ? const Color(0xFF191816) : AppColors.metallicGold);
      canvas.drawRRect(
          r.deflate(3),
          Paint()
            ..color = face ? AppColors.softGold : const Color(0xFFFFE9A4)
            ..strokeWidth = 1.4
            ..style = PaintingStyle.stroke);
      if (face) {
        canvas.scale(.85);
        mask();
      }
      canvas.restore();
    }

    card(-19, -5, -.29, false);
    card(14, 7, .21, true);
  }

  @override
  bool shouldRepaint(_PlayingCards oldDelegate) =>
      oldDelegate.maskOnly != maskOnly;
}
