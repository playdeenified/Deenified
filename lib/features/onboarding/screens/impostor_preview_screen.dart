import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../impostor/impostor_banner.dart';
import '../../impostor/round_glass.dart';
import '../../impostor/swipe_reveal.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

/// A fixed example so onboarding never consumes a word from the real deck.
class ImpostorPreviewScreen extends ConsumerStatefulWidget {
  const ImpostorPreviewScreen({super.key});

  @override
  ConsumerState<ImpostorPreviewScreen> createState() =>
      _ImpostorPreviewScreenState();
}

class _ImpostorPreviewScreenState extends ConsumerState<ImpostorPreviewScreen> {
  int? _revealed;

  Widget _card(int player) {
    final visible = _revealed == player;
    return Expanded(
      child: IgnorePointer(
        ignoring: _revealed != null && !visible,
        child: SwipeReveal(
          key: ValueKey('preview-$player'),
          compact: true,
          onChanged: (show, _) {
            if (show || _revealed == player) {
              setState(() => _revealed = show ? player : null);
            }
          },
          cover: _SampleCard(player: player),
          underlay: visible
              ? CardUnderlay(
                  compact: true,
                  word: player == 3 ? null : 'Kaaba',
                  hint: player == 3 ? 'Direction' : null,
                )
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      footer: OnboardingButton('Continue', onPressed: () {
        setState(() => _revealed = null);
        ref.read(onboardingProvider.notifier).nextStep();
      }),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const OnboardingBadge('🥸', size: 64),
        const SizedBox(height: 18),
        const OnboardingTitle('Who’s the Impostor?',
            label: 'Learn your Deen with friends.',
            detail:
                'Two players get the same word. The impostor gets only a hint. Can you spot them?'),
        const SizedBox(height: 24),
        ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Row(children: [
              _card(1),
              const SizedBox(width: 8),
              _card(2),
              const SizedBox(width: 8),
              _card(3)
            ])),
        const SizedBox(height: 20),
        const OnboardingBody(
            'Swipe up on a card to peek underneath. Release to hide it.'),
        const SizedBox(height: 18),
        const Text('Play anywhere. One phone. Endless laughs.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontWeight: FontWeight.w700, color: OnboardingPalette.ink)),
      ]),
    );
  }
}

class _SampleCard extends StatelessWidget {
  const _SampleCard({required this.player});
  final int player;

  @override
  Widget build(BuildContext context) {
    return RoundGlass(
        radius: 16,
        tint: const Color(0xEE17130C),
        child: Container(
          height: 156,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Column(children: [
            Expanded(
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Player $player',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700)))),
            const Icon(Icons.keyboard_double_arrow_up_rounded,
                color: AppColors.softGold, size: 24),
            const Center(
                child: SizedBox.square(
                    dimension: 64, child: ImpostorArt(maskOnly: true))),
          ]),
        ));
  }
}
