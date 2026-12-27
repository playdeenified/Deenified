import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../impostor/impostor_banner.dart';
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
          showSwipeCue: player == 1,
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
        ref
            .read(onboardingProvider.notifier)
            .nextStep(fromStep: impostorDemoStep);
      }),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const OnboardingTitle('Who’s the Impostor?'),
        const SizedBox(height: 36),
        ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Row(children: [
              _card(1),
              const SizedBox(width: 8),
              _card(2),
              const SizedBox(width: 8),
              _card(3)
            ])),
      ]),
    );
  }
}

class _SampleCard extends StatelessWidget {
  const _SampleCard({required this.player});
  final int player;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        height: MediaQuery.sizeOf(context).height < 660 ? 166 : 206,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF3A3640),
                Color(0xFF1C1C26),
                Color(0xFF272437)
              ]),
        ),
        child: Column(children: [
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Player $player',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w700))),
          const Expanded(
              child: Center(
                  child: SizedBox.square(
                      dimension: 72, child: ImpostorArt(maskOnly: true)))),
          const Icon(Icons.keyboard_double_arrow_up_rounded,
              color: AppColors.softGold, size: 28),
        ]),
      ),
    );
  }
}
