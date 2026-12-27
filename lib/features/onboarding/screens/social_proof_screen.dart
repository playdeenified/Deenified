import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

class SocialProofScreen extends ConsumerWidget {
  const SocialProofScreen({super.key});

  static const _testimonials = [
    _Testimonial(
      name: 'Fatima A.',
      quote:
          'Deenified has changed how I approach the Qur\'an. It isn\'t just study; it\'s an experience.',
      stars: 5,
      color: Color(0xFF6C63FF),
    ),
    _Testimonial(
      name: 'Aisha M.',
      quote:
          'I\'m a busy medical student. 5 minutes a day keeps me connected to my Deen.',
      stars: 5,
      color: Color(0xFFFF6B6B),
    ),
    _Testimonial(
      name: 'Yusuf R.',
      quote:
          'The gamified trivia is addictive in the best way. I\'ve memorized more Surahs in 2 months than in 2 years.',
      stars: 5,
      color: Color(0xFFFFD93D),
    ),
    _Testimonial(
      name: 'Khadijah S.',
      quote:
          'As a revert, this app makes Islam feel approachable and beautiful. Jazakallahu Khair.',
      stars: 5,
      color: Color(0xFFFF9A8B),
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OnboardingPage(
      footer: OnboardingButton('Join the community',
          onPressed: () => ref.read(onboardingProvider.notifier).nextStep()),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const OnboardingTitle('Join Thousands Already Learning',
            detail: 'Here\'s what our community says'),
        const SizedBox(height: 20),
        const OnboardingStars(),
        const SizedBox(height: 6),
        const Text('4.9 average',
            style: TextStyle(
                color: OnboardingPalette.ink,
                fontWeight: FontWeight.w800,
                fontSize: 18)),
        for (final entry in _testimonials) ...[
          const SizedBox(height: 14),
          OnboardingCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  CircleAvatar(
                      radius: 17,
                      backgroundColor: entry.color.withValues(alpha: .16),
                      child: Text(entry.name[0],
                          style: const TextStyle(
                              color: OnboardingPalette.ink,
                              fontWeight: FontWeight.w800))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(entry.name,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: OnboardingPalette.ink))),
                  OnboardingStars(count: entry.stars, size: 16),
                ]),
                const SizedBox(height: 10),
                Text(entry.quote,
                    style: const TextStyle(
                        color: OnboardingPalette.muted,
                        fontSize: 15,
                        height: 1.32)),
              ])),
        ],
      ]),
    );
  }
}

class _Testimonial {
  final String name;
  final String quote;
  final int stars;
  final Color color;

  const _Testimonial({
    required this.name,
    required this.quote,
    required this.stars,
    required this.color,
  });
}
