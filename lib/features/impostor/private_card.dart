import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import 'impostor_banner.dart';
import 'impostor_game.dart';
import 'swipe_reveal.dart';

class PrivateCard extends StatefulWidget {
  const PrivateCard(
      {super.key,
      required this.card,
      required this.onReady,
      this.onComplete,
      this.showSwipeCue = false});
  final PlayerCard card;
  final bool showSwipeCue;
  final ValueChanged<bool> onReady;
  final VoidCallback? onComplete;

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
      onComplete: widget.onComplete,
      underlay: _showing
          ? CardUnderlay(word: widget.card.word, hint: widget.card.hint)
          : null,
      cover: Container(
        height: 344,
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: const RadialGradient(
            radius: 1.15,
            center: Alignment(.45, -.5),
            colors: [Color(0xFF393122), AppColors.heroBlack],
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border:
                Border.all(color: AppColors.softGold.withValues(alpha: .35)),
          ),
          child: Column(children: [
            Expanded(
              child: _showing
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
              child: _showing && _seen
                  ? Icon(Icons.check_rounded,
                      color: AppColors.softGold,
                      size: 32,
                      semanticLabel: widget.onComplete == null
                          ? 'Release to hide'
                          : 'Release to start')
                  : const Icon(Icons.keyboard_double_arrow_up_rounded,
                      color: AppColors.softGold, size: 36),
            ),
          ]),
        ),
      ),
    );
  }
}
