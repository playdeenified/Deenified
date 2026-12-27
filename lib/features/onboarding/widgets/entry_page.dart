import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/widgets/app_page.dart';
import 'onboarding_ui.dart';
import 'welcome_bear.dart';

/// Keep Hamza in place as the splash fades into the signed-out welcome screen.
class EntryPage extends StatelessWidget {
  const EntryPage({super.key, this.onStart, this.onSignIn});

  final VoidCallback? onStart;
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 680;
    final logoSize =
        (size.shortestSide * .67).clamp(154.0, compact ? 190.0 : 292.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AppPage(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: OnboardingPage(
                footer: Visibility(
                  maintainState: true,
                  maintainAnimation: true,
                  maintainSize: true,
                  visible: onStart != null,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    OnboardingButton('Get started', onPressed: onStart),
                    const SizedBox(height: 10),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.center,
                      children: [
                        const Text('Have an account?',
                            style: TextStyle(
                                color: OnboardingPalette.muted, fontSize: 15)),
                        TextButton(
                          onPressed: onSignIn,
                          style: TextButton.styleFrom(
                              foregroundColor: OnboardingPalette.bronze,
                              textStyle: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800)),
                          child: const Text('Sign in'),
                        ),
                      ],
                    ),
                  ]),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  HamzaBear(size: logoSize),
                  SizedBox(height: compact ? 16 : 26),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Deenified',
                        style:
                            Theme.of(context).textTheme.displayLarge?.copyWith(
                                  color: OnboardingPalette.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: compact ? 48 : 58,
                                  height: 1.1,
                                  letterSpacing: -2,
                                )),
                  ),
                  const SizedBox(height: 12),
                  const OnboardingBody(
                      'Read the Qur’an, test your knowledge and play Impostor with friends.'),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
