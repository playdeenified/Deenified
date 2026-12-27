import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'onboarding_provider.g.dart';

/// Onboarding state class
class OnboardingState {
  final int currentStep;
  final String? userType;
  final String? motivation;
  final List<String> barriers;
  final String? relationshipWithAllah;
  final String? learningStyle;
  final String? practiceTime;
  final String? commitmentLevel;
  final String? referralSource;
  final String? referralInfluencer;
  final bool paywallPassed;
  final bool isComplete;

  const OnboardingState({
    this.currentStep = 0,
    this.userType,
    this.motivation,
    this.barriers = const [],
    this.relationshipWithAllah,
    this.learningStyle,
    this.practiceTime,
    this.commitmentLevel,
    this.referralSource,
    this.referralInfluencer,
    this.paywallPassed = false,
    this.isComplete = false,
  });

  /// The profile trigger reads top-level keys and checks their allowed values.
  /// Keep answers without a matching profile category in auth metadata instead
  /// of changing their meaning or failing the entire signup.
  Map<String, dynamic> signupMetadata({
    required String firstName,
    required String lastName,
  }) {
    final data = <String, dynamic>{
      'first_name': firstName.trim(),
      'last_name': lastName.trim(),
      'barriers': barriers,
      if (practiceTime != null) 'practice_time': practiceTime,
      if (referralSource != null) 'referral_source': referralSource,
      if (referralInfluencer != null) 'referral_influencer': referralInfluencer,
    };
    final extra = <String, String>{};
    void profileChoice(String key, String? answer, Set<String> allowed) {
      if (answer == null) return;
      if (allowed.contains(answer)) {
        data[key] = answer;
      } else {
        extra[key] = answer;
      }
    }

    profileChoice(
        'user_type', userType, const {'me', 'child', 'family', 'new_muslim'});
    profileChoice('motivation', motivation,
        const {'closeness', 'consistency', 'confidence', 'halal_fun'});
    if (motivation == 'fun_with_friends') data['motivation'] = 'halal_fun';
    profileChoice('relationship_with_allah', relationshipWithAllah,
        const {'distant', 'stagnant', 'growing', 'strong'});
    profileChoice('learning_style', learningStyle,
        const {'visual', 'auditory', 'kinesthetic'});
    profileChoice(
        'commitment_level', commitmentLevel, const {'no_excuses', 'try_best'});
    if (extra.isNotEmpty) data['onboarding_answers'] = extra;
    return data;
  }

  OnboardingState copyWith({
    int? currentStep,
    String? userType,
    String? motivation,
    List<String>? barriers,
    String? relationshipWithAllah,
    String? learningStyle,
    String? practiceTime,
    String? commitmentLevel,
    String? referralSource,
    String? referralInfluencer,
    bool? paywallPassed,
    bool? isComplete,
  }) {
    return OnboardingState(
      currentStep: currentStep ?? this.currentStep,
      userType: userType ?? this.userType,
      motivation: motivation ?? this.motivation,
      barriers: barriers ?? this.barriers,
      relationshipWithAllah:
          relationshipWithAllah ?? this.relationshipWithAllah,
      learningStyle: learningStyle ?? this.learningStyle,
      practiceTime: practiceTime ?? this.practiceTime,
      commitmentLevel: commitmentLevel ?? this.commitmentLevel,
      referralSource: referralSource ?? this.referralSource,
      referralInfluencer: referralInfluencer ?? this.referralInfluencer,
      paywallPassed: paywallPassed ?? this.paywallPassed,
      isComplete: isComplete ?? this.isComplete,
    );
  }
}

const int impostorDemoStep = 9;
const int impostorRulesStep = impostorDemoStep + 1;
const int planLoadingStep = 13;

/// The last two screens are always the paywall and account creation.
const int totalOnboardingSteps = 19;
const int paywallStepIndex = totalOnboardingSteps - 2;

/// Onboarding provider to manage onboarding flow state
@riverpod
class Onboarding extends _$Onboarding {
  @override
  OnboardingState build() {
    return const OnboardingState();
  }

  /// Go to next step.
  /// HARD GATE: cannot advance past the paywall without a verified
  /// purchase/restore. This single gate is what makes the paywall
  /// unskippable — even a double-tap lands on the paywall and stops there.
  void nextStep({int? fromStep}) {
    // A control on the outgoing animated page may still have an active touch.
    if (fromStep != null && state.currentStep != fromStep) return;
    if (state.currentStep == paywallStepIndex && !state.paywallPassed) {
      return;
    }
    if (state.currentStep < totalOnboardingSteps - 1) {
      state = state.copyWith(currentStep: state.currentStep + 1);
    }
  }

  /// Called by the paywall ONLY after a verified purchase/restore.
  /// Unlocks the gate so the user can proceed to account creation.
  void markPaywallPassed() {
    state = state.copyWith(paywallPassed: true);
  }

  /// Go to previous step
  void previousStep() {
    if (state.currentStep > 0) {
      state = state.copyWith(currentStep: state.currentStep - 1);
    }
  }

  /// Go to specific step
  void goToStep(int step) {
    if (step >= 0 && step < totalOnboardingSteps) {
      state = state.copyWith(currentStep: step);
    }
  }

  /// Set user type (me/child/family/new muslim)
  void setUserType(String type) {
    state = state.copyWith(userType: type);
  }

  /// Set motivation
  void setMotivation(String motivation) {
    state = state.copyWith(motivation: motivation);
  }

  /// Toggle barrier selection
  void toggleBarrier(String barrier) {
    final barriers = List<String>.from(state.barriers);
    if (barriers.contains(barrier)) {
      barriers.remove(barrier);
    } else {
      barriers.add(barrier);
    }
    state = state.copyWith(barriers: barriers);
  }

  /// Set relationship with Allah
  void setRelationshipWithAllah(String relationship) {
    state = state.copyWith(relationshipWithAllah: relationship);
  }

  /// Set learning style
  void setLearningStyle(String style) {
    state = state.copyWith(learningStyle: style);
  }

  /// Set preferred time of day for practice
  void setPracticeTime(String time) {
    state = state.copyWith(practiceTime: time);
  }

  /// Set commitment level
  void setCommitmentLevel(String level) {
    state = state.copyWith(commitmentLevel: level);
  }

  /// Set referral source (where they heard about us)
  void setReferralSource(String source) {
    state = state.copyWith(referralSource: source);
  }

  /// Set referral influencer name (free text)
  void setReferralInfluencer(String name) {
    state = state.copyWith(referralInfluencer: name);
  }

  /// Complete onboarding
  void completeOnboarding() {
    state = state.copyWith(isComplete: true);
  }

  /// Reset onboarding
  void reset() {
    state = const OnboardingState();
  }
}

/// Progress percentage for onboarding
@riverpod
double onboardingProgress(OnboardingProgressRef ref) {
  final state = ref.watch(onboardingProvider);
  return (state.currentStep + 1) / totalOnboardingSteps;
}
