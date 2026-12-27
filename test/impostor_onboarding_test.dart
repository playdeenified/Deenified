import 'package:deenified/features/onboarding/providers/onboarding_provider.dart';
import 'package:deenified/features/onboarding/screens/impostor_preview_screen.dart';
import 'package:deenified/features/onboarding/screens/impostor_rules_screen.dart';
import 'package:deenified/features/onboarding/screens/onboarding_flow_screen.dart';
import 'package:deenified/features/onboarding/screens/referral_influencer_screen.dart';
import 'package:deenified/features/onboarding/screens/referral_source_screen.dart';
import 'package:deenified/features/onboarding/screens/signup_form_screen.dart';
import 'package:deenified/features/onboarding/widgets/glass_mosque.dart';
import 'package:deenified/features/onboarding/widgets/onboarding_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('opening page starts the questionnaire and restores on Back',
      (tester) async {
    await _open(tester, width: 430, height: 932);
    expect(find.text('Your Deen.\nSimplified.'), findsOneWidget);
    expect(find.byType(GlassMosque), findsNothing);
    expect(find.text('Assalamu alaikum!'), findsOneWidget);
    expect(
        tester
            .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .value,
        1 / 19);
    await _tap(tester, 'BEGIN MY JOURNEY');
    expect(find.text('Who are you learning for?'), findsOneWidget);
    expect(find.byType(GlassMosque), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Begin my journey'), findsOneWidget);
  });

  testWidgets('demo leads to rules and then influencer', (tester) async {
    final flow = await _open(tester);
    flow.goToStep(8);
    await tester.pumpAndSettle();
    expect(find.byType(ReferralSourceScreen), findsOneWidget);
    await _tap(tester, 'TikTok');
    await _tap(tester, 'CONTINUE');
    expect(find.byType(ImpostorPreviewScreen), findsOneWidget);
    expect(
        tester
            .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .value,
        10 / 19);
    expect(find.textContaining('Swipe up on a card'), findsNothing);
    expect(find.text('Who’s the Impostor?'), findsOneWidget);
    expect(find.textContaining('Two players get'), findsNothing);
    for (final player in [1, 2, 3]) {
      final card = find.byKey(ValueKey('preview-$player'));
      final gesture = await tester.startGesture(tester.getCenter(card));
      await tester.pump(const Duration(milliseconds: 750));
      _expectHidden();
      await gesture.moveBy(const Offset(0, -48));
      await tester.pump();
      final cover = find.descendant(
          of: card, matching: find.byKey(const ValueKey('sliding-cover')));
      final answer = find.text(player == 3 ? 'IMPOSTOR' : 'Kaaba');
      final peek = tester.getRect(answer);
      expect(tester.getBottomLeft(cover).dy,
          closeTo(tester.getBottomLeft(card).dy - 48, .01));
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      expect(tester.getRect(answer), peek);
      expect(peek.top, greaterThan(tester.getBottomLeft(cover).dy));
      expect(find.text('Kaaba'), player == 3 ? findsNothing : findsOneWidget);
      expect(
          find.text('IMPOSTOR'), player == 3 ? findsOneWidget : findsNothing);
      expect(
          find.text('Direction'), player == 3 ? findsOneWidget : findsNothing);
      await gesture.up();
      await tester.pump();
      _expectHidden();
      await tester.pumpAndSettle();
    }
    await _tap(tester, 'CONTINUE');
    expect(find.byType(ImpostorRulesScreen), findsOneWidget);
    expect(find.textContaining('Two players get'), findsOneWidget);
    expect(find.textContaining('The Impostor gets'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    _expectHidden();
    await _tap(tester, 'CONTINUE');
    await _tap(tester, 'Sounds fun!');
    expect(find.byType(ReferralInfluencerScreen), findsOneWidget);
  });

  testWidgets('Sounds fun advances once with a single tap', (tester) async {
    final flow = await _open(tester);
    flow.goToStep(impostorRulesStep);
    await tester.pumpAndSettle();
    expect(find.text('Hold to continue'), findsNothing);
    final button =
        tester.widget<OnboardingButton>(find.byType(OnboardingButton));
    await tester.tap(find.text('Sounds fun!'));
    // The outgoing page can receive a second tap during the transition.
    button.onPressed!();
    await tester.pumpAndSettle();
    expect(find.byType(ReferralInfluencerScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(ImpostorRulesScreen), findsOneWidget);
    await _tap(tester, 'Sounds fun!');
    expect(find.byType(ReferralInfluencerScreen), findsOneWidget);
  });

  testWidgets('preview hides on interruption and works on a small screen',
      (tester) async {
    final flow = await _open(tester, width: 320, height: 568);
    flow.goToStep(9);
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('preview-3'));
    await tester.ensureVisible(card);
    final gesture = await tester.startGesture(tester.getCenter(card));
    await tester.pump(const Duration(milliseconds: 750));
    _expectHidden();
    await gesture.moveBy(const Offset(0, -48));
    await tester.pump();
    expect(find.text('Direction'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    _expectHidden();
    await gesture.cancel();
    await _tap(tester, 'CONTINUE');
    await _tap(tester, 'Sounds fun!');
    expect(find.byType(ReferralInfluencerScreen), findsOneWidget);
  });

  testWidgets(
      'hero, friends goal, personalized plan and subscription benefit agree',
      (tester) async {
    final flow = await _open(tester);
    expect(find.textContaining('Islamic party games like Impostor'),
        findsOneWidget);
    flow.goToStep(2);
    await tester.pumpAndSettle();
    const goal = 'Have halal fun with friends';
    await _tap(tester, goal);
    await _tap(tester, 'CONTINUE');
    expect(find.text(goal), findsNothing);
    flow.goToStep(16);
    await tester.pumpAndSettle();
    expect(find.text(goal), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    const purchases = MethodChannel('purchases_flutter');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(purchases, (call) async {
      expect(call.method, 'getOfferings');
      return {'all': {}, 'current': null};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(purchases, null));
    await _tap(tester, 'UNLOCK MY PLAN');
    expect(find.text('Unlimited Impostor Games'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    flow.nextStep();
    await tester.pumpAndSettle();
    expect(find.byType(SignupFormScreen), findsNothing);
    expect(find.text('Unlock Full Access'), findsOneWidget);
    flow.markPaywallPassed();
    flow.nextStep();
    await tester.pumpAndSettle();
    expect(find.byType(SignupFormScreen), findsOneWidget);
  });

  testWidgets('the shifted plan loading step still advances exactly once',
      (tester) async {
    final flow = await _open(tester);
    flow.goToStep(13);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Building your plan...'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Plan complete!'), findsOneWidget);
  });
  testWidgets(
      'compact questionnaire retains selections and the referral field stays focused',
      (tester) async {
    await _open(tester, width: 320, height: 568);
    final container = ProviderScope.containerOf(
        tester.element(find.byType(OnboardingFlowScreen)),
        listen: false);
    await _tap(tester, 'Begin my journey');
    const answers = [
      ('Who are you learning for?', 'My Family'),
      ('What is your main goal?', 'Grow closer to Allah'),
      ("How would you describe your relationship with the Qur'an?", 'Growing'),
      ('What stops you from practicing?', 'Too busy / No time'),
      ('How do you learn best?', 'Both'),
      ('When do you want to practice?', 'Morning'),
      ('How much time daily?', '10 minutes'),
      ('Where did you hear about us?', 'Instagram'),
    ];
    for (final (question, answer) in answers) {
      expect(find.text(question), findsOneWidget);
      expect(
          tester
              .widget<OnboardingButton>(find.byType(OnboardingButton))
              .onPressed,
          isNull);
      await _tap(tester, answer);
      if (answer == 'Too busy / No time') {
        await _tap(tester, 'Resources are boring');
      }
      await _tap(tester, 'Continue');
    }
    final state = container.read(onboardingProvider);
    expect(state.userType, 'family');
    expect(state.motivation, 'closeness');
    expect(state.relationshipWithAllah, 'growing');
    expect(state.barriers, containsAll(['time', 'boring']));
    expect(state.learningStyle, 'both');
    expect(state.practiceTime, 'morning');
    expect(state.commitmentLevel, 'serious');
    expect(state.referralSource, 'instagram');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<OnboardingButton>(find.byType(OnboardingButton))
            .onPressed,
        isNotNull);
    await _tap(tester, 'Continue');
    await _tap(tester, 'Continue');
    await _tap(tester, 'Sounds fun!');
    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    await tester.showKeyboard(field);
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = const FakeViewPadding(bottom: 248);
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue);
    await tester.enterText(field, '@sample');
    await _tap(tester, 'Continue');
    expect(container.read(onboardingProvider).referralInfluencer, '@sample');
    expect(container.read(onboardingProvider).currentStep, 12);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await _tap(tester, 'Join the community');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Plan complete!'), findsOneWidget);
    await _tap(tester, 'Continue');
    await _tap(tester, 'Maybe later');
    expect(find.text('Your Deenified plan\nis ready'), findsOneWidget);

    const billing = MethodChannel('purchases_flutter');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(billing, (call) async {
      expect(call.method, 'getOfferings');
      return {'all': {}, 'current': null};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(billing, null));
    await _tap(tester, 'Unlock my plan');
    expect(find.text('Unlock Full Access'), findsOneWidget);
    final flow = container.read(onboardingProvider.notifier);
    flow.nextStep();
    await tester.pumpAndSettle();
    expect(find.byType(SignupFormScreen), findsNothing);
    flow.markPaywallPassed();
    flow.nextStep();
    await tester.pumpAndSettle();
    expect(find.byType(SignupFormScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _expectHidden() {
  expect(find.byType(ImpostorPreviewScreen), findsOneWidget);
  expect(find.text('Kaaba'), findsNothing);
  expect(find.text('IMPOSTOR'), findsNothing);
  expect(find.text('Direction'), findsNothing);
}

Future<Onboarding> _open(WidgetTester tester,
    {double width = 390, double height = 844}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OnboardingFlowScreen())));
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(
          tester.element(find.byType(OnboardingFlowScreen)),
          listen: false)
      .read(onboardingProvider.notifier);
}

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.textContaining(
      RegExp('^${RegExp.escape(text)}\$', caseSensitive: false));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}
