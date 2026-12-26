import 'dart:math';

import 'package:deenified/core/router/app_router.dart';
import 'package:deenified/features/impostor/impostor_banner.dart';
import 'package:deenified/features/impostor/impostor_game.dart';
import 'package:deenified/features/impostor/impostor_screen.dart';
import 'package:deenified/features/impostor/round_dashboard.dart';
import 'package:deenified/features/impostor/round_result.dart';
import 'package:deenified/features/impostor/round_screen.dart';
import 'package:deenified/features/impostor/swipe_reveal.dart';
import 'package:deenified/features/impostor/widgets.dart';
import 'package:deenified/features/impostor/word_bank.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('each size has valid limits, unique impostors and private views', () {
    final rng = Random(102);
    for (var size = 3; size <= 100; size++) {
      final count = maxImpostors(size);
      expect(count * 2, lessThan(size));
      for (final hints in [true, false]) {
        final round = ImpostorRound.deal(
          names: List.generate(size, (i) => playerName(' ', i)),
          impostorCount: count,
          answer: wordBank.first,
          hints: hints,
          random: rng,
        );
        expect(round.impostors, hasLength(count));
        expect(round.firstSpeaker, inInclusiveRange(0, size - 1));
        for (var i = 0; i < size; i++) {
          final card = round.cardFor(i);
          final impostor = round.impostors.contains(i);
          expect(card.isImpostor, impostor);
          expect(card.word, impostor ? null : round.answer.word);
          expect(card.hint, impostor && hints ? round.answer.hint : null);
        }
      }
    }
  });

  test('every seat can start, excluding only the last starter on replay', () {
    const names = ['Yusuf', 'Idris', 'Amina', 'Noor', 'Zainab'];
    final random = Random(132);
    for (final previous in <int?>[null, ...names.asMap().keys]) {
      final starters = <int>{};
      for (var i = 0; i < 100; i++) {
        final round = ImpostorRound.deal(
          names: names,
          impostorCount: 2,
          hints: false,
          answer: wordBank.first,
          random: random,
          previousSpeaker: previous,
        );
        starters.add(round.firstSpeaker);
      }
      expect(starters,
          unorderedEquals(names.asMap().keys.where((i) => i != previous)));
    }
  });

  test('rejects unsafe player and impostor counts', () {
    for (final (size, count) in [(2, 1), (101, 1), (5, 0), (4, 2), (100, 50)]) {
      expect(
          () => ImpostorRound.deal(
                names: List.generate(size, (i) => playerName('', i)),
                impostorCount: count,
                answer: wordBank.first,
                hints: false,
              ),
          throwsRangeError);
    }
  });

  test('a mixed deck lasts a full cycle across sessions without repeating',
      () async {
    expect(wordBank, hasLength(320));
    final seen = <String>{};
    var deck = ImpostorDeck(random: Random(3));
    for (var i = 0; i < wordBank.length; i++) {
      if (i == 100) deck = ImpostorDeck(random: Random(5));
      final card = await deck.draw();
      expect(seen.add(card.word.trim().toLowerCase()), isTrue,
          reason: card.word);
      expect(card.hint.trim(), isNotEmpty);
      expect(card.hint.toLowerCase(), isNot(contains(card.word.toLowerCase())));
      expect(card.fact, isNotEmpty);
    }
    expect((await deck.draw()).word.toLowerCase(), isNot(seen.last));
  });

  for (final entry in [
    AppRoutes.impostor,
    AppRoutes.home,
    AppRoutes.practice
  ]) {
    testWidgets('setup Back returns to the right tab from $entry',
        (tester) async {
      final router = GoRouter(initialLocation: entry, routes: [
        ShellRoute(
          builder: (_, __, child) => Scaffold(body: child),
          routes: [
            for (final tab in [AppRoutes.home, AppRoutes.practice])
              GoRoute(
                path: tab,
                builder: (_, __) =>
                    ImpostorBanner(compact: tab == AppRoutes.home),
              ),
          ],
        ),
        GoRoute(
            path: AppRoutes.impostor,
            builder: (_, __) => const ImpostorScreen()),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(
          ProviderScope(child: MaterialApp.router(routerConfig: router)));
      await tester.pumpAndSettle();
      if (entry != AppRoutes.impostor) {
        await tester.tap(find.byType(ImpostorBanner));
        await tester.pumpAndSettle();
      }
      expect(find.byType(ImpostorScreen), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(ImpostorScreen), findsNothing);
      expect(router.state.uri.path,
          entry == AppRoutes.home ? AppRoutes.home : AppRoutes.practice);
    });
  }

  testWidgets('three players start immediately with one impostor',
      (tester) async {
    await _open(tester);
    expect(find.text('Max 1 for 3 players'), findsOneWidget);
    await _tap(tester, 'START GAME');
    final round = tester.widget<RoundScreen>(find.byType(RoundScreen)).round;
    expect(round.names, ['Player 1', 'Player 2', 'Player 3']);
    expect(round.impostors, hasLength(1));
    expect(find.text('CARD 1 OF 3'), findsOneWidget);
  });

  testWidgets('inline names, invite row, role limits and removal',
      (tester) async {
    await _open(tester);
    expect(find.text('3 PLAYERS'), findsOneWidget);
    for (var i = 1; i <= 3; i++) {
      expect(find.text('Player $i'), findsOneWidget);
    }
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('Player names'), findsNothing);
    expect(find.text('Discussion timer'), findsNothing);
    final plus = find.widgetWithIcon(IconButton, Icons.add_rounded);
    bool canAddImpostor() => tester.widget<IconButton>(plus).onPressed != null;
    expect(canAddImpostor(), isFalse);
    await tester.enterText(find.byType(TextField).first, 'player 2 ');
    await tester.pump();
    expect(find.text('Give each player a different name.'), findsOneWidget);
    await _tap(tester, 'START GAME');
    expect(find.byType(RoundScreen), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Maryam');
    await _tap(tester, 'Add Player');
    expect(canAddImpostor(), isFalse);
    await _tap(tester, 'Add Player');
    expect(find.text('5 PLAYERS'), findsOneWidget);
    expect(canAddImpostor(), isTrue);
    await tester.tap(plus);
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(canAddImpostor(), isFalse);
    await tester.enterText(find.byType(TextField).last, 'Ali');
    await tester.tap(find.byTooltip('Remove player 4'));
    await tester.pumpAndSettle();
    expect(find.text('4 PLAYERS'), findsOneWidget);
    expect(canAddImpostor(), isFalse);
    expect(find.text('1'), findsOneWidget);
    await _tap(tester, 'START GAME');
    final round = tester.widget<RoundScreen>(find.byType(RoundScreen)).round;
    expect(round.names, ['Maryam', 'Player 2', 'Player 3', 'Ali']);
    expect(round.impostors, hasLength(1));
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await _tap(tester, 'End round');
    expect(find.text('Maryam'), findsOneWidget);
    expect(find.text('Ali'), findsOneWidget);
  });

  testWidgets('small screen editing stays scrollable with the keyboard open',
      (tester) async {
    await _open(tester);
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField).at(2));
    tester.view.viewInsets = const FakeViewPadding(bottom: 268);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), 'Maryam');
    await tester.pumpAndSettle();
    expect(find.text('Maryam'), findsOneWidget);
    await _tap(tester, 'Add Player');
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.text('Player 4'), findsOneWidget);
    await _tap(tester, 'START GAME');
    final round = tester.widget<RoundScreen>(find.byType(RoundScreen)).round;
    expect(round.names[2], 'Maryam');
  });

  testWidgets('add player stays reachable up to 100 players', (tester) async {
    await _open(tester);
    await tester.enterText(find.byType(TextField).first, 'Ali');
    for (int i = minPlayers; i < maxPlayers; i++) {
      await tester.tap(find.text('Add Player'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Add Player'), findsNothing);
    await _tap(tester, 'START GAME');
    expect(find.text('Ali'), findsOneWidget);
    expect(find.text('CARD 1 OF 100'), findsOneWidget);
  });

  testWidgets('private handoff, manual round start, hold, reveal and replay',
      (tester) async {
    await _open(tester);
    await _tap(tester, 'Impostor Hints');
    await _tap(tester, 'START GAME');
    final round = tester.widget<RoundScreen>(find.byType(RoundScreen)).round;
    expect(round.hints, isTrue);
    await _tap(tester, 'NEXT PLAYER');
    expect(find.text('Player 1'), findsOneWidget);
    await _deal(tester, round, interrupt: true);
    final starter = round.names[round.firstSpeaker];
    expect(find.text('$starter starts the round'), findsOneWidget);
    expect(find.text('Say one word out loud'), findsNothing);
    expect(find.text('FIRST CLUE'), findsNothing);
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(find.text(round.answer.word), findsNothing);
    expect(find.text(round.answer.fact), findsNothing);
    final hold = find.text('Who was it? Hold');
    await tester.tap(hold);
    await tester.pumpAndSettle();
    expect(find.byType(RoundDashboard), findsOneWidget);
    final finger = await tester.startGesture(tester.getCenter(hold));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.text(round.answer.word), findsNothing);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    expect(find.byType(RoundResult), findsOneWidget);
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.text(round.answer.word), findsOneWidget);
    expect(find.text('Impostor'), findsOneWidget);
    expect(find.text(round.names[round.impostors.single]), findsOneWidget);
    await tester.tap(find.byTooltip('Did you know?'));
    await tester.pumpAndSettle();
    expect(find.text(round.answer.fact), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PLAY AGAIN'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1350));
    expect(_coverLift(tester), 0);
    expect(find.byType(CardUnderlay), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Round 2'), findsOneWidget);
    expect(find.text('Player 1'), findsOneWidget);
    expect(find.text(round.answer.word), findsNothing);
    await _tap(tester, 'NEXT PLAYER');
    expect(find.text('CARD 1 OF 3'), findsOneWidget);
  });

  testWidgets('Play again picks a different starter and displays their name',
      (tester) async {
    await _open(tester);
    const names = ['Yusuf', 'Idris', 'Amina'];
    for (var i = 0; i < names.length; i++) {
      await tester.enterText(find.byType(TextField).at(i), names[i]);
    }
    await _tap(tester, 'START GAME');
    final first = tester.widget<RoundScreen>(find.byType(RoundScreen)).round;
    await _deal(tester, first);
    expect(find.text('${names[first.firstSpeaker]} starts the round'),
        findsOneWidget);

    final hold = await tester.press(find.text('Who was it? Hold'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await hold.up();
    await tester.pumpAndSettle();
    await _tap(tester, 'PLAY AGAIN');
    await _swipeThroughCards(tester, names.length);
    await _tap(tester, 'START ROUND');
    final next =
        tester.widget<RoundDashboard>(find.byType(RoundDashboard)).round;
    expect(next.names, names);
    expect(next.firstSpeaker, isNot(first.firstSpeaker));
    expect(find.text('${names[next.firstSpeaker]} starts the round'),
        findsOneWidget);
  });

  testWidgets(
      'the first swipe cue is shared across games and visits until a fresh launch',
      (tester) async {
    final router = GoRouter(initialLocation: AppRoutes.practice, routes: [
      GoRoute(
          path: AppRoutes.practice,
          builder: (_, __) => const Scaffold(body: ImpostorBanner())),
      GoRoute(
          path: AppRoutes.impostor, builder: (_, __) => const ImpostorScreen()),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)));
    await tester.pumpAndSettle();

    Future<void> checkGame({required bool expectCue}) async {
      await tester.tap(find.text('START GAME'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1350));
      expect(_coverLift(tester), expectCue ? inInclusiveRange(30, 35) : isZero);
      expect(find.byType(CardUnderlay), findsNothing);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await _tap(tester, 'End round');
    }

    // Visiting setup without dealing should leave the cue available.
    await _tap(tester, 'Play now');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Play now');
    await checkGame(expectCue: true);
    await checkGame(expectCue: false);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _tap(tester, 'Play now');
    await checkGame(expectCue: false);

    // Relaunch with fresh app state and the same saved deck history.
    await tester.pumpWidget(const SizedBox.shrink());
    await _open(tester);
    await checkGame(expectCue: true);
  });

  testWidgets(
      'only the first cover lifts once without showing a role or unlocking Next',
      (tester) async {
    await _showFirstCard(tester);
    expect(find.text('PRIVATE CARD'), findsNothing);
    expect(find.text('Lift the cover to peek underneath'), findsNothing);
    expect(find.text('Make sure only you can see the screen.'), findsNothing);
    expect(tester.widget<Text>(find.text('Swipe up to reveal')).style!.fontSize,
        greaterThan(24));
    expect(_coverLift(tester), 0);
    await tester.pump(const Duration(milliseconds: 900));
    expect(_coverLift(tester), inExclusiveRange(0, 34));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_coverLift(tester), closeTo(34, .1));
    expect(find.byType(CardUnderlay), findsNothing);
    expect(find.text('Swipe up to reveal'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(_coverLift(tester), 0);
    await _tap(tester, 'NEXT PLAYER');
    expect(find.text('Player 1'), findsOneWidget);
    await tester.drag(
        find.byKey(const ValueKey('private-card')), const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(find.text('Swipe up again to check'), findsNothing);
    await tester.tap(find.text('NEXT PLAYER'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    expect(find.text('Player 2'), findsOneWidget);
    expect(_coverLift(tester), 0);
  });

  testWidgets(
      'a real swipe takes over the cue and still needs a deliberate drag',
      (tester) async {
    await _showFirstCard(tester);
    await tester.pump(const Duration(milliseconds: 1300));
    final lift = _coverLift(tester);
    expect(lift, greaterThan(28));
    final finger = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('private-card'))));
    await tester.pump(const Duration(seconds: 1));
    expect(_coverLift(tester), closeTo(lift, .1));
    await finger.moveBy(const Offset(0, -24));
    await tester.pump();
    expect(find.byType(CardUnderlay), findsNothing);
    await finger.moveBy(const Offset(0, -135));
    await tester.pump();
    expect(_coverLift(tester), closeTo(152, .1));
    expect(find.byType(CardUnderlay), findsOneWidget);
    await finger.up();
    await tester.pumpAndSettle();
    expect(_coverLift(tester), 0);
    expect(find.text('Card hidden'), findsOneWidget);
  });

  testWidgets('Reduce Motion skips the first-card lift', (tester) async {
    await _showFirstCard(tester, reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 1400));
    expect(_coverLift(tester), 0);
    expect(find.byType(CardUnderlay), findsNothing);
  });

  testWidgets('Reduce Motion opens the round without an animated handoff',
      (tester) async {
    await _showFirstCard(tester, reduceMotion: true);
    await _swipeThroughCards(tester, 3);
    await tester.pumpAndSettle();
    expect(find.byType(RoundDashboard), findsNothing);
    await tester.tap(find.text('START ROUND'));
    await tester.pump();
    expect(find.byKey(const ValueKey('private-card')), findsNothing);
    expect(
        tester
            .widget<RoundDashboard>(find.byType(RoundDashboard))
            .entrance
            .value,
        1);
  });

  testWidgets('only an upward swipe reveals a card and reversing conceals it',
      (tester) async {
    await _open(tester);
    await _tap(tester, 'START GAME');
    final card = find.byKey(const ValueKey('private-card'));
    final round = tester.widget<RoundScreen>(find.byType(RoundScreen)).round;

    void hidden() {
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(find.text(round.answer.word), findsNothing);
      expect(find.text('Impostor'), findsNothing);
    }

    for (final delta in [
      Offset.zero,
      const Offset(90, 0),
      const Offset(0, 90),
      const Offset(0, -24)
    ]) {
      final finger = await tester.startGesture(tester.getCenter(card));
      await tester.pump(const Duration(milliseconds: 900));
      hidden();
      await finger.moveBy(delta);
      await tester.pump();
      hidden();
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.text('Swipe up to reveal'), findsOneWidget);
    }
    await tester.drag(card, const Offset(0, -58));
    await tester.pumpAndSettle();
    hidden();
    await _tap(tester, 'NEXT PLAYER');
    expect(find.text('Player 1'), findsOneWidget);
    final finger = await tester.startGesture(tester.getCenter(card));
    await finger.moveBy(const Offset(0, -35));
    await tester.pump();
    hidden();
    await finger.moveBy(const Offset(0, -45));
    await tester.pump();
    expect(find.byType(CardUnderlay), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_double_arrow_up_rounded), findsOneWidget);
    await finger.moveBy(const Offset(0, 72));
    await tester.pump();
    hidden();
    await finger.moveBy(const Offset(0, -150));
    await tester.pump();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await finger.up();
    await tester.pump();
    hidden();
    await _tap(tester, 'NEXT PLAYER');
    expect(find.text('Player 2'), findsOneWidget);
  });

  testWidgets('a short screen can show the rules and cancel a private reveal',
      (tester) async {
    await _open(tester);
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('How to play'));
    await tester.pumpAndSettle();
    await _tap(tester, 'GOT IT');
    await _tap(tester, 'START GAME');
    final card = find.byKey(const ValueKey('private-card'));
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(tester.getCenter(card));
    await finger.moveBy(const Offset(0, -155));
    await tester.pump();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await finger.cancel();
    await tester.pumpAndSettle();
    expect(find.text('Card hidden'), findsOneWidget);
    await _tap(tester, 'NEXT PLAYER');
    expect(find.text('CARD 2 OF 3'), findsOneWidget);
    expect(find.text('Swipe up to reveal'), findsOneWidget);
  });

  testWidgets('a short or interrupted final swipe stays on the last card',
      (tester) async {
    await _open(tester);
    await _tap(tester, 'START GAME');
    final card = find.byKey(const ValueKey('private-card'));
    for (var i = 0; i < 2; i++) {
      await tester.drag(card, const Offset(0, -190));
      await tester.pumpAndSettle();
      await _tap(tester, 'NEXT PLAYER');
    }
    expect(find.text('NEXT PLAYER'), findsNothing);
    await _tap(tester, 'START ROUND');
    await tester.drag(card, const Offset(0, -100));
    await tester.pumpAndSettle();
    await _tap(tester, 'START ROUND');
    expect(find.text('CARD 3 OF 3'), findsOneWidget);
    final finger = await tester.startGesture(tester.getCenter(card));
    await finger.moveBy(const Offset(0, -170));
    await tester.pump();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await finger.cancel();
    await tester.pumpAndSettle();
    expect(find.byType(CardUnderlay), findsNothing);
    expect(find.byType(RoundDashboard), findsNothing);
    expect(find.text('CARD 3 OF 3'), findsOneWidget);
  });

  testWidgets('the last player can peek repeatedly until they tap Start round',
      (tester) async {
    await _open(tester);
    await _tap(tester, 'Add Player');
    await _tap(tester, 'START GAME');
    await _swipeThroughCards(tester, 4);
    final card = find.byKey(const ValueKey('private-card'));
    final start = find.widgetWithText(GameButton, 'START ROUND');
    final round = tester.widget<RoundScreen>(find.byType(RoundScreen)).round;
    final secret = round.cardFor(3).word ?? 'Impostor';
    for (var i = 0; i < 2; i++) {
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('CARD 4 OF 4'), findsOneWidget);
      expect(find.text('NEXT PLAYER'), findsNothing);
      expect(tester.widget<GameButton>(start).onPressed, isNotNull);
      expect(find.byType(RoundDashboard), findsNothing);
      final finger = await tester.startGesture(tester.getCenter(card));
      await finger.moveBy(const Offset(0, -180));
      await tester.pump();
      expect(find.text(secret), findsOneWidget);
      expect(tester.widget<GameButton>(start).onPressed, isNull);
      await finger.up();
      await tester.pump();
      expect(find.byType(CardUnderlay), findsNothing);
    }
    await _tap(tester, 'START ROUND');
    expect(find.byType(RoundDashboard), findsOneWidget);
    expect(find.byType(CardUnderlay), findsNothing);
  });

  testWidgets(
      'last card hides immediately and Start round animates before enabling reveal',
      (tester) async {
    await _open(tester);
    await _tap(tester, 'START GAME');
    await _swipeThroughCards(tester, 3);
    await tester.pump();
    final card = find.byKey(const ValueKey('private-card'));
    final dashboard = find.byType(RoundDashboard);
    expect(dashboard, findsNothing);
    expect(find.byType(CardUnderlay), findsNothing);
    await tester.pumpAndSettle();
    await tester.tap(find.text('START ROUND'));
    await tester.pump();
    final entrance = tester.widget<RoundDashboard>(dashboard).entrance;
    expect(entrance.value, 0);
    expect(find.byType(CardUnderlay), findsNothing);
    expect(card, findsOneWidget);

    await tester.pump(const Duration(milliseconds: 750));
    expect(entrance.value, inExclusiveRange(0, 1));
    expect(find.byType(CardUnderlay), findsNothing);
    final hold = await tester
        .startGesture(tester.getCenter(find.text('Who was it? Hold')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 950));
    await hold.up();
    await tester.pumpAndSettle();
    expect(entrance.value, 1);
    expect(card, findsNothing);
    expect(dashboard, findsOneWidget);
    expect(find.byType(RoundResult), findsNothing);
  });

  testWidgets(
      'early release, drag out, cancellation and losing focus abort the hold',
      (tester) async {
    await _open(tester);
    await _tap(tester, 'START GAME');
    final round = tester.widget<RoundScreen>(find.byType(RoundScreen)).round;
    await _deal(tester, round);
    final hold = find.text('Who was it? Hold');
    for (final action in ['release', 'move', 'cancel', 'inactive']) {
      final finger = await tester.startGesture(tester.getCenter(hold));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      if (action == 'move') {
        await finger.moveBy(const Offset(0, -100));
      } else if (action == 'inactive') {
        tester.binding
            .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await tester.pump();
        tester.binding
            .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      } else if (action == 'cancel') {
        await finger.cancel();
      } else {
        await finger.up();
      }
      await tester.pump(const Duration(seconds: 1));
      if (action == 'move' || action == 'inactive') await finger.up();
      await tester.pumpAndSettle();
      expect(hold, findsOneWidget);
      expect(find.text(round.answer.word), findsNothing);
    }
  });

  testWidgets('custom names, two impostors, no hints and back to setup',
      (tester) async {
    await _open(tester);
    await tester.enterText(find.byType(TextField).first, 'Amina');
    await _tap(tester, 'Add Player');
    await _tap(tester, 'Add Player');
    await tester.tap(find.byTooltip('Increase impostors'));
    await tester.pumpAndSettle();
    await _tap(tester, 'START GAME');
    final round = tester.widget<RoundScreen>(find.byType(RoundScreen)).round;
    expect(round.hints, isFalse);
    expect(round.impostors.length, 2);
    await _deal(tester, round);
    expect(find.text('Amina'), findsOneWidget);
    final hold = find.text('Who was it? Hold');
    final finger = await tester.press(hold);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.text('Impostors'), findsOneWidget);
    expect(find.text(round.answer.word), findsOneWidget);
    final panel = find
        .ancestor(of: find.text('Impostors'), matching: find.byType(Column))
        .first;
    for (final (i, name) in round.names.indexed) {
      expect(find.text(name), findsOneWidget);
      expect(find.descendant(of: panel, matching: find.text(name)),
          round.impostors.contains(i) ? findsOneWidget : findsNothing);
    }
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('5 PLAYERS'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets(
      'large groups keep the full speaking order and all roles on a small phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final round = ImpostorRound.deal(
        names: List.generate(100, (i) => 'Long Custom Player No $i'),
        impostorCount: 49,
        hints: false,
        answer: wordBank.first,
        random: Random(1));
    await tester.pumpWidget(MaterialApp(
        home: RoundDashboard(round: round, onExit: () {}, onReveal: () {})));
    for (var i = 0; i < round.names.length; i++) {
      final name = round.names[(round.firstSpeaker + i) % round.names.length];
      expect(find.text(i < 7 ? name : '${i + 1}  $name'), findsOneWidget);
    }
    expect(find.text(round.answer.word), findsNothing);
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: RoundResult(round: round))));
    expect(find.text(round.answer.word), findsOneWidget);
    for (final name in round.names) {
      expect(find.text(name), findsOneWidget);
    }
  });
}

double _coverLift(WidgetTester tester) =>
    tester.getBottomLeft(find.byKey(const ValueKey('private-card'))).dy -
    tester.getBottomLeft(find.byKey(const ValueKey('sliding-cover'))).dy;

Future<void> _showFirstCard(WidgetTester tester,
    {bool reduceMotion = false}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  final round = ImpostorRound.deal(
      names: const ['Player 1', 'Player 2', 'Player 3'],
      impostorCount: 1,
      answer: wordBank.first,
      hints: true,
      random: Random(3));
  await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
          data: MediaQueryData(
              size: const Size(390, 844), disableAnimations: reduceMotion),
          child: RoundScreen(
              round: round, deck: ImpostorDeck(), showSwipeCue: true))));
}

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ImpostorScreen())));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

// Leave the final release unpumped so the caller can inspect the first frame.
Future<void> _swipeThroughCards(WidgetTester tester, int count) async {
  final card = find.byKey(const ValueKey('private-card'));
  for (var i = 0; i < count; i++) {
    await tester.drag(card, const Offset(0, -190));
    if (i < count - 1) await _tap(tester, 'NEXT PLAYER');
  }
}

Future<void> _deal(WidgetTester tester, ImpostorRound round,
    {bool interrupt = false}) async {
  final card = find.byKey(const ValueKey('private-card'));
  for (var i = 0; i < round.names.length; i++) {
    expect(find.text(round.names[i]), findsOneWidget);
    expect(find.text(round.answer.word), findsNothing);
    expect(find.text(round.answer.hint), findsNothing);
    await tester.ensureVisible(card);
    final finger = await tester.startGesture(tester.getCenter(card));
    final cover = find.byKey(const ValueKey('sliding-cover'));
    final start = tester.getBottomLeft(cover);
    final width = tester.getSize(card).width;
    await finger.moveBy(const Offset(0, -80));
    await tester.pump();
    final impostor = round.impostors.contains(i);
    final answer = find.text(impostor ? 'Impostor' : round.answer.word);
    final position = tester.getRect(answer);
    expect(tester.getSize(cover).width, width);
    expect(tester.getBottomLeft(cover).dy, closeTo(start.dy - 80, .01));
    await finger.moveBy(const Offset(0, -130));
    await tester.pump();
    // Only the top layer moves. At full travel the answer and any hint
    // are completely below the moving edge, inside the original bounds.
    final edge = tester.getBottomLeft(cover).dy;
    expect(tester.getSize(cover).width, width);
    expect(edge, closeTo(start.dy - 152, .01));
    expect(tester.getRect(answer), position);
    expect(position.top, greaterThan(edge));
    expect(position.bottom, lessThan(start.dy));
    if (impostor && round.hints) {
      final hint = tester.getRect(find.text(round.answer.hint));
      expect(hint.top, greaterThan(position.bottom));
      expect(hint.bottom, lessThan(start.dy));
    }
    expect(
        find.text(round.answer.word), impostor ? findsNothing : findsOneWidget);
    expect(find.text('Impostor'), impostor ? findsOneWidget : findsNothing);
    expect(find.text(round.answer.hint),
        impostor && round.hints ? findsOneWidget : findsNothing);
    if (interrupt && i == 0) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('Card hidden'), findsOneWidget);
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.text(round.answer.word), findsNothing);
    expect(find.text(round.answer.hint), findsNothing);
    expect(find.text('Impostor'), findsNothing);
    expect(find.byType(RoundDashboard), findsNothing);
    await _tap(
        tester, i == round.names.length - 1 ? 'START ROUND' : 'NEXT PLAYER');
  }
}
