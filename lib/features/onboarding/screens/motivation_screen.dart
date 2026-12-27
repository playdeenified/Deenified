import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_question.dart';
import '../widgets/onboarding_ui.dart';

class MotivationScreen extends ConsumerWidget {
  const MotivationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    const question = 'What is your main goal?';
    final options = <Widget>[
      _buildOption(
        ref,
        label: 'Grow closer to Allah',
        value: 'closeness',
        isSelected: state.motivation == 'closeness',
      ),
      _buildOption(
        ref,
        label: 'Be consistent with Deen',
        value: 'consistency',
        isSelected: state.motivation == 'consistency',
      ),
      _buildOption(
        ref,
        label: 'Build confidence in prayer',
        value: 'confidence',
        isSelected: state.motivation == 'confidence',
      ),
      _buildOption(
        ref,
        label: 'Halal fun & learning',
        value: 'halal_fun',
        isSelected: state.motivation == 'halal_fun',
      ),
      _buildOption(
        ref,
        label: 'Have halal fun with friends',
        value: 'fun_with_friends',
        isSelected: state.motivation == 'fun_with_friends',
      ),
    ];
    return OnboardingQuestion(
        title: question,
        label: 'Your goal',
        choices: options,
        onContinue: state.motivation != null
            ? () => ref.read(onboardingProvider.notifier).nextStep()
            : null);
  }

  Widget _buildOption(
    WidgetRef ref, {
    required String label,
    required String value,
    required bool isSelected,
  }) {
    void select() => ref.read(onboardingProvider.notifier).setMotivation(value);
    return OnboardingChoice(
        label: label,
        selected: isSelected,
        onTap: select,
        badge: OnboardingBadge(switch (value) {
          'closeness' => '🤲',
          'consistency' => '📅',
          'confidence' => '📿',
          'halal_fun' => '🧩',
          'fun_with_friends' => '🎮',
          _ => '📖'
        }));
  }
}
