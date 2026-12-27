import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import 'impostor_banner.dart';
import 'impostor_game.dart';
import 'round_glass.dart';
import 'swipe_reveal.dart';

class PrivateCard extends StatefulWidget {
  const PrivateCard(
      {super.key,
      required this.card,
      required this.onReady,
      this.closing = false,
      this.showSwipeCue = false});
  final PlayerCard card;
  final bool showSwipeCue;
  final bool closing;
  final ValueChanged<bool> onReady;

  @override
  State<PrivateCard> createState() => _PrivateCardState();
}

class _PrivateCardState extends State<PrivateCard> {
  bool _showing = false;
  bool _seen = false;

  void _onReveal(bool visible, bool viewed) {
    setState(() {
      _showing = visible;
      _seen = viewed;
    });
    widget.onReady(!visible && viewed);
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return SwipeReveal(
      key: const ValueKey('private-card'),
      onChanged: _onReveal,
      showSwipeCue: widget.showSwipeCue,
      underlay: _showing
          ? CardUnderlay(word: widget.card.word, hint: widget.card.hint)
          : null,
      cover: RoundGlass(
        adaptSurface: false,
        radius: 32,
        blur: 24,
        tint: previewAppStyle ? AppColors.heroBlack : const Color(0x8C130F08),
        child: Container(
          height: 344,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              radius: .88,
              center: Alignment(.65, -.7),
              colors: [Color(0x335A491B), Color(0x00000000)],
            ),
          ),
          child: Column(children: [
            Expanded(
              child: _showing || widget.closing
                  ? const SizedBox.shrink()
                  : Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                            _seen ? 'Card hidden' : 'Swipe up to reveal',
                            style: type.headlineLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.6)),
                      ),
                    ),
            ),
            const SizedBox.square(
                dimension: 138, child: ImpostorArt(maskOnly: true)),
            SizedBox(
              height: 38,
              child: widget.closing
                  ? null
                  : _showing && _seen
                      ? Icon(Icons.check_rounded,
                          color: AppColors.softGold,
                          size: 32,
                          semanticLabel: 'Release to hide')
                      : const Icon(Icons.keyboard_double_arrow_up_rounded,
                          color: AppColors.softGold, size: 36),
            ),
          ]),
        ),
      ),
    );
  }
}
