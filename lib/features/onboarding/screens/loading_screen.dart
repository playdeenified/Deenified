import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

/// Smooth, continuous loading screen used between onboarding phases.
///
/// IMPORTANT: a PageView constructs this screen *before* the user reaches it,
/// so the progress run + auto-advance must only fire once it's the ACTIVE
/// step. [stepIndex] is this screen's position; we compare against
/// currentStep and only start when they match (prevents the double-advance
/// "skip to auth" glitch).
class LoadingScreen extends ConsumerStatefulWidget {
  const LoadingScreen({super.key, required this.stepIndex});

  final int stepIndex;

  @override
  ConsumerState<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends ConsumerState<LoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressController;
  bool _advanced = false;
  bool _started = false;

  final List<String> _messages = [
    'Building your plan...',
    'Analyzing your learning style...',
    'Selecting your starting Surahs...',
    'Preparing your recitations...',
    'Personalizing your daily goals...',
    'Almost ready...',
  ];

  @override
  void initState() {
    super.initState();

    // Built but NOT started — _startIfActive() kicks it off when visible.
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..addListener(_handleTick);
  }

  void _startIfActive() {
    if (_started) return;
    if (ref.read(onboardingProvider).currentStep == widget.stepIndex) {
      _started = true;
      _progressController.forward();
    }
  }

  void _handleTick() {
    if (!_advanced && _progressController.value >= 1.0) {
      _advanced = true;
      // Advance only if we're still the active page.
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted &&
            ref.read(onboardingProvider).currentStep == widget.stepIndex) {
          ref.read(onboardingProvider.notifier).nextStep();
        }
      });
    }
  }

  @override
  void dispose() {
    _progressController
      ..removeListener(_handleTick)
      ..dispose();
    super.dispose();
  }

  int _messageIndex(double progress) {
    final i = (progress * _messages.length).floor();
    return i.clamp(0, _messages.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    // Re-runs whenever currentStep changes; starts the run when we land here.
    ref.watch(onboardingProvider.select((s) => s.currentStep));
    _startIfActive();

    return AnimatedBuilder(
      animation: _progressController,
      builder: (context, _) {
        final progress = Curves.easeInOutCubic.transform(
          _progressController.value,
        );
        final messageIndex = _messageIndex(progress);
        final percent = (progress * 100).round();

        return OnboardingPage(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(alignment: Alignment.center, children: [
            SizedBox.square(
                dimension: 110,
                child: CircularProgressIndicator(
                    value: progress,
                    strokeCap: StrokeCap.round,
                    strokeWidth: 9,
                    backgroundColor: Colors.white,
                    color: OnboardingPalette.honey)),
            Text('$percent%',
                style: const TextStyle(
                    color: OnboardingPalette.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 25)),
          ]),
          const SizedBox(height: 26),
          OnboardingTitle(_messages.first),
          const SizedBox(height: 26),
          OnboardingCard(
              child: Column(children: [
            for (var i = 1; i < _messages.length; i++)
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    Icon(
                        i <= messageIndex
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: i <= messageIndex
                            ? OnboardingPalette.blue
                            : const Color(0xFFCAD2E5)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(_messages[i],
                            style: TextStyle(
                                fontWeight: i <= messageIndex
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: i <= messageIndex
                                    ? OnboardingPalette.ink
                                    : OnboardingPalette.muted,
                                fontSize: 15))),
                  ])),
          ])),
        ]));
      },
    );
  }
}
