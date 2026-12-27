import 'dart:async';

import 'package:deenified/core/constants/daily_verses.dart';
import 'package:deenified/core/router/app_router.dart';
import 'package:deenified/core/theme/app_theme.dart';
import 'package:deenified/features/home/screens/home_screen.dart';
import 'package:deenified/features/home/screens/main_shell_screen.dart';
import 'package:deenified/features/impostor/impostor_screen.dart';
import 'package:deenified/features/practice/screens/practice_screen.dart';
import 'package:deenified/features/surah_mastery/screens/surah_reader_screen.dart';
import 'package:deenified/features/surah_mastery/widgets/reading_viewport.dart';
import 'package:deenified/services/quran_api_service.dart';
import 'package:deenified/services/quran_audio_service.dart';
import 'package:deenified/providers/providers.dart';
import 'package:deenified/providers/reading_progress.dart';
import 'package:deenified/providers/reader_audio_provider.dart';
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
import 'package:supabase_flutter/supabase_flutter.dart' show User;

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

class _ReaderApi extends Fake implements QuranApiService {
  @override
  Future<List<QuranVerse>> getVersesByChapter(int surahId) async =>
      List.generate(
          surahId == 2 ? 286 : 7,
          (index) => QuranVerse(
                verseNumber: index + 1,
                verseKey: '$surahId:${index + 1}',
                textUthmani: 'آية ' * (1 + index % 4),
                translationText: 'Verse text. ' * (2 + index % 6),
                words: [
                  QuranWord(
                      position: 1, arabicText: 'آية', translationText: 'Verse')
                ],
              ));

  @override
  Future<List<Reciter>> getReciters() async => [];
}

class _ReaderAudio extends Fake implements QuranAudioService {
  @override
  final ValueNotifier<Recitation?> nowPlaying = ValueNotifier(null);

  void update({bool started = true, bool paused = false, int ayah = 14}) {
    nowPlaying.value = (
      name: 'Al-Baqarah',
      surahId: 2,
      ayah: ayah,
      reciter: 'Mishari Rashid al-Afasy',
      playing: started && !paused,
      started: started,
      hasPrevious: ayah > 1,
      hasNext: ayah < 286,
    );
    playing = nowPlaying.value!.playing ? ayah : null;
    changes.add(playing);
  }

  @override
  Future<void> next() async => update(ayah: nowPlaying.value!.ayah + 1);
  @override
  Future<void> pause() async =>
      update(paused: true, ayah: nowPlaying.value!.ayah);
  @override
  Future<void> resume() async => update(ayah: nowPlaying.value!.ayah);

  @override
  Future<void> stop() async => nowPlaying.value = null;
  final changes = StreamController<int?>.broadcast();
  int? playing;
  int? prepared;

  @override
  Future<void> warmUp(int surahId, {int? fromAyah, String? name}) async {
    prepared = fromAyah;
  }

  @override
  Future<int> getSelectedReciterId() async => 7;
  @override
  int? playingAyah(int surahId) => playing;
  @override
  Stream<int?> playingAyahs(int surahId) => changes.stream;
}

Future<(GoRouter, _ReaderAudio)> _openReaderApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  final audio = _ReaderAudio();
  final router = GoRouter(
      initialLocation: AppRoutes.home, routes: appRouter.configuration.routes);
  final overrides = [
    readingUserProvider.overrideWithValue('reader'),
    readerAudioProvider.overrideWithValue(audio),
    readerApiProvider.overrideWithValue(_ReaderApi()),
    currentUserProvider.overrideWithValue(null),
    userProfileProvider.overrideWith(_Profile.new),
    surahsProvider.overrideWith((ref) async => []),
    activityProvider.overrideWith(() => ActivityController(
        backend: _Backend(), now: DateTime.now, inLearningArea: () => true)),
  ];
  addTearDown(() async {
    router.dispose();
    await audio.changes.close();
  });
  await tester.pumpWidget(ProviderScope(
      overrides: overrides,
      child:
          MaterialApp.router(theme: AppTheme.darkTheme, routerConfig: router)));
  await tester.pumpAndSettle();
  return (router, audio);
}

Future<void> _tapReader(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
}

Future<void> _leaveReader(WidgetTester tester) async {
  await tester.tap(find.byType(CloseButton));
  await tester.pumpAndSettle();
  expect(find.text('Do you want to save your progress?'), findsOneWidget);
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

  test('Home uses the profile first name, then the trimmed account name',
      () async {
    const user = User(
        id: 'reader',
        appMetadata: {},
        userMetadata: {'first_name': '  Amal  '},
        aud: 'authenticated',
        createdAt: '');
    final container = ProviderContainer(overrides: [
      currentUserProvider.overrideWithValue(user),
      userProfileProvider.overrideWith(_Profile.new),
    ]);
    addTearDown(container.dispose);
    final subscription = container.listen(homeFirstNameProvider, (_, __) {});
    expect(subscription.read(), 'Amal');
    await container.read(userProfileProvider.future);
    expect(subscription.read(), 'Test');
  });

  testWidgets(
      'Home returns to the exact reading offset and expanded ayah, Back can forget the verse',
      (tester) async {
    final (router, audio) = await _openReaderApp(tester);
    expect(find.text('Assalamu alaykum, Test'), findsOneWidget);
    expect(find.text('Friend'), findsNothing);
    expect(find.text('START HERE'), findsOneWidget);
    expect(find.text('Begin your journey with the Qur’an'), findsOneWidget);
    router.push('/surah/2/read', extra: 'Al-Baqarah');
    await tester.pumpAndSettle();
    final list = find
        .descendant(
            of: find.byType(ReadingViewport), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.text('2:14'), 345,
        scrollable: list, maxScrolls: 60);
    await tester.pumpAndSettle();
    final row = find
        .ancestor(
            of: find.text('2:14'), matching: find.byType(AnimatedContainer))
        .first;
    final toggle = find.descendant(
        of: row, matching: find.text('Word-by-Word Translation'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.drag(list, const Offset(0, -42));
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('2:14')).dy;
    await _leaveReader(tester);
    expect(find.text('Al-Baqarah · Ayah 14'), findsOneWidget);
    await _tapReader(tester, 'Save progress');
    expect(find.text('CONTINUE READING'), findsOneWidget);
    expect(find.text('Ayah 14 · Continue where you left off'), findsOneWidget);
    await _tapReader(tester, 'CONTINUE READING');
    expect(tester.getTopLeft(find.text('2:14')).dy, closeTo(before, 1));
    expect(find.text('Hide Word-by-Word'), findsOneWidget);
    expect(audio.prepared, 14);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tapReader(tester, 'Don’t save progress');
    expect(find.text('LAST SURAH'), findsOneWidget);
    expect(find.text('Al-Baqarah'), findsOneWidget);
    expect(find.textContaining('Ayah 14'), findsNothing);
    await _tapReader(tester, 'LAST SURAH');
    expect(find.text('2:1'), findsOneWidget);
    expect(audio.prepared, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'recitation follows the reader to Home, pauses, resumes, skips and stops across tabs',
      (tester) async {
    final (router, audio) = await _openReaderApp(tester);
    final bar = find.byKey(const ValueKey('recitation-bar'));
    audio.update(started: false);
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    router.push('/surah/2/read', extra: 'Al-Baqarah');
    await tester.pumpAndSettle();
    audio.update();
    await tester.pumpAndSettle();
    await _leaveReader(tester);
    await _tapReader(tester, 'Don’t save progress');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(bar, findsOneWidget);
    expect(find.text(' · 2:14'), findsOneWidget);
    expect(find.text('Mishari Rashid al-Afasy'), findsOneWidget);
    expect(tester.getBottomLeft(bar).dy,
        lessThan(tester.getTopLeft(find.text('Home')).dy));
    await tester.tap(find.byTooltip('Pause recitation'));
    await tester.pumpAndSettle();
    expect(audio.playing, isNull);
    await _tapReader(tester, 'Trivia');
    expect(bar, findsOneWidget);
    await tester.tap(find.byTooltip('Resume recitation'));
    await tester.pumpAndSettle();
    expect(audio.playing, 14);
    await tester.tap(find.byTooltip('Next verse'));
    await tester.pumpAndSettle();
    expect(find.text(' · 2:15'), findsOneWidget);
    await tester.tap(find.text('Mishari Rashid al-Afasy'));
    await tester.pumpAndSettle();
    expect(find.byType(SurahReaderScreen), findsOneWidget);
    expect(find.text('2:15'), findsOneWidget);
    await _leaveReader(tester);
    await _tapReader(tester, 'Don’t save progress');
    await _tapReader(tester, 'Home');
    await tester.tap(find.byTooltip('Stop recitation'));
    await tester.pumpAndSettle();
    expect(audio.nowPlaying.value, isNull);
    expect(bar, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'a compact phone can stop the last ayah and completed audio disappears',
      (tester) async {
    final (_, audio) = await _openReaderApp(tester);
    tester.view.physicalSize = const Size(320, 568);
    audio.update(ayah: 286);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Next verse'), findsNothing);
    expect(find.byTooltip('Stop recitation'), findsOneWidget);
    audio.nowPlaying.value = null;
    await tester.pumpAndSettle();
    expect(find.byTooltip('Stop recitation'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'playing verse wins over visible text and a warm resume asks only once',
      (tester) async {
    final (router, audio) = await _openReaderApp(tester);
    router.push('/surah/2/read', extra: 'Al-Baqarah');
    await tester.pumpAndSettle();
    audio.playing = 214;
    audio.changes.add(214);
    await tester.pumpAndSettle();
    expect(find.text('2:214'), findsOneWidget);
    await tester.drag(find.byType(ReadingViewport), const Offset(0, -420));
    await tester.pumpAndSettle();
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Al-Baqarah · Ayah 214'), findsOneWidget);
    await _tapReader(tester, 'Save progress');
    expect(find.byType(SurahReaderScreen), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.text('Ayah 214 · Continue where you left off'), findsOneWidget);
    audio.playing = null;
    await _tapReader(tester, 'CONTINUE READING');
    expect(find.text('2:214'), findsOneWidget);
    expect(audio.prepared, 214);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'after pausing, manual reading takes precedence over the old audio position',
      (tester) async {
    final (router, audio) = await _openReaderApp(tester);
    router.push('/surah/2/read', extra: 'Al-Baqarah');
    await tester.pumpAndSettle();
    audio.playing = 14;
    audio.changes.add(14);
    await tester.pumpAndSettle();
    audio.playing = null;
    audio.changes.add(null);
    await tester.pumpAndSettle();
    final list = find
        .descendant(
            of: find.byType(ReadingViewport), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.text('2:18'), 200, scrollable: list);
    await tester.pumpAndSettle();
    await _leaveReader(tester);
    expect(find.text('Al-Baqarah · Ayah 18'), findsOneWidget);
    await _tapReader(tester, 'Save progress');
    expect(find.text('Ayah 18 · Continue where you left off'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a cold launch opens the interrupted verse with a pending choice',
      (tester) async {
    final previous = ReadingProgress('reader');
    await previous.checkpoint(
        const ReadingPlace(surahId: 2, name: 'Al-Baqarah', ayah: 14, top: -35));
    previous.dispose();
    await _openReaderApp(tester);
    expect(find.text('2:14'), findsOneWidget);
    expect(find.text('Al-Baqarah · Ayah 14'), findsOneWidget);
    await _tapReader(tester, 'Don’t save progress');
    expect(find.byType(SurahReaderScreen), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.text('LAST SURAH'), findsOneWidget);
    final after = ReadingProgress('reader');
    await after.ready;
    expect(after.takeRecovery(), isNull);
    expect(after.last?.ayah, isNull);
    after.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Home and Trivia open the same game and preserve the source tab',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(overrides: [
      readerAudioProvider.overrideWithValue(_ReaderAudio()),
      readingUserProvider.overrideWithValue('test-user'),
      activityProvider.overrideWith(
        () => ActivityController(
          backend: _Backend(),
          now: DateTime.now,
          inLearningArea: () => true,
        ),
      ),
      currentUserProvider.overrideWithValue(null),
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
        // A longer daily verse can place the Home shortcut below the fold.
        if (screen == HomeScreen) {
          await tester.scrollUntilVisible(find.text(label), 180,
              scrollable: find.byType(Scrollable).first);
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
        readerAudioProvider.overrideWithValue(_ReaderAudio()),
        readingUserProvider.overrideWithValue('test-user'),
        activityProvider.overrideWith(
          () => ActivityController(
            backend: _Backend(),
            now: () => now,
            inLearningArea: () => true,
          ),
        ),
        currentUserProvider.overrideWithValue(null),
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
