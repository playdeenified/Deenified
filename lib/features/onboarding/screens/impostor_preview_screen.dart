import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/widgets.dart';
import '../../impostor/impostor_banner.dart';
import '../../impostor/swipe_reveal.dart';
import '../providers/onboarding_provider.dart';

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
    final type = Theme.of(context).textTheme;
    return LayoutBuilder(builder: (context, constraints) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: BoxConstraints(
              minHeight: constraints.maxHeight - AppSpacing.lg * 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                        colors: [AppColors.softGold, AppColors.metallicGold]),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.metallicGold.withValues(alpha: .4),
                          blurRadius: 22,
                          spreadRadius: 1),
                    ],
                  ),
                  child: const ExcludeSemantics(
                      child: Text('🥸', style: TextStyle(fontSize: 38))),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Who’s the Impostor?',
                  textAlign: TextAlign.center,
                  style: type.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800, height: 1.15)),
              const SizedBox(height: AppSpacing.sm),
              Text('Learn your Deen with friends.',
                  textAlign: TextAlign.center,
                  style: type.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: AppSpacing.xl),
              Text(
                  'Two players get the same word. The impostor gets only a hint. Can you spot them?',
                  textAlign: TextAlign.center,
                  style: type.bodyMedium?.copyWith(height: 1.45)),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Row(children: [
                    _card(1),
                    const SizedBox(width: AppSpacing.sm),
                    _card(2),
                    const SizedBox(width: AppSpacing.sm),
                    _card(3),
                  ]),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Swipe up on a card to peek underneath. Release to hide it.',
                  textAlign: TextAlign.center,
                  style: type.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: AppSpacing.xl),
              Text('Play anywhere. One phone. Endless laughs.',
                  textAlign: TextAlign.center,
                  style:
                      type.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.lg),
              PremiumButton(
                text: 'CONTINUE',
                onPressed: () {
                  setState(() => _revealed = null);
                  ref.read(onboardingProvider.notifier).nextStep();
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      );
    });
  }
}

class _SampleCard extends StatelessWidget {
  const _SampleCard({required this.player});
  final int player;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 156,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF342E22), AppColors.heroBlack],
        ),
        border: Border.all(color: AppColors.softGold, width: 1.5),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(children: [
        Expanded(
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Player $player',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w700)))),
        const Icon(Icons.keyboard_double_arrow_up_rounded,
            color: AppColors.softGold, size: 24),
        const Center(
            child: SizedBox.square(
                dimension: 64, child: ImpostorArt(maskOnly: true))),
      ]),
    );
  }
}
