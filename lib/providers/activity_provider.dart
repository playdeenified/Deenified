import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../core/router/app_router.dart';
import '../core/utils/streak_logic.dart';
import '../services/supabase_service.dart';

/// Today's activity for the signed-in user: time spent learning and streak.
class ActivityState {
  const ActivityState({
    required this.day,
    this.secondsToday = 0,
    this.streak = StreakState.empty,
    this.loaded = false,
  });

  /// `yyyy-MM-dd` (device local) that [secondsToday] belongs to.
  final String day;

  /// Foreground seconds spent in the app today.
  final int secondsToday;

  final StreakState streak;

  /// False until saved values have been read from disk.
  final bool loaded;

  int get minutesToday => secondsToday ~/ 60;

  /// Streak to display today (0 once a full day has been missed).
  int get currentStreak => streak.displayOn(day);

  int get longestStreak => streak.longest;

  ActivityState copyWith({
    String? day,
    int? secondsToday,
    StreakState? streak,
    bool? loaded,
  }) {
    return ActivityState(
      day: day ?? this.day,
      secondsToday: secondsToday ?? this.secondsToday,
      streak: streak ?? this.streak,
      loaded: loaded ?? this.loaded,
    );
  }
}

/// Tracks the "TODAY x minutes" timer and the daily streak.
///
/// * Time: counts seconds while the app is in the foreground and the user is
///   signed in and past login/onboarding. Resets at local midnight.
/// * Streak: a day counts once the user has spent [secondsForActiveDay] in
///   the app that day, or finishes any quiz ([recordActivity]).
///
/// Values are stored on the device per user (SharedPreferences) and the
/// streak is mirrored to the Supabase `users` row so it survives reinstalls.
final activityProvider = NotifierProvider<ActivityController, ActivityState>(
  ActivityController.new,
);

/// The signed-in user's activity storage. Kept separate from the timer so
/// lifecycle, offline sync, and account changes can be tested deterministically.
class ActivityBackend {
  String? get userId => SupabaseService.instance.currentUser?.id;
  Stream<void> get userChanges =>
      SupabaseService.instance.authStateChanges.map((_) {});
  Future<Map<String, dynamic>?> fetchProfile() =>
      SupabaseService.instance.getOrCreateUserProfile();
  Future<void> updateProfile(Map<String, dynamic> data) =>
      SupabaseService.instance.updateUserProfile(data);
}

class ActivityController extends Notifier<ActivityState> {
  ActivityController({
    ActivityBackend? backend,
    DateTime Function()? now,
    bool Function()? inLearningArea,
    Listenable? routeChanges,
  }) : _backend = backend ?? ActivityBackend(),
       _now = now ?? DateTime.now,
       _learningArea = inLearningArea,
       _routeChanges =
           routeChanges ??
           (inLearningArea == null ? appRouter.routerDelegate : null);

  final ActivityBackend _backend;
  final DateTime Function() _now;
  final bool Function()? _learningArea;
  final Listenable? _routeChanges;
  bool _wasLearning = false;
  bool _disposed = false;
  static const tickInterval = Duration(seconds: 5);

  /// Seconds of use in a day before that day counts toward the streak.
  static const secondsForActiveDay = 60;

  Timer? _timer;
  Timer? _midnightTimer;
  StreamSubscription<dynamic>? _authSub;
  SharedPreferences? _prefs;
  DateTime? _lastTick;
  int _carryMs = 0;
  bool _foreground = true;
  String? _userId;
  int _generation = 0;

  @override
  ActivityState build() {
    _disposed = false;
    _userId = _backend.userId;
    _wasLearning = _inLearningArea();
    _routeChanges?.addListener(_routeChanged);

    _authSub = _backend.userChanges.listen(
      (_) {
        final id = _backend.userId;
        if (id == _userId) return; // token refresh etc. — same user
        _userId = id;
        _carryMs = 0;
        state = ActivityState(day: dayKey(_now()));
        _load();
      },
      // Token-refresh failures (e.g. offline) arrive as stream errors.
      onError: (Object _) {},
    );

    _timer = Timer.periodic(tickInterval, (_) => _tick());
    _scheduleMidnight();

    ref.onDispose(() {
      _disposed = true;
      _generation++;
      _routeChanges?.removeListener(_routeChanged);
      _timer?.cancel();
      _midnightTimer?.cancel();
      _authSub?.cancel();
    });

    Future.microtask(_load);
    return ActivityState(day: dayKey(_now()));
  }

  // ---------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------

  /// Called by [ActivityTracker] when the app is resumed / backgrounded.
  void setForeground(bool foreground) {
    // Credit the partial interval since the last tick before leaving.
    if (_foreground && !foreground) _tick();
    _foreground = foreground;
    final now = _now();
    // Never credit the time spent in the background.
    _lastTick = now;
    if (foreground) {
      _rollDayIfNeeded(now);
      _scheduleMidnight();
    } else {
      _saveTime();
    }
  }

  /// Counts today toward the streak right away (e.g. a quiz was finished).
  Future<void> recordActivity() async {
    final uid = _userId;
    if (uid == null || _disposed) return;
    if (!state.loaded) await _load();
    if (_disposed || uid != _userId || !state.loaded) return;

    _tick();
    await _recordActivityForDay(state.day);
  }

  Future<void> _recordActivityForDay(String day) async {
    final uid = _userId;
    if (uid == null || _disposed) return;
    final next = state.streak.recordActivity(day);
    if (next == state.streak) return;

    state = state.copyWith(streak: next);
    await _saveStreak(uid, next);

    // Fold in the latest server copy before writing, so a streak built on
    // another device (or before a reinstall) is extended, not overwritten.
    try {
      final fresh = await _backend.fetchProfile();
      if (_disposed || uid != _userId) return;
      await _mergeRemote(uid, fresh);
    } catch (e) {
      // Can't read the server right now: leave it alone. The on-device copy
      // is saved and gets pushed on the next launch (see _load).
      developer.log('Streak sync skipped: $e', name: 'Activity');
      return;
    }
    await _pushStreak(uid, state.streak);
  }

  // ---------------------------------------------------------------------
  // Timer
  // ---------------------------------------------------------------------

  void _routeChanged() {
    // Flush using the previous route before switching eligibility. A partial
    // onboarding/paywall interval must never be counted as learning time.
    _tick();
    _wasLearning = _inLearningArea();
  }

  void _scheduleMidnight() {
    _midnightTimer?.cancel();
    final now = _now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(midnight.difference(now), () {
      if (_disposed) return;
      _tick();
      _scheduleMidnight();
    });
  }

  void _tick() {
    final now = _now();
    final last = _lastTick;
    _lastTick = now;
    final learning = _routeChanges == null ? _inLearningArea() : _wasLearning;

    if (_userId != null &&
        state.loaded &&
        _foreground &&
        last != null &&
        learning &&
        now.isAfter(last)) {
      // Bound delayed callbacks after OS suspension. Lifecycle callbacks
      // explicitly exclude the time spent in the background.
      final maxInterval = tickInterval * 2;
      final elapsed = now.difference(last);
      var start = elapsed > maxInterval ? now.subtract(maxInterval) : last;
      final midnight = DateTime(now.year, now.month, now.day);

      if (start.isBefore(midnight)) {
        // Credit the old day before resetting. Otherwise a user reaching
        // their first minute just before midnight would lose that streak day.
        if (dayKey(start) == state.day) {
          _creditMilliseconds(midnight.difference(start).inMilliseconds);
        }
        start = midnight;
      }
      _rollDayIfNeeded(now);
      _creditMilliseconds(now.difference(start).inMilliseconds);
    } else {
      // Also update the verse when signed out or not in a learning screen.
      _rollDayIfNeeded(now);
    }
  }

  void _creditMilliseconds(int milliseconds) {
    if (milliseconds <= 0) return;
    _carryMs += milliseconds;
    final wholeSeconds = _carryMs ~/ 1000;
    if (wholeSeconds == 0) return;
    _carryMs -= wholeSeconds * 1000;
    state = state.copyWith(secondsToday: state.secondsToday + wholeSeconds);
    _saveTime();
    if (state.secondsToday >= secondsForActiveDay &&
        !state.streak.isActiveOn(state.day)) {
      unawaited(_recordActivityForDay(state.day));
    }
  }

  /// Starts a fresh day (0 minutes) when the local date has changed.
  void _rollDayIfNeeded(DateTime now) {
    final today = dayKey(now);
    if (today == state.day) return;
    _carryMs = 0;
    state = state.copyWith(day: today, secondsToday: 0);
    _saveTime();
  }

  /// Only time spent in the signed-in part of the app counts — not the
  /// splash, login, onboarding or renewal paywall screens.
  bool _inLearningArea() {
    if (_learningArea != null) return _learningArea();
    try {
      final path = appRouter.routerDelegate.currentConfiguration.uri.path;
      if (path.isEmpty || path == AppRoutes.splash) return false;
      return !(path.startsWith(AppRoutes.login) ||
          path.startsWith(AppRoutes.onboarding) ||
          path.startsWith(AppRoutes.renew));
    } catch (_) {
      return true;
    }
  }

  // ---------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------

  static String _key(String uid, String name) => 'activity.$uid.$name';

  Future<void> _load() async {
    final generation = ++_generation;
    final uid = _userId;
    if (uid == null || _disposed) return;

    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      if (generation != _generation || _disposed || uid != _userId) return;

      final today = dayKey(_now());
      final savedDay = prefs.getString(_key(uid, 'day'));
      final savedSeconds = prefs.getInt(_key(uid, 'seconds')) ?? 0;
      final local = StreakState(
        current: prefs.getInt(_key(uid, 'streak')) ?? 0,
        longest: prefs.getInt(_key(uid, 'longest')) ?? 0,
        lastActiveDay: prefs.getString(_key(uid, 'lastActiveDay')),
      );

      state = ActivityState(
        day: today,
        secondsToday: savedDay == today ? savedSeconds : 0,
        streak: local,
        loaded: true,
      );
      _lastTick = _now();
    } catch (e) {
      developer.log('Activity load failed: $e', name: 'Activity');
      // Still allow counting for this session.
      if (generation == _generation && uid == _userId) {
        state = state.copyWith(loaded: true);
      }
    }

    // Pull in the server copy (another device / reinstall).
    try {
      final profile = await _backend.fetchProfile();
      if (generation != _generation || _disposed || uid != _userId) return;
      final remote = await _mergeRemote(uid, profile);
      // The server is behind this device (e.g. the last push happened while
      // offline) — catch it up.
      if (remote != null && uid == _userId && state.streak != remote) {
        await _pushStreak(uid, state.streak);
      }
    } catch (e) {
      developer.log('Activity remote merge failed: $e', name: 'Activity');
    }
  }

  /// Folds the server's copy of the streak into [state] and saves the result
  /// on the device. Returns the server copy, or null if [profile] is missing
  /// or belongs to a different user.
  Future<StreakState?> _mergeRemote(
    String uid,
    Map<String, dynamic>? profile,
  ) async {
    if (profile == null || profile['id'] != uid) return null;

    // Accept a DATE ('2026-11-26') or a timestamp; keep only the date part.
    final rawDay = profile['last_activity_date']?.toString();
    final remote = StreakState(
      current: (profile['current_streak'] as num?)?.toInt() ?? 0,
      longest: (profile['longest_streak'] as num?)?.toInt() ?? 0,
      lastActiveDay: parseDayKey(rawDay) == null
          ? null
          : rawDay!.substring(0, 10),
    );

    final merged = StreakState.merge(state.streak, remote, today: state.day);
    if (merged != state.streak) {
      state = state.copyWith(streak: merged);
      await _saveStreak(uid, merged);
    }
    return remote;
  }

  void _saveTime() {
    final uid = _userId;
    final prefs = _prefs;
    if (uid == null || prefs == null || !state.loaded) return;
    // Seconds first: if the app dies between the two writes at midnight,
    // the leftover pair reads as "old day", which loads as 0 — harmless.
    prefs
        .setInt(_key(uid, 'seconds'), state.secondsToday)
        .catchError((Object _) => false);
    prefs
        .setString(_key(uid, 'day'), state.day)
        .catchError((Object _) => false);
  }

  Future<void> _saveStreak(String uid, StreakState streak) async {
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      await prefs.setInt(_key(uid, 'streak'), streak.current);
      await prefs.setInt(_key(uid, 'longest'), streak.longest);
      final last = streak.lastActiveDay;
      if (last == null) {
        await prefs.remove(_key(uid, 'lastActiveDay'));
      } else {
        await prefs.setString(_key(uid, 'lastActiveDay'), last);
      }
    } catch (e) {
      developer.log('Streak save failed: $e', name: 'Activity');
    }
  }

  /// Mirrors the streak to the Supabase `users` row (best effort — the
  /// on-device copy is what the UI reads).
  Future<void> _pushStreak(String uid, StreakState streak) async {
    // updateUserProfile writes to whoever is signed in at call time.
    bool sameUser() => !_disposed && _backend.userId == uid;

    final data = <String, dynamic>{
      'current_streak': streak.current,
      'longest_streak': streak.longest,
    };
    if (!sameUser()) return;
    try {
      await _backend.updateProfile({
        ...data,
        'last_activity_date': streak.lastActiveDay,
      });
    } on PostgrestException catch (e) {
      // Only when the `last_activity_date` column itself is missing do we
      // fall back to syncing the counts alone. Any other failure (network,
      // permissions) must not write counts without their date.
      final missingColumn =
          (e.code == 'PGRST204' || e.code == '42703') &&
          e.message.contains('last_activity_date');
      developer.log('Streak sync failed: $e', name: 'Activity');
      if (missingColumn && sameUser()) {
        try {
          await _backend.updateProfile(data);
        } catch (e2) {
          developer.log(
            'Streak sync (counts only) failed: $e2',
            name: 'Activity',
          );
        }
      }
    } catch (e) {
      developer.log('Streak sync failed: $e', name: 'Activity');
    }
  }
}
