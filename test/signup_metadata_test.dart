import 'package:deenified/features/onboarding/providers/onboarding_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'friends goal keeps the original choice and a compatible profile category',
      () {
    const state = OnboardingState(
      userType: 'me',
      motivation: 'fun_with_friends',
      relationshipWithAllah: 'on_off',
      barriers: ['time'],
      learningStyle: 'both',
      practiceTime: 'evening',
      commitmentLevel: 'intense',
      referralSource: 'other',
      paywallPassed: true,
    );
    final data =
        state.signupMetadata(firstName: '  Test ', lastName: ' Reader ');
    expect(data, {
      'first_name': 'Test',
      'last_name': 'Reader',
      'user_type': 'me',
      'motivation': 'halal_fun',
      'barriers': ['time'],
      'practice_time': 'evening',
      'referral_source': 'other',
      'onboarding_answers': {
        'motivation': 'fun_with_friends',
        'relationship_with_allah': 'on_off',
        'learning_style': 'both',
        'commitment_level': 'intense',
      },
    });
    expect(state.motivation, 'fun_with_friends');
  });

  test('profile selections and referral credit survive signup unchanged', () {
    const state = OnboardingState(
      userType: 'new_muslim',
      motivation: 'closeness',
      relationshipWithAllah: 'growing',
      learningStyle: 'auditory',
      commitmentLevel: 'try_best',
      referralSource: 'instagram',
      referralInfluencer: '@sample',
    );
    final data = state.signupMetadata(firstName: 'Test', lastName: 'Reader');
    expect(data, {
      'first_name': 'Test',
      'last_name': 'Reader',
      'user_type': 'new_muslim',
      'motivation': 'closeness',
      'barriers': isEmpty,
      'relationship_with_allah': 'growing',
      'learning_style': 'auditory',
      'commitment_level': 'try_best',
      'referral_source': 'instagram',
      'referral_influencer': '@sample',
    });
  });

  test(
      'every current daily goal is retained without guessing a commitment category',
      () {
    for (final goal in ['casual', 'serious', 'intense']) {
      final data = OnboardingState(commitmentLevel: goal)
          .signupMetadata(firstName: 'Test', lastName: 'Reader');
      expect(data.containsKey('commitment_level'), isFalse);
      expect(data['onboarding_answers'], {'commitment_level': goal});
    }
  });
}
