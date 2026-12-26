import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

/// Quick dopamine beat after the loading screen: "Plan complete!"
class PlanCompleteScreen extends ConsumerStatefulWidget {
  const PlanCompleteScreen({super.key});

  @override
  ConsumerState<PlanCompleteScreen> createState() => _PlanCompleteScreenState();
}

class _PlanCompleteScreenState extends ConsumerState<PlanCompleteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pop;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _pop = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
    _controller.forward();
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      footer: OnboardingButton('Continue',
          onPressed: () => ref.read(onboardingProvider.notifier).nextStep()),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ScaleTransition(
            scale: _pop, child: const OnboardingArt(symbol: '🏆', large: true)),
        const SizedBox(height: 24),
        const OnboardingTitle('Plan complete!',
            large: true,
            detail:
                'We\'ve built a personalized path to help you reconnect with the Qur\'an — one small habit at a time.'),
      ]),
    );
  }
}
