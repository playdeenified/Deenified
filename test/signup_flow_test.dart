import 'dart:convert';

import 'package:deenified/features/onboarding/providers/onboarding_provider.dart';
import 'package:deenified/features/onboarding/screens/onboarding_flow_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final requests = <Map<String, dynamic>>[];
  late http.Response response;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://signup.invalid',
      anonKey: 'local-test',
      debug: false,
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: false,
        detectSessionInUri: false,
        authFlowType: AuthFlowType.implicit,
        localStorage: EmptyLocalStorage(),
      ),
      httpClient: MockClient((req) async {
        expect(req.url.path, '/auth/v1/signup');
        requests.add(jsonDecode(req.body)['data'] as Map<String, dynamic>);
        return response;
      }),
    );
  });
  tearDownAll(() => Supabase.instance.dispose());

  Future<void> submit(WidgetTester tester) async {
    const billing = MethodChannel('purchases_flutter');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        billing, (call) async => throw PlatformException(code: 'unavailable'));
    requests.clear();
    final router = GoRouter(initialLocation: '/onboarding', routes: [
      GoRoute(
          path: '/onboarding',
          builder: (_, __) => const OnboardingFlowScreen()),
      GoRoute(
          path: '/login',
          builder: (_, __) => const Scaffold(body: Text('Sign in screen'))),
      GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(body: Text('Home screen'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)));
    final flow = ProviderScope.containerOf(
            tester.element(find.byType(OnboardingFlowScreen)),
            listen: false)
        .read(onboardingProvider.notifier);
    flow.setMotivation('fun_with_friends');
    flow.setLearningStyle('both');
    flow.setCommitmentLevel('intense');
    flow.markPaywallPassed();
    flow.goToStep(paywallStepIndex + 1);
    await tester.pumpAndSettle();
    expect(find.text('Preview Home on Simulator'), findsNothing);
    final fields = find.byType(TextFormField);
    for (final (i, value) in [
      'Test',
      'Reader',
      'reader@example.invalid',
      'sample-password'
    ].indexed) {
      await tester.enterText(fields.at(i), value);
    }
    await tester.tap(find.text('Create account & start learning'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));
    expect(requests.single['motivation'], 'halal_fun');
    expect(requests.single['onboarding_answers'], {
      'motivation': 'fun_with_friends',
      'learning_style': 'both',
      'commitment_level': 'intense',
    });
  }

  testWidgets('server errors keep the form and never display backend JSON',
      (tester) async {
    response = http.Response(
        '{"code":"unexpected_failure","message":"Database error saving new user"}',
        500);
    await submit(tester);
    expect(find.textContaining('couldn’t save your account'), findsOneWidget);
    expect(find.textContaining('unexpected_failure'), findsNothing);
    expect(find.text('reader@example.invalid'), findsOneWidget);
    expect(find.text('Home screen'), findsNothing);
  });

  testWidgets('confirmation without a session leads to sign in',
      (tester) async {
    response = http.Response(
        '{"id":"local-user","email":"reader@example.invalid","aud":"authenticated","created_at":"2025-01-01T00:00:00Z"}',
        200);
    await submit(tester);
    expect(find.text('Sign in screen'), findsOneWidget);
    expect(find.text('Home screen'), findsNothing);
  });

  testWidgets('signup with a session reaches Home', (tester) async {
    response = http.Response(
        jsonEncode({
          'access_token': 'demo',
          'refresh_token': 'demo',
          'token_type': 'bearer',
          'expires_in': 3600,
          'user': {
            'id': 'local-user',
            'email': 'reader@example.invalid',
            'aud': 'authenticated',
            'created_at': '2025-01-01T00:00:00Z'
          }
        }),
        200);
    await submit(tester);
    expect(find.text('Home screen'), findsOneWidget);
  });
}
