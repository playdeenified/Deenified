import 'package:deenified/features/auth/screens/login_screen.dart';
import 'package:deenified/features/onboarding/screens/onboarding_flow_screen.dart';
import 'package:deenified/features/onboarding/screens/splash_screen.dart';
import 'package:deenified/features/onboarding/widgets/welcome_bear.dart';
import 'package:deenified/providers/auth_provider.dart';
import 'package:deenified/shared/widgets/depth_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  for (final size in [const Size(320, 568), const Size(402, 874)]) {
    testWidgets('Hamza stays visible from launch through onboarding at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
        GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
        GoRoute(
            path: '/onboarding',
            builder: (_, __) => const OnboardingFlowScreen()),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(ProviderScope(
        overrides: [isAuthenticatedProvider.overrideWith((ref) => false)],
        child: MaterialApp.router(routerConfig: router),
      ));
      void expectHamza() {
        expect(find.byType(DepthBackdrop), findsOneWidget);
        expect(find.byType(HamzaBear), findsOneWidget);
        expect(find.byIcon(Icons.auto_stories), findsNothing);
        expect(tester.takeException(), isNull);
      }

      expectHamza();
      expect(find.text('Get started').hitTestable(), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expectHamza();
      expect(find.text('Sign in').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expectHamza();
      expect(find.text('1 / 19'), findsOneWidget);
      await tester.tap(find.text('Begin my journey'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 19'), findsOneWidget);
      expect(find.text('Who are you learning for?'), findsOneWidget);
    });
  }
}
