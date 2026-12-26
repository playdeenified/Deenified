import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_question.dart';
import '../widgets/onboarding_ui.dart';

class LearningStyleScreen extends ConsumerWidget {
  const LearningStyleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    const question = 'How do you learn best?';
    final options = <Widget>[
      _buildOption(
        ref,
        label: 'Visual',
        subLabel: 'Quizzes, text, and images',
        value: 'visual',
        isSelected: state.learningStyle == 'visual',
      ),
      _buildOption(
        ref,
        label: 'Auditory',
        subLabel: 'Listening to recitations',
        value: 'auditory',
        isSelected: state.learningStyle == 'auditory',
      ),
      _buildOption(
        ref,
        label: 'Both',
        subLabel: 'I like a mix of everything',
        value: 'both',
        isSelected: state.learningStyle == 'both',
      ),
    ];
    return OnboardingQuestion(
        title: question,
        label: 'Learning style',
        choices: options,
        onContinue: state.learningStyle != null
            ? () => ref.read(onboardingProvider.notifier).nextStep()
            : null);
  }

  Widget _buildOption(
    WidgetRef ref, {
    required String label,
    required String subLabel,
    required String value,
    required bool isSelected,
  }) {
    void select() =>
        ref.read(onboardingProvider.notifier).setLearningStyle(value);
    return OnboardingChoice(
        label: label,
        selected: isSelected,
        onTap: select,
        detail: subLabel,
        badge: OnboardingBadge(switch (value) {
          'visual' => '👀',
          'auditory' => '🎧',
          'both' => '🎨',
          _ => '📖'
        }));
  }
}
