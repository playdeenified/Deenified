import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

/// "Did an influencer bring you here? Who?" — its own screen.
/// Bottom row: Skip oval (left) + Continue (right, enabled only once text
/// is typed).
class ReferralInfluencerScreen extends ConsumerStatefulWidget {
  const ReferralInfluencerScreen({super.key});

  @override
  ConsumerState<ReferralInfluencerScreen> createState() =>
      _ReferralInfluencerScreenState();
}

class _ReferralInfluencerScreenState
    extends ConsumerState<ReferralInfluencerScreen> {
  final _controller = TextEditingController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.text = ref.read(onboardingProvider).referralInfluencer ?? '';
    _hasText = _controller.text.trim().isNotEmpty;
    _controller.addListener(() {
      final has = _controller.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _advance() {
    ref.read(onboardingProvider.notifier).nextStep();
  }

  void _handleContinue() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    HapticFeedback.lightImpact();
    ref.read(onboardingProvider.notifier).setReferralInfluencer(value);
    _advance();
  }

  void _handleSkip() {
    HapticFeedback.selectionClick();
    _advance();
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      footer: Row(children: [
        Expanded(
            child: OnboardingButton('Skip',
                secondary: true, onPressed: _handleSkip)),
        const SizedBox(width: 12),
        Expanded(
            flex: 2,
            child: OnboardingButton('Continue',
                onPressed: _hasText ? _handleContinue : null)),
      ]),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const OnboardingArt(symbol: '📣'),
        const SizedBox(height: 16),
        const OnboardingTitle('Did an influencer\nbring you here?',
            label: 'Shout-out',
            detail: 'Drop their name so we can thank them. No one? Just skip.'),
        const SizedBox(height: 26),
        OnboardingCard(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
            child: TextField(
                controller: _controller,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _handleContinue(),
                style: const TextStyle(
                    color: OnboardingPalette.ink, fontWeight: FontWeight.w600),
                decoration: const InputDecoration(
                  hintText: 'Their name or @handle',
                  hintStyle: TextStyle(color: OnboardingPalette.muted),
                  prefixIcon: Icon(Icons.alternate_email_rounded,
                      color: OnboardingPalette.bronze),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ))),
      ]),
    );
  }
}
