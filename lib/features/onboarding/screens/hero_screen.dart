import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';
import '../widgets/welcome_bear.dart';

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
    final compact = MediaQuery.sizeOf(context).height < 620;
    return OnboardingPage(
      footer: OnboardingButton('Begin my journey',
          onPressed: () => ref.read(onboardingProvider.notifier).nextStep()),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const WelcomeBear(),
        SizedBox(height: compact ? 8 : 18),
        OnboardingTitle(title, large: !compact),
        SizedBox(height: compact ? 10 : 16),
        if (compact)
          const Text(mission,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14, height: 1.3, color: OnboardingPalette.muted))
        else
          const OnboardingBody(mission),
      ]),
    );
  }
}
