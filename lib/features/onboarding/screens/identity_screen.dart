import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_question.dart';
import '../widgets/onboarding_ui.dart';

class IdentityScreen extends ConsumerWidget {
  const IdentityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    const question = 'Who are you learning for?';
    final options = <Widget>[
      _buildOption(
        ref,
        label: 'Myself',
        value: 'me',
        isSelected: state.userType == 'me',
      ),
      _buildOption(
        ref,
        label: 'My Child',
        value: 'child',
        isSelected: state.userType == 'child',
      ),
      _buildOption(
        ref,
        label: 'My Family',
        value: 'family',
        isSelected: state.userType == 'family',
      ),
      _buildOption(
        ref,
        label: 'I\'m a New Muslim',
        value: 'new_muslim',
        isSelected: state.userType == 'new_muslim',
      ),
    ];
    return OnboardingQuestion(
        title: question,
        label: 'About you',
        grid: true,
        choices: options,
        onContinue: state.userType != null
            ? () => ref.read(onboardingProvider.notifier).nextStep()
            : null);
  }

  Widget _buildOption(
    WidgetRef ref, {
    required String label,
    required String value,
    required bool isSelected,
  }) {
    void select() => ref.read(onboardingProvider.notifier).setUserType(value);
    return OnboardingChoice(
        label: label,
        selected: isSelected,
        onTap: select,
        tile: true,
        badge: OnboardingBadge(switch (value) {
          'me' => '🙋',
          'child' => '🧒',
          'family' => '🏡',
          'new_muslim' => '🌱',
          _ => '📖'
        }));
  }
}
