import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_question.dart';
import '../widgets/onboarding_ui.dart';

class PracticeTimeScreen extends ConsumerWidget {
  const PracticeTimeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    const question = 'When do you want to practice?';
    final options = <Widget>[
      _buildOption(
        ref,
        label: 'Morning',
        subLabel: 'Start the day with Fajr energy',
        value: 'morning',
        isSelected: state.practiceTime == 'morning',
      ),
      _buildOption(
        ref,
        label: 'Afternoon',
        subLabel: 'A midday spiritual reset',
        value: 'afternoon',
        isSelected: state.practiceTime == 'afternoon',
      ),
      _buildOption(
        ref,
        label: 'Evening',
        subLabel: 'Wind down with the Qur\'an',
        value: 'evening',
        isSelected: state.practiceTime == 'evening',
      ),
      _buildOption(
        ref,
        label: 'Late Night',
        subLabel: 'Quiet hours of reflection',
        value: 'late_night',
        isSelected: state.practiceTime == 'late_night',
      ),
    ];
    return OnboardingQuestion(
        title: question,
        label: 'Your routine',
        choices: options,
        onContinue: state.practiceTime != null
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
        ref.read(onboardingProvider.notifier).setPracticeTime(value);
    return OnboardingChoice(
        label: label,
        selected: isSelected,
        onTap: select,
        detail: subLabel,
        badge: OnboardingBadge(switch (value) {
          'morning' => '🌅',
          'afternoon' => '☀️',
          'evening' => '🌇',
          'late_night' => '🌙',
          _ => '📖'
        }));
  }
}
