import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_question.dart';
import '../widgets/onboarding_ui.dart';

class CommitmentScreen extends ConsumerWidget {
  const CommitmentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    const question = 'How much time daily?';
    final options = <Widget>[
      _buildOption(
        ref,
        label: '5 minutes',
        subLabel: 'Casual & easy (Recommended)',
        value: 'casual',
        isSelected: state.commitmentLevel == 'casual',
      ),
      _buildOption(
        ref,
        label: '10 minutes',
        subLabel: 'Serious learner',
        value: 'serious',
        isSelected: state.commitmentLevel == 'serious',
      ),
      _buildOption(
        ref,
        label: '15 minutes',
        subLabel: 'Intense dedication',
        value: 'intense',
        isSelected: state.commitmentLevel == 'intense',
      ),
    ];
    return OnboardingQuestion(
        title: question,
        label: 'Daily goal',
        choices: options,
        onContinue: state.commitmentLevel != null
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
        ref.read(onboardingProvider.notifier).setCommitmentLevel(value);
    return OnboardingChoice(
        label: label,
        selected: isSelected,
        onTap: select,
        detail: subLabel,
        badge: OnboardingBadge(switch (value) {
          'casual' => '🌱',
          'serious' => '🌿',
          'intense' => '🌳',
          _ => '📖'
        }));
  }
}
