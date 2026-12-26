import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'impostor_banner.dart';
import 'impostor_game.dart';
import 'widgets.dart';

class RoundDashboard extends StatelessWidget {
  const RoundDashboard({super.key, required this.round});
  final ImpostorRound round;

  @override
  Widget build(BuildContext context) {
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                          text: order.first,
                          style: const TextStyle(color: GameColors.yellow)),
                      const TextSpan(text: ' starts the round'),
                    ]),
                    textAlign: TextAlign.center,
                    style: type.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        height: 1.14,
                        letterSpacing: -.6),
                  ),
                ),
                const SizedBox(height: 12),
                _RoundTable(order: order),
                if (order.length > 8)
                  Padding(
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
                                  color: GameColors.panel,
                                  borderRadius: BorderRadius.circular(18)),
                              child: Text.rich(TextSpan(children: [
                                TextSpan(
                                    text: '${i + 1}  ',
                                    style: const TextStyle(
                                        color: GameColors.yellow,
                                        fontWeight: FontWeight.bold)),
                                TextSpan(text: order[i]),
                              ])),
                            ),
                        ]),
                  ),
              ]),
            ),
          ),
        ),
      );
    });
  }
}

class _RoundTable extends StatelessWidget {
  const _RoundTable({required this.order});
  final List<String> order;

  @override
  Widget build(BuildContext context) {
    final seats = math.min(order.length, 8);
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, bounds) {
        final side = bounds.maxWidth;
        final center = Offset(side * .5, side * .54);
        final radius = side * .32;
        final artSize = side * .31;
        return Stack(children: [
          Positioned.fill(
              child: CustomPaint(
            painter:
                _TablePainter(seats: seats, center: center, radius: radius),
          )),
          Positioned.fromRect(
            rect: Rect.fromCenter(
                center: center, width: artSize, height: artSize),
            child: const ImpostorArt(),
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
              color: first ? Colors.white : const Color(0xFFE8E3D6),
            )),
      ),
    );
    return Positioned(
      left: point.dx - width / 2,
      top: point.dy - size / 2 - (first ? labelHeight : 0),
      width: width,
      child: Semantics(
        label: more ? '${order.length - 7} more players' : '${i + 1}. $label',
        excludeSemantics: true,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [if (first) name, avatar, if (!first) name]),
      ),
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
                        Color(0xFFFFED8A),
                        GameColors.yellow,
                        Color(0xFFF9AB16)
                      ],
                    )
                  : null,
              color: first ? null : const Color(0xFF30291B),
              border: Border.all(
                  color: first ? GameColors.black : const Color(0xFF77612D),
                  width: first ? 3 : 1.7),
              boxShadow: first
                  ? const [
                      BoxShadow(
                          color: Color(0x55FFCD26),
                          blurRadius: 24,
                          spreadRadius: 2)
                    ]
                  : null,
            ),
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
                              : const Color(0xFFFFE8A6)))),
            )),
          ),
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
                          height: 1.15,
                          fontWeight: FontWeight.w800))),
            ),
          ),
      ]),
    );
  }
}

class _TablePainter extends CustomPainter {
  const _TablePainter(
      {required this.seats, required this.center, required this.radius});
  final int seats;
  final Offset center;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final circle = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = const RadialGradient(colors: [
        Color(0xFF483715),
        Color(0xFF282113),
        Color(0xFF201C13),
      ], stops: [
        0,
        .72,
        1
      ]).createShader(circle);
    canvas.drawCircle(center, radius, paint);
    paint
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = const Color(0xFF56441E);
    canvas.drawCircle(center, radius, paint);

    // Clockwise from the starter to the second seat.
    const start = -math.pi / 2 + .35;
    final end = -math.pi / 2 + 2 * math.pi / seats - (seats > 5 ? .25 : .31);
    paint
      ..strokeCap = StrokeCap.round
      ..color = GameColors.yellow
      ..strokeWidth = 3;
    canvas.drawArc(circle, start, end - start, false, paint);
    final tip = center + Offset.fromDirection(end, radius);
    for (final angle in [-.65, .65]) {
      canvas.drawLine(
          tip, tip + Offset.fromDirection(end - math.pi / 2 + angle, 9), paint);
    }
  }

  @override
  bool shouldRepaint(_TablePainter old) =>
      old.seats != seats || old.radius != radius || old.center != center;
}
