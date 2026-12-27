import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

// Screens
import 'hero_screen.dart';
import 'identity_screen.dart';
import 'motivation_screen.dart';
import 'relationship_screen.dart';
import 'friction_screen.dart';
import 'learning_style_screen.dart';
import 'practice_time_screen.dart';
import 'commitment_screen.dart';
import 'referral_source_screen.dart';
import 'impostor_preview_screen.dart';
import 'impostor_rules_screen.dart';
import 'referral_influencer_screen.dart';
import 'social_proof_screen.dart';
import 'loading_screen.dart';
import 'plan_complete_screen.dart';
import 'ratings_screen.dart';
import 'plan_reveal_screen.dart';
import 'paywall_screen.dart';
import 'signup_form_screen.dart';

/// Onboarding flow.
///
/// Renders ONLY the current step (not a PageView that keeps every screen
/// alive). This is deliberate: with a PageView, the LoadingScreen's timer
/// kept running in the background and animateToPage could desync from the
/// real step — causing duplicate screens, stuck transitions, and skips.
/// Here each screen is mounted only while it is the current step and is
/// disposed the moment we move on, so none of that can happen.
class OnboardingFlowScreen extends ConsumerWidget {
  const OnboardingFlowScreen({super.key});

  // The ordered list of step builders. Index == step number.
  // Keep this in sync with the indices in onboarding_provider.dart
  // (especially paywallStepIndex).
  static const List<Widget> _steps = [
    HeroScreen(), // 0
    IdentityScreen(), // 1  user_type
    MotivationScreen(), // 2  motivation
    RelationshipScreen(), // 3  relationship_with_allah
    FrictionScreen(), // 4  barriers[]
    LearningStyleScreen(), // 5  learning_style
    PracticeTimeScreen(), // 6  practice_time
    CommitmentScreen(), // 7  commitment_level
    ReferralSourceScreen(), // 8  referral_source (randomized)
    ImpostorPreviewScreen(), // 9  playable example
    ImpostorRulesScreen(), // 10 how to play
    ReferralInfluencerScreen(), // 11 referral_influencer
    SocialProofScreen(), // 12 testimonials, 4.9
    LoadingScreen(stepIndex: planLoadingStep), // 13 "Building your plan..."
    PlanCompleteScreen(), // 14 celebration
    RatingsScreen(), // 15 in-app rating
    PlanRevealScreen(), // 16 reflects their answers
    PaywallScreen(), // 17 HARD paywall
    SignupFormScreen(), // 18 account creation
  ];

  void _handleBack(WidgetRef ref, BuildContext context) {
    final currentStep = ref.read(onboardingProvider).currentStep;
    if (currentStep == 0) {
      context.go(AppRoutes.login);
    } else {
      ref.read(onboardingProvider.notifier).previousStep();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    final step = state.currentStep.clamp(0, _steps.length - 1);

    // When signup finishes, leave onboarding for home.
    ref.listen(onboardingProvider, (previous, next) {
      if (next.isComplete) {
        context.go(AppRoutes.home);
      }
    });

    assert(_steps.length == totalOnboardingSteps);
    final hideProgressBar = step >= paywallStepIndex;

    return OnboardingFrame(
      step: step,
      total: totalOnboardingSteps,
      showProgress: !hideProgressBar,
      onBack: () => _handleBack(ref, context),
      child: _steps[step],
    );
  }
}
