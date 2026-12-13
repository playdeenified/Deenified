import 'dart:async';

import 'package:deenified/core/utils/streak_logic.dart';
import 'package:deenified/providers/activity_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

class FakeActivityBackend extends ActivityBackend {
  @override
  String? userId = 'user-a';
  final changes = StreamController<void>.broadcast(sync: true);
  final writes = <Map<String, dynamic>>[];
  Map<String, dynamic>? profile;
  Object? readError;
  Object? writeError;

  @override
  Stream<void> get userChanges => changes.stream;

  @override
  Future<Map<String, dynamic>?> fetchProfile() async {
    if (readError != null) throw readError!;
    return profile ?? {'id': userId};
  }

  @override
  Future<void> updateProfile(Map<String, dynamic> data) async {
    writes.add({'id': userId, ...data});
    if (writeError != null) throw writeError!;
  }
}

void main() {
  late FakeActivityBackend backend;
  late ProviderContainer container;
  late DateTime now;
  late bool learning;
  late ValueNotifier<int> routes;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeActivityBackend();
    now = DateTime(2026, 11, 29, 12);
    learning = true;
    routes = ValueNotifier(0);
    container = ProviderContainer(
      overrides: [
        activityProvider.overrideWith(
          () => ActivityController(
            backend: backend,
            now: () => now,
            inLearningArea: () => learning,
            routeChanges: routes,
          ),
        ),
      ],
    );
  });

  tearDown(() async {
    routes.dispose();
    await backend.changes.close();
  });

  Future<void> start(WidgetTester tester) async {
    container.read(activityProvider);
    await tester.pump();
  }

  Future<void> advance(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds; i++) {
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }
  }

  void activityTest(
    String description,
    Future<void> Function(WidgetTester) body,
  ) {
    testWidgets(description, (tester) async {
      try {
        await body(tester);
      } finally {
        container.dispose();
        await tester.pump(const Duration(milliseconds: 1));
      }
    });
  }

  activityTest('one foreground minute earns one streak day and persists time', (
    tester,
  ) async {
    await start(tester);
    await advance(tester, 60);
    final state = container.read(activityProvider);
    expect(state.minutesToday, 1);
    expect(state.currentStreak, 1);
    expect(backend.writes.last['last_activity_date'], '2026-11-29');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('activity.user-a.seconds'), 60);
    await advance(tester, 60);
    expect(container.read(activityProvider).currentStreak, 1);
  });

  activityTest('background time is excluded and the partial interval is kept', (
    tester,
  ) async {
    await start(tester);
    await advance(tester, 7);
    final controller = container.read(activityProvider.notifier);
    controller.setForeground(false);
    expect(container.read(activityProvider).secondsToday, 7);
    await advance(tester, 1800);
    controller.setForeground(true);
    expect(container.read(activityProvider).secondsToday, 7);
    await advance(tester, 5);
    controller.setForeground(false); // Flush the remaining partial tick.
    expect(container.read(activityProvider).secondsToday, 12);
  });

  activityTest('onboarding and paywall time do not count', (tester) async {
    learning = false;
    await start(tester);
    await advance(tester, 60);
    expect(container.read(activityProvider).secondsToday, 0);
    expect(container.read(activityProvider).currentStreak, 0);
    learning = true;
    routes.value++;
    await advance(tester, 60);
    expect(container.read(activityProvider).minutesToday, 1);
  });

  activityTest('route changes split partial intervals at login and paywall', (
    tester,
  ) async {
    learning = false;
    await start(tester);
    await advance(tester, 4);
    learning = true;
    routes.value++;
    await advance(tester, 1);
    expect(container.read(activityProvider).secondsToday, 1);
    await advance(tester, 2);
    learning = false;
    routes.value++;
    expect(container.read(activityProvider).secondsToday, 3);
    await advance(tester, 60);
    expect(container.read(activityProvider).secondsToday, 3);
  });

  activityTest('the calendar day changes exactly at midnight between ticks', (
    tester,
  ) async {
    now = DateTime(2026, 11, 29, 23, 59, 58);
    await start(tester);
    await advance(tester, 1);
    expect(container.read(activityProvider).day, '2026-11-29');
    await advance(tester, 1);
    expect(container.read(activityProvider).day, '2026-11-30');
    expect(container.read(activityProvider).secondsToday, 0);
  });

  activityTest(
    'the final seconds before midnight can earn yesterday’s streak',
    (tester) async {
      now = DateTime(2026, 11, 29, 23, 59, 58);
      SharedPreferences.setMockInitialValues({
        'activity.user-a.day': '2026-11-29',
        'activity.user-a.seconds': 58,
      });
      await start(tester);
      await advance(tester, 5);
      final state = container.read(activityProvider);
      expect(state.day, '2026-11-30');
      expect(state.secondsToday, 3);
      expect(state.streak.lastActiveDay, '2026-11-29');
      expect(state.currentStreak, 1);
    },
  );

  activityTest(
    'daily activity extends once per day and resets after a missed day',
    (tester) async {
      await start(tester);
      final controller = container.read(activityProvider.notifier);
      await advance(tester, 60);
      expect(container.read(activityProvider).currentStreak, 1);
      controller.setForeground(false);
      now = DateTime(2026, 11, 30, 12);
      controller.setForeground(true);
      expect(container.read(activityProvider).secondsToday, 0);
      expect(container.read(activityProvider).currentStreak, 1);
      await advance(tester, 60);
      await controller.recordActivity(); // A quiz must not count the day twice.
      expect(container.read(activityProvider).currentStreak, 2);
      controller.setForeground(false);
      now = DateTime(2026, 12, 2, 12); // December 1 was missed.
      controller.setForeground(true);
      expect(container.read(activityProvider).currentStreak, 0);
      expect(container.read(activityProvider).longestStreak, 2);
      await controller
          .recordActivity(); // Quiz completion qualifies immediately.
      expect(container.read(activityProvider).currentStreak, 1);
      expect(container.read(activityProvider).secondsToday, 0);
      expect(container.read(activityProvider).longestStreak, 2);
    },
  );

  activityTest('ten foreground minutes persist across a controller restart', (
    tester,
  ) async {
    await start(tester);
    await advance(tester, 600);
    expect(container.read(activityProvider).minutesToday, 10);
    container.invalidate(activityProvider);
    await start(tester);
    expect(container.read(activityProvider).minutesToday, 10);
    expect(container.read(activityProvider).currentStreak, 1);
  });

  activityTest(
    'signed-out users roll over exactly at midnight without activity',
    (tester) async {
      backend.userId = null;
      now = DateTime(2026, 12, 31, 23, 59, 58);
      await start(tester);
      await advance(tester, 2);
      expect(container.read(activityProvider).day, '2027-01-01');
      expect(container.read(activityProvider).secondsToday, 0);
      expect(container.read(activityProvider).currentStreak, 0);
      expect(backend.writes, isEmpty);
    },
  );

  activityTest('a tick across midnight credits only the new day’s seconds', (
    tester,
  ) async {
    now = DateTime(2026, 11, 29, 23, 59, 58);
    await start(tester);
    await advance(tester, 5);
    final state = container.read(activityProvider);
    expect(state.day, '2026-11-30');
    expect(state.secondsToday, 3);
  });

  activityTest('resume and signed-out midnight both refresh the calendar day', (
    tester,
  ) async {
    await start(tester);
    final controller = container.read(activityProvider.notifier);
    controller.setForeground(false);
    now = DateTime(2026, 11, 30, 8);
    controller.setForeground(true);
    expect(container.read(activityProvider).day, '2026-11-30');
    expect(container.read(activityProvider).secondsToday, 0);
    backend.userId = null;
    backend.changes.add(null);
    now = DateTime(2026, 12, 1);
    await advance(tester, 5);
    expect(container.read(activityProvider).day, '2026-12-01');
    expect(container.read(activityProvider).secondsToday, 0);
  });

  activityTest('reinstall merges yesterday’s remote streak before extending', (
    tester,
  ) async {
    backend.profile = {
      'id': 'user-a',
      'current_streak': 5,
      'longest_streak': 8,
      'last_activity_date': '2026-11-28',
    };
    await start(tester);
    await container.read(activityProvider.notifier).recordActivity();
    expect(container.read(activityProvider).currentStreak, 6);
    expect(container.read(activityProvider).longestStreak, 8);
    expect(backend.writes.last['current_streak'], 6);
  });

  activityTest('switching accounts isolates time and loads a fresh profile', (
    tester,
  ) async {
    await start(tester);
    await advance(tester, 60);
    backend.userId = 'user-b';
    backend.profile = {
      'id': 'user-b',
      'current_streak': 3,
      'longest_streak': 3,
      'last_activity_date': dayKey(now),
    };
    backend.changes.add(null);
    await tester.pump();
    expect(container.read(activityProvider).secondsToday, 0);
    expect(container.read(activityProvider).currentStreak, 3);
    backend.userId = 'user-a';
    backend.profile = null;
    backend.changes.add(null);
    await tester.pump();
    expect(container.read(activityProvider).secondsToday, 60);
    expect(container.read(activityProvider).currentStreak, 1);
  });

  activityTest('offline streak is saved and retried on next controller load', (
    tester,
  ) async {
    backend.readError = StateError('offline');
    await start(tester);
    await container.read(activityProvider.notifier).recordActivity();
    expect(container.read(activityProvider).currentStreak, 1);
    expect(backend.writes, isEmpty);
    backend.readError = null;
    container.invalidate(activityProvider);
    await start(tester);
    expect(backend.writes.last['current_streak'], 1);
    expect(backend.writes.last['last_activity_date'], dayKey(now));
  });

  activityTest(
    'an unrelated missing column does not trigger counts-only sync',
    (tester) async {
      backend.writeError = const PostgrestException(
        message: 'column updated_at does not exist',
        code: '42703',
      );
      await start(tester);
      await container.read(activityProvider.notifier).recordActivity();
      expect(backend.writes, hasLength(1));
      expect(backend.writes.single, contains('last_activity_date'));
    },
  );
}
