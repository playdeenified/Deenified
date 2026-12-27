import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_question.dart';

class RelationshipScreen extends ConsumerWidget {
  const RelationshipScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    const question =
        'How would you describe your relationship with the Qur\'an?';
    final options = <Widget>[
      _buildOption(
        ref,
        label: 'Distant',
        subLabel: 'I rarely read or understand it.',
        value: 'distant',
        isSelected: state.relationshipWithAllah == 'distant',
      ),
      _buildOption(
        ref,
        label: 'On and Off',
        subLabel: 'I try, but struggle to be consistent.',
        value: 'on_off',
        isSelected: state.relationshipWithAllah == 'on_off',
      ),
      _buildOption(
        ref,
        label: 'Growing',
        subLabel: 'I read regularly but want to go deeper.',
        value: 'growing',
        isSelected: state.relationshipWithAllah == 'growing',
      ),
      _buildOption(
        ref,
        label: 'Strong',
        subLabel: 'It is part of my daily life.',
        value: 'strong',
        isSelected: state.relationshipWithAllah == 'strong',
      ),
    ];
    return OnboardingQuestion(
        title: question,
        label: 'Your connection',
        choices: options,
        onContinue: state.relationshipWithAllah != null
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
        ref.read(onboardingProvider.notifier).setRelationshipWithAllah(value);
    return OnboardingChoice(
        label: label,
        selected: isSelected,
        onTap: select,
        detail: subLabel,
        badge: FamiliarityBadge(switch (value) {
          'distant' => 1,
          'on_off' => 2,
          'growing' => 3,
          'strong' => 4,
          _ => 1
        }));
  }
}
