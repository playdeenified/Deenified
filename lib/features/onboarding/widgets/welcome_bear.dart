import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'onboarding_ui.dart';

class WelcomeBear extends StatelessWidget {
  const WelcomeBear({super.key});

  @override
  Widget build(BuildContext context) {
    final short = MediaQuery.sizeOf(context).height < 710;
    final motion = !MediaQuery.disableAnimationsOf(context);
    final size = MediaQuery.sizeOf(context).height < 620
        ? 142.0
        : (short ? 174.0 : 248.0);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      TweenAnimationBuilder<double>(
        tween: Tween(begin: motion ? 0.0 : 1.0, end: 1.0),
        duration: const Duration(milliseconds: 540),
        curve: Curves.easeOutBack,
        builder: (_, t, child) => Transform.scale(
            scale: .85 + .15 * t,
            alignment: Alignment.bottomCenter,
            child: child),
        child: DecoratedBox(
            decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: OnboardingPalette.shadow,
                borderRadius: BorderRadius.circular(22)),
            child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: 20, vertical: short ? 7 : 11),
                child: Text('Assalamu alaikum!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: short ? 16 : 18,
                        fontWeight: FontWeight.w700,
                        color: OnboardingPalette.ink)))),
      ),
      Transform.translate(
          offset: const Offset(-18, -6),
          child: Transform.rotate(
              angle: math.pi / 4,
              child: const ColoredBox(
                  color: Colors.white, child: SizedBox.square(dimension: 13)))),
      HamzaBear(size: size, wave: motion),
    ]);
  }
}

/// One illustration for launch, sign-in and the first onboarding step.
class HamzaBear extends StatelessWidget {
  const HamzaBear({super.key, required this.size, this.wave = false});
  final double size;
  final bool wave;

  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: size,
      child: Stack(fit: StackFit.expand, children: [
        Positioned(
            bottom: 3,
            left: size * .18,
            right: size * .18,
            child: Container(
                height: 10,
                decoration: const BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.elliptical(90, 10)),
                    boxShadow: [
                      BoxShadow(
                          color: Color(0x423D2858),
                          blurRadius: 16,
                          spreadRadius: 2)
                    ]))),
        Image.asset('assets/images/welcome_bear.png',
            semanticLabel: 'A smiling teddy bear waves hello',
            filterQuality: FilterQuality.medium),
        if (wave)
          ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 2100),
            builder: (_, t, __) => CustomPaint(painter: _WaveLines(t)),
          )),
      ]));
}

/// Two small motion marks follow the direction of the raised paw.
class _WaveLines extends CustomPainter {
  const _WaveLines(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.2;
    for (var i = 0; i < 2; i++) {
      final phase = (t * 3 - i * .13).clamp(0, 2.8) % 1;
      final strength = math.sin(phase * math.pi) * (1 - t * t);
      paint.color = const Color(0xFFF2A20B).withValues(alpha: strength);
      final r = size.width * (.122 + .027 * i + .025 * phase);
      canvas.drawArc(
          Rect.fromCircle(
              center: Offset(size.width * .195, size.height * .56), radius: r),
          math.pi - .24,
          .78,
          false,
          paint);
    }
  }

  @override
  bool shouldRepaint(_WaveLines old) => t != old.t;
}
