import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import 'impostor_game.dart';
import 'round_glass.dart';
import 'widgets.dart';

class RoundResult extends StatelessWidget {
  const RoundResult({super.key, required this.round});
  final ImpostorRound round;

  @override
  Widget build(BuildContext context) {
    final impostors = round.impostors.map((i) => round.names[i]).toList();
    final others = [
      for (final (i, name) in round.names.indexed)
        if (!round.impostors.contains(i)) name,
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _ImpostorPanel(names: impostors, total: round.names.length),
            const SizedBox(height: 14),
            RoundGlass(
                radius: 22,
                blur: 18,
                tint: const Color(0x99201910),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 12, 16),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Secret word',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(color: GameColors.muted)),
                        const SizedBox(height: 3),
                        Text(round.answer.word,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                    fontWeight: FontWeight.w800, height: 1.12)),
                      ],
                    )),
                    const SizedBox(width: 8),
                    GameIconButton(
                      tooltip: 'Did you know?',
                      icon: Icons.lightbulb_outline_rounded,
                      color: GameColors.accent,
                      onPressed: () => showGameSheet(
                        context,
                        builder: (context) =>
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          const Eyebrow('DID YOU KNOW?'),
                          const SizedBox(height: 12),
                          Text(round.answer.fact,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge),
                        ]),
                      ),
                    ),
                  ]),
                )),
            if (impostors.length > 3) _players(impostors, impostors: true),
            _players(others),
          ]),
        ),
      ),
    );
  }

  Widget _players(List<String> names, {bool impostors = false}) {
    final ink = impostors
        ? GameColors.accent
        : (previewAppStyle ? GameColors.text : const Color(0xFFEDE8DF));
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 7,
          runSpacing: 7,
          children: [
            Icon(
                impostors
                    ? Icons.visibility_off_rounded
                    : Icons.people_outline_rounded,
                color: ink,
                semanticLabel: impostors ? 'Impostors' : 'Other players'),
            for (final name in names)
              RoundGlass(
                  blur: 0,
                  tint: impostors
                      ? const Color(0xB5483610)
                      : const Color(0xAA1A1919),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                    child: Text(name,
                        style: TextStyle(
                            color: ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                  )),
          ]),
    );
  }
}

class _ImpostorPanel extends StatelessWidget {
  const _ImpostorPanel({required this.names, required this.total});
  final int total;
  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final many = names.length > 3;
    final initial =
        many ? '${names.length}' : names.first.characters.first.toUpperCase();
    return LayoutBuilder(builder: (context, bounds) {
      final width = bounds.maxWidth;
      return RoundGlass(
          radius: 30,
          blur: 22,
          tint: const Color(0x4345310B),
          child: Container(
            constraints: BoxConstraints(minHeight: width * .81),
            decoration: previewAppStyle
                ? const BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [Color(0xFFFFF1CB), Colors.white]))
                : const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        Color(0x65E5A614),
                        Color(0x3034250E),
                        Color(0xC5110E0A)
                      ],
                    ),
                  ),
            child: Stack(alignment: Alignment.bottomLeft, children: [
              Positioned(
                right: 6,
                top: -width * .06,
                width: width * .71,
                height: width * .78,
                child: ExcludeSemantics(
                  child: FittedBox(
                      fit: BoxFit.contain,
                      alignment: Alignment.topRight,
                      child: Text(initial,
                          style: const TextStyle(
                              height: 1,
                              fontSize: 160,
                              fontWeight: FontWeight.w900,
                              color: Color(0x58FFCF36)))),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 50, 20, 22),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                            color: GameColors.yellow,
                            borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 6),
                        child: Text(
                            names.length == 1 ? 'Impostor' : 'Impostors',
                            style: const TextStyle(
                                color: GameColors.black,
                                fontWeight: FontWeight.w800,
                                fontSize: 15)),
                      ),
                      const SizedBox(height: 9),
                      if (!many)
                        for (final name in names)
                          SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(name,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        height: 1.1,
                                        fontSize:
                                            names.length == 1 ? 46 : 32))),
                          ),
                      if (many)
                        Text('${names.length} of $total players',
                            style: const TextStyle(
                                fontWeight: FontWeight.w900, fontSize: 30)),
                    ]),
              ),
            ]),
          ));
    });
  }
}
