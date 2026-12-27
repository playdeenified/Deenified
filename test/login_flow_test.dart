import 'dart:async';
import 'dart:convert';

import 'package:deenified/features/auth/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const billing = MethodChannel('purchases_flutter');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final requests = <http.Request>[];
  late Completer<http.Response> result;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://login.invalid',
      anonKey: 'test',
      debug: false,
      authOptions: const FlutterAuthClientOptions(
          autoRefreshToken: false,
          detectSessionInUri: false,
          authFlowType: AuthFlowType.implicit,
          localStorage: EmptyLocalStorage()),
      httpClient: MockClient((req) async {
        if (req.url.path == '/auth/v1/logout') return http.Response('', 204);
        requests.add(req);
        return result.future;
      }),
    );
  });
  tearDownAll(() => Supabase.instance.dispose());
  setUp(() {
    requests.clear();
  });
  tearDown(() async {
    messenger.setMockMethodCallHandler(billing, null);
    if (Supabase.instance.client.auth.currentSession != null) {
      await Supabase.instance.client.auth.signOut();
    }
  });

  Future<void> submit(WidgetTester tester) async {
    result = Completer<http.Response>();
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(initialLocation: '/login', routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      for (final route in ['/home', '/renew'])
        GoRoute(path: route, builder: (_, __) => Scaffold(body: Text(route))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, ' reader@example.invalid ');
    await tester.enterText(fields.last, 'test-password');
    await tester.tap(find.text('SIGN IN'));
    await tester.pump();
    final req = requests.single;
    expect(req.url.path, '/auth/v1/token');
    expect(req.url.queryParameters['grant_type'], 'password');
    expect(
        jsonDecode(req.body), containsPair('email', 'reader@example.invalid'));
    expect(jsonDecode(req.body), containsPair('password', 'test-password'));
  }

  for (final premium in [true, false]) {
    testWidgets(
        'password sign-in routes to ${premium ? "Home" : "renewal"} with the sheet closed',
        (tester) async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(billing, (call) async {
        calls.add(call.method);
        if (call.method == 'logIn') {
          expect(call.arguments['appUserID'], 'login-test');
          return {'customerInfo': _customerInfo(false), 'created': false};
        }
        if (call.method == 'getCustomerInfo') return _customerInfo(premium);
        throw MissingPluginException();
      });
      await submit(tester);
      result.complete(http.Response(
          jsonEncode({
            'access_token': 'demo',
            'refresh_token': 'demo',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': 'login-test',
              'email': 'reader@example.invalid',
              'aud': 'authenticated',
              'created_at': '2025-01-01T00:00:00Z'
            }
          }),
          200));
      await tester.pumpAndSettle();
      expect(
          Supabase.instance.client.auth.currentSession?.user.id, 'login-test');
      expect(calls, ['logIn', 'getCustomerInfo']);
      expect(find.text('Welcome back'), findsNothing);
      expect(find.text(premium ? '/home' : '/renew'), findsOneWidget);
    });
  }

  for (final (status, body, expected) in [
    (
      400,
      '{"error_code":"invalid_credentials","msg":"Invalid login credentials"}',
      'Incorrect email or password'
    ),
    (
      400,
      '{"error_code":"email_not_confirmed","msg":"Email not confirmed"}',
      'Please confirm your email'
    ),
    (429, '{"message":"retry later"}', 'Too many attempts'),
    (500, '{"message":"unexpected_failure"}', 'temporarily unavailable'),
    (200, '{}', 'Couldn’t start a session'),
  ]) {
    testWidgets('sign-in keeps the form open and shows "$expected"',
        (tester) async {
      await submit(tester);
      result.complete(http.Response(body, status));
      await tester.pumpAndSettle();
      expect(find.textContaining(expected), findsOneWidget);
      expect(find.textContaining('unexpected_failure'), findsNothing);
      expect(find.text('SIGN IN'), findsOneWidget);
      expect(Supabase.instance.client.auth.currentSession, isNull);
    });
  }

  testWidgets('a lost connection offers a retry', (tester) async {
    await submit(tester);
    result.completeError(http.ClientException('Offline'));
    await tester.pumpAndSettle();
    expect(find.textContaining('internet connection'), findsOneWidget);
    expect(find.text('SIGN IN'), findsOneWidget);
  });

  testWidgets('dismissing a pending sign-in allows the sheet to reopen safely',
      (tester) async {
    await submit(tester);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    result.complete(http.Response(
        '{"error_code":"invalid_credentials","msg":"Invalid login credentials"}',
        400));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('SIGN IN'), findsOneWidget);
    expect(find.textContaining('Incorrect email or password'), findsNothing);
  });
}

Map<String, dynamic> _customerInfo(bool premium) {
  const date = '2025-01-01T00:00:00Z';
  final entitlements = {
    if (premium)
      'Deenified Pro': {
        'identifier': 'Deenified Pro',
        'isActive': true,
        'willRenew': true,
        'latestPurchaseDate': date,
        'originalPurchaseDate': date,
        'productIdentifier': 'df_11.99_1m',
        'isSandbox': true,
      }
  };
  return {
    'entitlements': {'active': entitlements, 'all': entitlements},
    'allPurchaseDates': {},
    'activeSubscriptions': [],
    'allPurchasedProductIdentifiers': [],
    'nonSubscriptionTransactions': [],
    'firstSeen': date,
    'originalAppUserId': 'login-test',
    'allExpirationDates': {},
    'requestDate': date,
  };
}
