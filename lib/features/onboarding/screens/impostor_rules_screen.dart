import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

class ImpostorRulesScreen extends ConsumerWidget {
  const ImpostorRulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OnboardingPage(
      footer: OnboardingButton('Sounds fun!',
          onPressed: () => ref
              .read(onboardingProvider.notifier)
              .nextStep(fromStep: impostorRulesStep)),
      child: const Column(mainAxisSize: MainAxisSize.min, children: [
        OnboardingTitle('How to play'),
        SizedBox(height: 26),
        _Rule(
            symbol: '🕋',
            title: 'Two players get the same word.',
            example: 'Kaaba'),
        SizedBox(height: 14),
        _Rule(
            symbol: '🥸',
            title: 'The Impostor gets a hint.',
            example: 'Direction'),
        SizedBox(height: 26),
        OnboardingBody(
            'Take turns giving one-word clues. Then vote out loud to catch the Impostor.'),
      ]),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(
      {required this.symbol, required this.title, required this.example});
  final String symbol, title, example;
  @override
  Widget build(BuildContext context) => OnboardingCard(
        child: Row(children: [
          OnboardingBadge(symbol, size: 50),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(height: 1.24, color: OnboardingPalette.ink)),
                const SizedBox(height: 6),
                Text(example,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(color: OnboardingPalette.bronze)),
              ])),
        ]),
      );
}
