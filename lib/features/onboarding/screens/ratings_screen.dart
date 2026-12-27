import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

/// "Rate us — it would help a ton." Triggers the native StoreKit review
/// prompt. Placed right after the "Plan complete!" dopamine beat.
class RatingsScreen extends ConsumerStatefulWidget {
  const RatingsScreen({super.key});

  @override
  ConsumerState<RatingsScreen> createState() => _RatingsScreenState();
}

class _RatingsScreenState extends ConsumerState<RatingsScreen> {
  final _inAppReview = InAppReview.instance;
  // Once they tap "Rate Us", the button becomes "Continue" and they stay
  // on the screen until they manually advance.
  bool _rated = false;

  Future<void> _requestReview() async {
    HapticFeedback.mediumImpact();
    try {
      if (await _inAppReview.isAvailable()) {
        await _inAppReview.requestReview();
      }
    } catch (_) {
      // Never block onboarding on a rating failure.
    }
    // Do NOT auto-advance — flip the button to "Continue" and let the user
    // tap it themselves once they're done with the rating prompt.
    if (mounted) {
      setState(() => _rated = true);
    }
  }

  void _advance() {
    HapticFeedback.lightImpact();
    ref.read(onboardingProvider.notifier).nextStep();
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      footer: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OnboardingButton(_rated ? 'Continue' : 'Rate us',
                onPressed: _rated ? _advance : _requestReview),
            if (!_rated)
              TextButton(
                  onPressed: _advance,
                  child: const Text('Maybe later',
                      style: TextStyle(
                          color: OnboardingPalette.muted,
                          fontWeight: FontWeight.w700))),
          ]),
      child: const Column(mainAxisSize: MainAxisSize.min, children: [
        OnboardingArt(symbol: '💛'),
        SizedBox(height: 20),
        OnboardingStars(size: 43),
        SizedBox(height: 24),
        OnboardingTitle('Rate Deenified',
            detail:
                'We\'re a small team building this for the Ummah. A quick rating would help a ton and lets more Muslims find us.'),
      ]),
    );
  }
}
