import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_question.dart';
import '../widgets/onboarding_ui.dart';

class FrictionScreen extends ConsumerWidget {
  const FrictionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    const question = 'What stops you from practicing?';
    final options = <Widget>[
      _buildOption(
        ref,
        label: 'Hard to translate Arabic',
        value: 'translation',
        isSelected: state.barriers.contains('translation'),
      ),
      _buildOption(
        ref,
        label: 'Can\'t stay consistent',
        value: 'consistency',
        isSelected: state.barriers.contains('consistency'),
      ),
      _buildOption(
        ref,
        label: 'Too busy / No time',
        value: 'time',
        isSelected: state.barriers.contains('time'),
      ),
      _buildOption(
        ref,
        label: 'Resources are boring',
        value: 'boring',
        isSelected: state.barriers.contains('boring'),
      ),
    ];
    return OnboardingQuestion(
        title: question,
        label: 'Your challenges',
        detail: 'Select all that apply',
        grid: true,
        choices: options,
        onContinue: state.barriers.isNotEmpty
            ? () => ref.read(onboardingProvider.notifier).nextStep()
            : null);
  }

  Widget _buildOption(
    WidgetRef ref, {
    required String label,
    required String value,
    required bool isSelected,
  }) {
    void select() => ref.read(onboardingProvider.notifier).toggleBarrier(value);
    return OnboardingChoice(
        label: label,
        selected: isSelected,
        onTap: select,
        tile: true,
        multiple: true,
        badge: OnboardingBadge(switch (value) {
          'translation' => '📖',
          'consistency' => '🗓️',
          'time' => '⏰',
          'boring' => '🥱',
          _ => '📖'
        }));
  }
}
