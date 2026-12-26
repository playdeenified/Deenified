import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

/// Merged opening screen (old Mission + Our Mission).
/// Big bold hook + a concise mission line, then a single CTA.
class HeroScreen extends ConsumerWidget {
  const HeroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const title = 'Your Deen.\nSimplified.';
    const mission = 'Low iman often isn\'t rebellion — it\'s burnout. '
        'Return to the Qur’an with guided recitation, test your '
        'knowledge with trivia, and play Islamic party games '
        'like Impostor with friends.';
    return OnboardingPage(
      footer: OnboardingButton('Begin my journey',
          onPressed: () => ref.read(onboardingProvider.notifier).nextStep()),
      child: const Column(mainAxisSize: MainAxisSize.min, children: [
        OnboardingArt(large: true),
        SizedBox(height: 24),
        OnboardingTitle(title, large: true),
        SizedBox(height: 16),
        OnboardingBody(mission),
      ]),
    );
  }
}
