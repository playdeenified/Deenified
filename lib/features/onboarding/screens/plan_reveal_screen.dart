import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

/// "Your Deenified plan is ready" — reflects the user's onboarding answers
/// back to them so the plan feels personal before the paywall.
class PlanRevealScreen extends ConsumerWidget {
  const PlanRevealScreen({super.key});

  static const _goalLabels = {
    'closeness': 'Grow closer to Allah',
    'consistency': 'Be consistent with your Deen',
    'confidence': 'Build confidence in prayer',
    'halal_fun': 'Halal fun & learning',
    'fun_with_friends': 'Have halal fun with friends',
  };

  static const _styleLabels = {
    'visual': 'Visual — quizzes & reading',
    'auditory': 'Auditory — listening & recitation',
    'both': 'A mix of everything',
  };

  static const _timeLabels = {
    'morning': 'Mornings',
    'afternoon': 'Afternoons',
    'evening': 'Evenings',
    'late_night': 'Late nights',
  };

  static const _commitLabels = {
    'casual': '5 min / day',
    'serious': '10 min / day',
    'intense': '15 min / day',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(onboardingProvider);

    final rows = <(IconData, String, String)>[
      (
        Icons.flag_rounded,
        'Your goal',
        _goalLabels[s.motivation] ?? 'Reconnect with the Qur\'an',
      ),
      (
        Icons.school_rounded,
        'Learning style',
        _styleLabels[s.learningStyle] ?? 'A mix of everything',
      ),
      (
        Icons.schedule_rounded,
        'Best time',
        _timeLabels[s.practiceTime] ?? 'Anytime that works',
      ),
      (
        Icons.bolt_rounded,
        'Daily commitment',
        _commitLabels[s.commitmentLevel] ?? '5 min / day',
      ),
    ];

    return OnboardingPage(
      footer: OnboardingButton('Unlock my plan',
          onPressed: () => ref.read(onboardingProvider.notifier).nextStep()),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const OnboardingTitle('Your Deenified plan\nis ready',
            detail: 'Built around your answers.'),
        const SizedBox(height: 26),
        OnboardingCard(
            child: Column(children: [
          for (final (icon, title, description) in rows) ...[
            if (title != rows.first.$2)
              const Divider(height: 30, color: Color(0xFFE8EDF5)),
            Row(children: [
              CircleAvatar(
                  radius: 22,
                  backgroundColor: OnboardingPalette.tint,
                  child: Icon(icon, color: OnboardingPalette.bronze, size: 22)),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(title,
                        style: const TextStyle(
                            color: OnboardingPalette.muted,
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(description,
                        style: const TextStyle(
                            color: OnboardingPalette.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            height: 1.25)),
                  ])),
            ]),
          ],
        ])),
      ]),
    );
  }
}
