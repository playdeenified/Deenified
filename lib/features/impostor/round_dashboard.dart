import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'hold_to_reveal.dart';
import 'impostor_banner.dart';
import 'impostor_game.dart';
import '../../core/constants/app_constants.dart';
import 'round_glass.dart';
import 'widgets.dart';

class RoundDashboard extends StatelessWidget {
  const RoundDashboard({
    super.key,
    required this.round,
    required this.onExit,
    required this.onReveal,
    this.entrance = const AlwaysStoppedAnimation(1),
  });

  final ImpostorRound round;
  final VoidCallback onExit;
  final VoidCallback onReveal;
  final Animation<double> entrance;

  Animation<double> _stage(double start, double end) => entrance.drive(
      CurveTween(curve: Interval(start, end, curve: Curves.easeOutCubic)));

  @override
  Widget build(BuildContext context) {
    final controls = _stage(.68, 1);
    return FadeTransition(
      opacity: _stage(.26, .58),
      child: Scaffold(
        appBar: AppBar(
          leadingWidth: 76,
          leading: Center(
              child: GameIconButton(
            tooltip: 'Back',
            onPressed: onExit,
            icon: Icons.arrow_back_ios_new_rounded,
          )),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: RoundGlass(
                  child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.groups_rounded,
                      size: 20, color: GameColors.yellow),
                  const SizedBox(width: 7),
                  Text('${round.names.length} players',
                      style: const TextStyle(
                          color: GameColors.text, fontWeight: FontWeight.w700)),
                ]),
              )),
            ),
          ],
        ),
        body: SafeArea(
            top: false,
            child: Column(children: [
              Expanded(child: _body(context)),
              GameFooter(
                  child: FadeTransition(
                opacity: controls,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, .32), end: Offset.zero)
                      .animate(controls),
                  child: HoldToReveal(onReveal: onReveal),
                ),
              )),
            ])),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final names = round.names;
    final order = [
      ...names.skip(round.firstSpeaker),
      ...names.take(round.firstSpeaker)
    ];
    final type = Theme.of(context).textTheme;
    return LayoutBuilder(builder: (context, bounds) {
      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: bounds.maxHeight),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 450),
              padding: const EdgeInsets.fromLTRB(12, 22, 12, 40),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FadeTransition(
                    opacity: _stage(.51, .84),
                    child: SlideTransition(
                        position:
                            Tween(begin: const Offset(0, .45), end: Offset.zero)
                                .animate(_stage(.51, .84)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(
                                  text: order.first,
                                  style: const TextStyle(
                                      color: GameColors.accent)),
                              const TextSpan(text: ' starts the round'),
                            ]),
                            textAlign: TextAlign.center,
                            style: type.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                                height: 1.14,
                                letterSpacing: -.6),
                          ),
                        ))),
                const SizedBox(height: 12),
                _RoundTable(order: order, entrance: entrance),
                if (order.length > 8)
                  FadeTransition(
                      opacity: _stage(.67, 1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Wrap(
                            spacing: 6,
                            runSpacing: 7,
                            alignment: WrapAlignment.center,
                            children: [
                              for (var i = 7; i < order.length; i++)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 7),
                                  decoration: BoxDecoration(
                                      color: const Color(0x33FFFFFF),
                                      borderRadius: BorderRadius.circular(18)),
                                  child: Text.rich(TextSpan(children: [
                                    TextSpan(
                                        text: '${i + 1}  ',
                                        style: const TextStyle(
                                            color: GameColors.accent,
                                            fontWeight: FontWeight.bold)),
                                    TextSpan(text: order[i]),
                                  ])),
                                ),
                            ]),
                      )),
              ]),
            ),
          ),
        ),
      );
    });
  }
}

class _RoundTable extends StatelessWidget {
  const _RoundTable({required this.order, required this.entrance});
  final List<String> order;
  final Animation<double> entrance;

  @override
  Widget build(BuildContext context) {
    final seats = math.min(order.length, 8);
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, bounds) {
        final side = bounds.maxWidth;
        final center = Offset(side * .5, side * .54);
        final radius = side * .32;
        final artSize = side * .33;
        final table = entrance.drive(CurveTween(
            curve: const Interval(.28, .72, curve: Curves.easeOutCubic)));
        return Stack(children: [
          Positioned.fromRect(
            rect: Rect.fromCircle(center: center, radius: radius),
            child: FadeTransition(
              opacity: table,
              child: ScaleTransition(
                scale: Tween(begin: .58, end: 1.0).animate(table),
                child: const RoundGlass(
                    blur: 22,
                    tint: Color(0x26191108),
                    child: SizedBox.expand()),
              ),
            ),
          ),
          Positioned.fill(
              child: CustomPaint(
            painter: _ArrowPainter(
                seats: seats,
                center: center,
                radius: radius,
                progress: entrance.drive(CurveTween(
                    curve: const Interval(.72, .99, curve: Curves.easeInOut)))),
          )),
          Positioned.fromRect(
            rect: Rect.fromCenter(
                center: center, width: artSize, height: artSize),
            child: FadeTransition(
              opacity: table,
              child: RotationTransition(
                  turns: Tween(begin: -.065, end: 0.0).animate(table),
                  child: ScaleTransition(
                      scale: Tween(begin: .72, end: 1.0).animate(table),
                      child: const ImpostorArt())),
            ),
          ),
          for (var i = 0; i < seats; i++) _seat(i, seats, center, radius, side),
        ]);
      }),
    );
  }

  Widget _seat(int i, int seats, Offset center, double radius, double side) {
    final first = i == 0;
    final more = i == 7 && order.length > 8;
    final point = center +
        Offset.fromDirection(-math.pi / 2 + i * 2 * math.pi / seats, radius);
    final size = side *
        (first
            ? .19
            : seats <= 5
                ? .15
                : .12);
    final width = side *
        (first
            ? .7
            : seats <= 3
                ? .39
                : .33);
    final labelHeight = side * .074;
    final label = more ? 'more' : order[i];
    final avatar = _Avatar(
      size: size,
      initial: more
          ? '+${order.length - 7}'
          : order[i].characters.first.toUpperCase(),
      number: more ? null : i + 1,
    );
    final name = SizedBox(
      height: labelHeight,
      child: Center(
        child: Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: first
                  ? 18
                  : seats <= 5
                      ? 16
                      : 14,
              fontWeight: FontWeight.w700,
              color: GameColors.text,
              shadows: previewAppStyle
                  ? null
                  : const [Shadow(color: Colors.black, blurRadius: 7)],
            )),
      ),
    );
    final start = .38 + .18 * i / (seats - 1);
    final appear = entrance.drive(CurveTween(
        curve: Interval(start, start + .34, curve: Curves.easeOutCubic)));
    return Positioned(
      left: point.dx - width / 2,
      top: point.dy - size / 2 - (first ? labelHeight : 0),
      width: width,
      child: FadeTransition(
          opacity: appear,
          child: ScaleTransition(
              scale: Tween(begin: .6, end: 1.0).animate(appear),
              child: Semantics(
                label: more
                    ? '${order.length - 7} more players'
                    : '${i + 1}. $label',
                excludeSemantics: true,
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [if (first) name, avatar, if (!first) name]),
              ))),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(
      {required this.initial, required this.number, required this.size});
  final String initial;
  final int? number;
  final double size;

  @override
  Widget build(BuildContext context) {
    final first = number == 1;
    return SizedBox.square(
      dimension: size,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: first
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                            Color(0xFFFFF3BC),
                            GameColors.yellow,
                            Color(0xFFE89E10)
                          ])
                    : null,
                boxShadow: [
                  if (first)
                    const BoxShadow(
                        color: Color(0x70FFCD26),
                        blurRadius: 26,
                        spreadRadius: 2)
                  else
                    const BoxShadow(
                        color: Colors.black38,
                        blurRadius: 12,
                        offset: Offset(0, 5)),
                ],
              ),
              child: RoundGlass(
                blur: first ? 0 : 9,
                adaptSurface: !first,
                tint: first ? Colors.transparent : const Color(0x99332A20),
                child: Center(
                    child: SizedBox(
                  width: size * .68,
                  height: size * .61,
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(initial,
                          style: TextStyle(
                              fontSize: size * .46,
                              height: 1,
                              fontWeight: FontWeight.w900,
                              color: first
                                  ? GameColors.black
                                  : (previewAppStyle
                                      ? GameColors.text
                                      : const Color(0xFFFFE8A6))))),
                )),
              )),
        ),
        if (number != null)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: GameColors.black,
                  border: Border.all(
                      color:
                          first ? GameColors.yellow : const Color(0xFF77612D),
                      width: 1.5)),
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('$number',
                      style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          height: 1.15,
                          fontWeight: FontWeight.w800))),
            ),
          ),
      ]),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(
      {required this.seats,
      required this.center,
      required this.radius,
      required this.progress})
      : super(repaint: progress);
  final int seats;
  final Offset center;
  final double radius;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.value == 0) return;
    final circle = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()..style = PaintingStyle.stroke;
    // Clockwise from the starter to the second seat.
    const start = -math.pi / 2 + .35;
    final target = -math.pi / 2 + 2 * math.pi / seats - (seats > 5 ? .25 : .31);
    final end = start + (target - start) * progress.value;
    paint
      ..strokeCap = StrokeCap.round
      ..color = GameColors.yellow
      ..strokeWidth = 3;
    canvas.drawArc(circle, start, end - start, false, paint);
    final tip = center + Offset.fromDirection(end, radius);
    for (final angle in [-.65, .65]) {
      canvas.drawLine(
          tip,
          tip +
              Offset.fromDirection(
                  end - math.pi / 2 + angle, 9 * progress.value),
          paint);
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter old) =>
      old.progress != progress ||
      old.seats != seats ||
      old.radius != radius ||
      old.center != center;
}
