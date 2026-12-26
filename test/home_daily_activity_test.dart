import 'package:deenified/core/constants/daily_verses.dart';
import 'package:deenified/core/router/app_router.dart';
import 'package:deenified/core/theme/app_theme.dart';
import 'package:deenified/features/home/screens/home_screen.dart';
import 'package:deenified/features/home/screens/main_shell_screen.dart';
import 'package:deenified/features/impostor/impostor_screen.dart';
import 'package:deenified/features/practice/screens/practice_screen.dart';
import 'package:deenified/providers/providers.dart';
import 'package:deenified/shared/widgets/activity_tracker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
// Google Fonts exposes its asset manifest specifically for offline widget tests.
// ignore: implementation_imports
import 'package:google_fonts/src/google_fonts_base.dart' as fonts;
import 'package:shared_preferences/shared_preferences.dart';

class _Backend extends ActivityBackend {
  @override
  String? get userId => 'test-user';
  @override
  Stream<void> get userChanges => const Stream.empty();
  @override
  Future<Map<String, dynamic>?> fetchProfile() async => {'id': userId};
  @override
  Future<void> updateProfile(Map<String, dynamic> data) async {}
}

class _Profile extends UserProfile {
  @override
  Future<Map<String, dynamic>?> build() async => {'first_name': 'Test'};
}

/// Substitute font assets only; the real screen, lifecycle observer, activity
/// controller, navigation shell, and verse selection all run unchanged.
class _FontManifest extends Fake implements AssetManifest {
  @override
  List<String> listAssets() => [
    for (final family in ['Outfit', 'Amiri'])
      for (final weight in [
        'Thin',
        'ExtraLight',
        'Light',
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
        'Black',
      ]) ...[
        'test-fonts/$family-$weight.ttf',
        'test-fonts/$family-${weight == 'Regular' ? '' : weight}Italic.ttf',
      ],
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
    fonts.clearCache();
    fonts.assetManifest = _FontManifest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = const StringCodec().decodeMessage(message);
          return key?.startsWith('test-fonts/') == true ? ByteData(0) : null;
        });
  });

  tearDown(() {
    fonts.assetManifest = null;
    GoogleFonts.config.allowRuntimeFetching = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
  });

  testWidgets('Home and Trivia open the same game and preserve the source tab',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(overrides: [
      activityProvider.overrideWith(
        () => ActivityController(
          backend: _Backend(),
          now: DateTime.now,
          inLearningArea: () => true,
        ),
      ),
      userProfileProvider.overrideWith(_Profile.new),
      surahsProvider.overrideWith((ref) async => []),
    ]);
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: appRouter.configuration.routes,
    );
    try {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final (label, screen) in [
        ('IMPOSTOR GAME', HomeScreen),
        ('Play now', PracticeScreen),
      ]) {
        if (screen == PracticeScreen) {
          await tester.tap(find.text('Trivia'));
          await tester.pumpAndSettle();
          expect(find.text('Quiz topics'), findsOneWidget);
          expect(find.text('Quran'), findsOneWidget);
        }
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.byType(ImpostorScreen), findsOneWidget);
        expect(find.text('START GAME'), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(screen), findsOneWidget);
      }
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      container.dispose();
      await tester.pump(const Duration(milliseconds: 1));
    }
  });

  testWidgets('visible home verse changes at 12 AM and refreshes on resume', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(450, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var now = DateTime(2026, 11, 29, 23, 59, 58);
    final before = verseOfTheDay(now);
    final after = verseOfTheDay(DateTime(2026, 11, 30));
    final container = ProviderContainer(
      overrides: [
        activityProvider.overrideWith(
          () => ActivityController(
            backend: _Backend(),
            now: () => now,
            inLearningArea: () => true,
          ),
        ),
        userProfileProvider.overrideWith(_Profile.new),
        surahsProvider.overrideWith((ref) async => []),
      ],
    );
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        ShellRoute(
          builder: (_, __, child) => MainShellScreen(child: child),
          routes: [
            GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
            for (final path in ['/surahs', '/practice', '/profile'])
              GoRoute(path: path, builder: (_, __) => const SizedBox.shrink()),
          ],
        ),
      ],
    );
    try {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
            builder: (_, child) => ActivityTracker(child: child!),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text(before.source), findsOneWidget);
      final shell = tester.widget<Scaffold>(
        find
            .descendant(
              of: find.byType(MainShellScreen),
              matching: find.byType(Scaffold),
            )
            .first,
      );
      final navigation = find.byWidget(shell.bottomNavigationBar!);
      for (final tab in ['Home', 'Surah', 'Trivia', 'Profile']) {
        expect(
          find.descendant(of: navigation, matching: find.text(tab)),
          findsOneWidget,
        );
      }
      expect(find.text('Stories'), findsNothing);
      expect(find.text('Audio Stories'), findsNothing);
      expect(find.text('IMPOSTOR GAME'), findsOneWidget);

      now = now.add(const Duration(milliseconds: 1999));
      await tester.pump(const Duration(milliseconds: 1999));
      expect(find.text(before.source), findsOneWidget);
      now = now.add(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text(after.source), findsOneWidget);
      expect(find.text(before.source), findsNothing);
      expect(container.read(activityProvider).secondsToday, 0);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      now = DateTime(2026, 12, 1, 9);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text(verseOfTheDay(now).source), findsOneWidget);
      expect(find.text(after.source), findsNothing);
      expect(container.read(activityProvider).secondsToday, 0);
      for (var second = 0; second < 60; second++) {
        now = now.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      // Paused apps do not paint frames; check persisted state here and
      // the actual visible labels after resuming below.
      expect(container.read(activityProvider).secondsToday, 60);
      expect(container.read(activityProvider).currentStreak, 1);
      now = now.add(const Duration(minutes: 30));
      await tester.pump(const Duration(minutes: 30));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('1 minute'), findsOneWidget);
      expect(find.text('1 day'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      container.dispose();
      await tester.pump(const Duration(milliseconds: 1));
    }
  });
}
