import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_mosque.dart';

abstract final class OnboardingPalette {
  static const ink = Color(0xFF192038);
  static const muted = Color(0xFF59627A);
  static const honey = Color(0xFFFFBD24);
  static const bronze = Color(0xFF955100);
  static const tint = Color(0xFFFFF5DA);
  static const blue = Color(0xFF416BD2);
  static const shadow = [
    BoxShadow(color: Color(0x12525890), blurRadius: 22, offset: Offset(0, 9)),
    BoxShadow(color: Color(0x09525890), blurRadius: 4, offset: Offset(0, 2)),
  ];
}

class OnboardingFrame extends StatelessWidget {
  const OnboardingFrame(
      {super.key,
      required this.step,
      required this.total,
      required this.showProgress,
      required this.onBack,
      required this.child});
  final int step;
  final int total;
  final bool showProgress;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 270);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FF),
        body: Stack(fit: StackFit.expand, children: [
          const RepaintBoundary(child: CustomPaint(painter: _Backdrop())),
          SafeArea(
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(children: [
                if (showProgress)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 5, 18, 8),
                    child: Row(children: [
                      DecoratedBox(
                        decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: OnboardingPalette.shadow),
                        child: IconButton(
                          tooltip: 'Back',
                          onPressed: onBack,
                          constraints: const BoxConstraints.tightFor(
                              width: 44, height: 44),
                          icon: const Icon(Icons.chevron_left_rounded,
                              size: 26, color: OnboardingPalette.muted),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20)),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: (step + 1) / total),
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          builder: (_, progress, __) => LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(10),
                            color: OnboardingPalette.honey,
                            backgroundColor: Colors.white,
                            semanticsLabel: 'Step ${step + 1} of $total',
                          ),
                        ),
                      )),
                      const SizedBox(width: 12),
                      if (step == 0)
                        Text('1 / $total',
                            style: const TextStyle(
                                color: OnboardingPalette.muted,
                                fontWeight: FontWeight.w700,
                                fontSize: 13))
                      else
                        const GlassMosque(size: 44),
                    ]),
                  ),
                Expanded(
                  child: ClipRect(
                    child: AnimatedSwitcher(
                      duration: duration,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween(
                                  begin: const Offset(0, .022),
                                  end: Offset.zero)
                              .animate(animation),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(key: ValueKey(step), child: child),
                    ),
                  ),
                ),
              ]),
            )),
          ),
        ]),
      ),
    );
  }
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

/// The action stays within reach. With a keyboard or very large text the
/// entire page scrolls together so the action can't cover a field.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage(
      {super.key,
      required this.child,
      this.footer,
      this.alignment = Alignment.center});
  final Widget child;
  final Widget? footer;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final horizontal = box.maxWidth < 360 ? 16.0 : 22.0;
        final vertical = box.maxHeight < 590 ? 10.0 : 20.0;
        final pinned = box.maxHeight >= 410 &&
            MediaQuery.viewInsetsOf(context).bottom == 0 &&
            MediaQuery.textScalerOf(context).scale(16) < 26;
        final action = footer == null
            ? null
            : Padding(
                padding: EdgeInsets.fromLTRB(horizontal, 10, horizontal, 14),
                child: footer,
              );
        // Keep the field subtree mounted when the keyboard moves the footer.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
                child: LayoutBuilder(
              builder: (context, viewport) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: horizontal, vertical: vertical),
                          child: ConstrainedBox(
                              constraints: BoxConstraints(
                                  minHeight: pinned
                                      ? math.max(
                                          0, viewport.maxHeight - 2 * vertical)
                                      : 0),
                              child:
                                  Align(alignment: alignment, child: child))),
                      if (!pinned && action != null) action,
                    ]),
              ),
            )),
            if (pinned && action != null) action,
          ],
        );
      });
}

class OnboardingTitle extends StatelessWidget {
  const OnboardingTitle(this.title,
      {super.key, this.label, this.detail, this.large = false});
  final String title;
  final String? label;
  final String? detail;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final small = MediaQuery.sizeOf(context).width < 360;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (label != null) ...[
        Text(label!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: OnboardingPalette.bronze,
                fontSize: 14,
                height: 1.2,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
      ],
      Text(title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: OnboardingPalette.ink,
              fontWeight: FontWeight.w800,
              letterSpacing: large ? -1.3 : -.75,
              fontSize: large ? (small ? 36 : 43) : (small ? 23 : 28),
              height: 1.1)),
      if (detail != null) ...[
        const SizedBox(height: 12),
        OnboardingBody(detail!),
      ],
    ]);
  }
}

class OnboardingBody extends StatelessWidget {
  const OnboardingBody(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(text,
      textAlign: TextAlign.center,
      style: const TextStyle(
          fontSize: 16,
          height: 1.42,
          color: OnboardingPalette.muted,
          fontWeight: FontWeight.w500));
}

class OnboardingButton extends StatelessWidget {
  const OnboardingButton(this.label,
      {super.key,
      required this.onPressed,
      this.secondary = false,
      this.busy = false});
  final String label;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final gold = (enabled || busy) && !secondary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 170),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: secondary
            ? Colors.white
            : gold
                ? OnboardingPalette.honey
                : const Color(0xFFE4E7F0),
        boxShadow: gold
            ? const [
                BoxShadow(
                    color: Color(0x45F3B00C),
                    blurRadius: 20,
                    offset: Offset(0, 8)),
                BoxShadow(color: Color(0xFFC58A08), offset: Offset(0, 3)),
              ]
            : secondary
                ? OnboardingPalette.shadow
                : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: gold
              ? const BoxDecoration(
                  gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFDB5E),
                    Color(0xFFFFC627),
                    Color(0xFFFFB823)
                  ],
                ))
              : null,
          child: InkWell(
            onTap: enabled
                ? () {
                    HapticFeedback.selectionClick();
                    FocusScope.of(context).unfocus();
                    onPressed!();
                  }
                : null,
            child: Container(
              alignment: Alignment.center,
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: busy
                  ? const SizedBox.square(
                      dimension: 23,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: OnboardingPalette.ink))
                  : Text(label,
                      textAlign: TextAlign.center,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                              letterSpacing: 0,
                              height: 1.18,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: !enabled
                                  ? const Color(0xFF788299)
                                  : secondary
                                      ? OnboardingPalette.muted
                                      : OnboardingPalette.ink)),
            ),
          ),
        ),
      ),
    );
  }
}

class OnboardingCard extends StatelessWidget {
  const OnboardingCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(18),
      this.selected = false,
      this.onTap,
      this.radius = 22});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool selected;
  final VoidCallback? onTap;
  final double radius;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: selected ? const Color(0xFFFFFBEB) : Colors.white,
          border: Border.all(
              width: 2,
              color: selected ? OnboardingPalette.honey : Colors.white),
          boxShadow: selected
              ? const [
                  BoxShadow(
                      color: Color(0x39D5960E),
                      blurRadius: 19,
                      offset: Offset(0, 7)),
                ]
              : OnboardingPalette.shadow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(radius - 2),
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      );
}

class OnboardingBadge extends StatelessWidget {
  const OnboardingBadge(this.symbol, {super.key, this.size = 44});
  final String symbol;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
          child: Container(
        height: size,
        width: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF5F8FF), Color(0xFFE7EEFF)]),
          borderRadius: BorderRadius.circular(size * .36),
        ),
        child: Text(symbol,
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: size * .62, height: 1)),
      ));
}

/// A central emblem and floating tiles, drawn entirely with the app's own
/// artwork and the system emoji font.
class OnboardingArt extends StatelessWidget {
  const OnboardingArt({super.key, this.symbol, this.large = false});
  final String? symbol;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final short = MediaQuery.sizeOf(context).height < 700;
    final side = large ? (short ? 162.0 : 220.0) : (short ? 106.0 : 148.0);
    return ExcludeSemantics(
        child: SizedBox(
      height: side,
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 316,
          height: 216,
          child: Stack(alignment: Alignment.center, children: [
            for (final size in [210.0, 171.0])
              Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .26),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: .58), width: 1.4),
                  )),
            if (symbol == null)
              const GlassMosque(size: 181)
            else
              Text(symbol!,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(fontSize: 113, shadows: [
                    Shadow(
                        color: Color(0x28223980),
                        blurRadius: 20,
                        offset: Offset(0, 12))
                  ])),
            if (large) ...[
              _tile('📖', 16, 52, -.19),
              _tile('🎧', 244, 25, .15),
              _tile('🎮', 231, 150, .19),
            ],
          ]),
        ),
      ),
    ));
  }

  Widget _tile(String icon, double left, double top, double angle) =>
      Positioned(
          left: left,
          top: top,
          child: Transform.rotate(
              angle: angle,
              child: Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: OnboardingPalette.shadow,
                ),
                child: Text(icon,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(fontSize: 30)),
              )));
}

class OnboardingStars extends StatelessWidget {
  const OnboardingStars({super.key, this.count = 5, this.size = 34});
  final int count;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
        label: '$count stars',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < count; i++)
            Icon(Icons.star_rounded,
                size: size, color: OnboardingPalette.honey),
        ]),
      );
}
