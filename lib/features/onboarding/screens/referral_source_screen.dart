import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_question.dart';
import '../widgets/onboarding_ui.dart';

/// "Where did you hear about us?" — options are shuffled once per session so
/// users don't just tap the top one, giving us honest attribution data.
class ReferralSourceScreen extends ConsumerStatefulWidget {
  const ReferralSourceScreen({super.key});

  @override
  ConsumerState<ReferralSourceScreen> createState() =>
      _ReferralSourceScreenState();
}

class _ReferralSourceScreenState extends ConsumerState<ReferralSourceScreen> {
  // Shuffled once on first build, then stable for this user's session.
  late final List<_SourceOption> _options;

  @override
  void initState() {
    super.initState();
    _options = List<_SourceOption>.from(_allOptions)..shuffle(Random());
  }

  static const _allOptions = [
    _SourceOption('Instagram', 'instagram'),
    _SourceOption('TikTok', 'tiktok'),
    _SourceOption('Friends or Family', 'friends_family'),
    _SourceOption('YouTube', 'youtube'),
    _SourceOption('Other', 'other'),
  ];

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingProvider);
    const question = 'Where did you hear about us?';
    final options = <Widget>[
      for (final opt in _options)
        _buildOption(
          context,
          label: opt.label,
          value: opt.value,
          isSelected: state.referralSource == opt.value,
        ),
    ];
    return OnboardingQuestion(
        title: question,
        label: 'Discovery',
        grid: true,
        choices: options,
        onContinue: state.referralSource != null
            ? () => ref.read(onboardingProvider.notifier).nextStep()
            : null);
  }

  Widget _buildOption(
    BuildContext context, {
    required String label,
    required String value,
    required bool isSelected,
  }) {
    void select() =>
        ref.read(onboardingProvider.notifier).setReferralSource(value);
    final narrow = MediaQuery.sizeOf(context).width < 360;
    return Semantics(
      selected: isSelected,
      button: true,
      child: OnboardingCard(
        selected: isSelected,
        padding:
            EdgeInsets.symmetric(horizontal: narrow ? 8 : 12, vertical: 16),
        onTap: select,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox.square(
              dimension: narrow ? 30 : 36,
              child: FittedBox(child: SourceBadge(value))),
          SizedBox(width: narrow ? 7 : 10),
          Flexible(
              child: Text(label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: narrow ? 13 : 15,
                      color: OnboardingPalette.ink,
                      height: 1.2))),
        ]),
      ),
    );
  }
}

class _SourceOption {
  const _SourceOption(this.label, this.value);
  final String label;
  final String value;
}
