import 'package:deenified/core/utils/streak_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('dayKey / parseDayKey', () {
    test('formats local calendar day with zero padding', () {
      expect(dayKey(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
      expect(dayKey(DateTime(2026, 11, 26)), '2026-11-26');
    });

    test('parses keys and ISO timestamps, rejects junk', () {
      expect(parseDayKey('2026-11-26'), DateTime.utc(2026, 11, 26));
      expect(parseDayKey('2026-11-26T08:30:00Z'), DateTime.utc(2026, 11, 26));
      expect(parseDayKey(null), isNull);
      expect(parseDayKey(''), isNull);
      expect(parseDayKey('not-a-date'), isNull);
      expect(parseDayKey('2026-02-31'), isNull);
      expect(parseDayKey('2026-13-01'), isNull);
      expect(parseDayKey(' 2026-11-26'), isNull);
      expect(parseDayKey('2026-1-5'), isNull);
      expect(parseDayKey('2026-11-266'), isNull);
    });

    test('daysBetweenDayKeys crosses months, years and DST', () {
      expect(daysBetweenDayKeys('2026-11-26', '2026-11-27'), 1);
      expect(daysBetweenDayKeys('2026-11-30', '2026-12-01'), 1);
      expect(daysBetweenDayKeys('2026-12-31', '2027-01-01'), 1);
      expect(daysBetweenDayKeys('2026-03-07', '2026-03-09'), 2); // US DST
      expect(daysBetweenDayKeys('2026-11-27', '2026-11-26'), -1);
      expect(daysBetweenDayKeys(null, '2026-11-26'), isNull);
    });
  });

  group('StreakState.recordActivity', () {
    test('first ever activity starts a streak of 1', () {
      final s = StreakState.empty.recordActivity('2026-11-26');
      expect(s.current, 1);
      expect(s.longest, 1);
      expect(s.lastActiveDay, '2026-11-26');
    });

    test('same day twice does not double count', () {
      final once = StreakState.empty.recordActivity('2026-11-26');
      final twice = once.recordActivity('2026-11-26');
      expect(twice, once);
    });

    test('consecutive days increment', () {
      var s = StreakState.empty;
      for (final day in ['2026-11-26', '2026-11-27', '2026-11-28']) {
        s = s.recordActivity(day);
      }
      expect(s.current, 3);
      expect(s.longest, 3);
    });

    test('missing a day restarts at 1 and keeps longest', () {
      var s = StreakState.empty
          .recordActivity('2026-11-26')
          .recordActivity('2026-11-27')
          .recordActivity('2026-11-28');
      s = s.recordActivity('2026-11-30');
      expect(s.current, 1);
      expect(s.longest, 3);
      expect(s.lastActiveDay, '2026-11-30');
    });

    test('clock moving backwards never changes the streak', () {
      final s = StreakState.empty
          .recordActivity('2026-11-26')
          .recordActivity('2026-11-27');
      expect(s.recordActivity('2026-11-25'), s);
    });

    test('invalid today key is ignored', () {
      const s =
          StreakState(current: 2, longest: 2, lastActiveDay: '2026-11-26');
      expect(s.recordActivity('garbage'), s);
    });

    test('leap day is a normal consecutive day', () {
      final s = StreakState.empty
          .recordActivity('2028-02-28')
          .recordActivity('2028-02-29')
          .recordActivity('2028-03-01');
      expect(s.current, 3);
    });

    test('a timestamp from the server still counts as the same day', () {
      const s = StreakState(
        current: 3,
        longest: 3,
        lastActiveDay: '2026-11-26T00:00:00+00:00',
      );
      expect(s.isActiveOn('2026-11-26'), isTrue);
      expect(s.recordActivity('2026-11-26'), s);
      final next = s.recordActivity('2026-11-27');
      expect(next.current, 4);
      expect(next.lastActiveDay, '2026-11-27');
    });

    test('a date with a zero streak does not block today', () {
      const s = StreakState(current: 0, longest: 4, lastActiveDay: '2026-11-26');
      expect(s.isActiveOn('2026-11-26'), isFalse);
      final next = s.recordActivity('2026-11-26');
      expect(next.current, 1);
      expect(next.longest, 4);
    });

    test('a far-future last day (wrong clock) does not freeze the streak', () {
      const s = StreakState(current: 9, longest: 9, lastActiveDay: '2030-01-01');
      expect(s.displayOn('2026-11-26'), 0);
      final next = s.recordActivity('2026-11-26');
      expect(next.current, 1);
      expect(next.longest, 9);
      expect(next.lastActiveDay, '2026-11-26');
    });
  });

  group('StreakState.displayOn', () {
    const s = StreakState(current: 4, longest: 9, lastActiveDay: '2026-11-26');

    test('shows the streak on the active day and the day after', () {
      expect(s.displayOn('2026-11-26'), 4);
      expect(s.displayOn('2026-11-27'), 4);
    });

    test('shows 0 after a fully missed day', () {
      expect(s.displayOn('2026-11-28'), 0);
      expect(s.displayOn('2027-01-01'), 0);
    });

    test('never active shows 0', () {
      expect(StreakState.empty.displayOn('2026-11-26'), 0);
    });

    test('never shows a negative number', () {
      const bad =
          StreakState(current: -3, longest: 0, lastActiveDay: '2026-11-26');
      expect(bad.displayOn('2026-11-26'), 0);
    });
  });

  group('StreakState.merge', () {
    test('most recent activity wins, longest is the max', () {
      const local =
          StreakState(current: 2, longest: 2, lastActiveDay: '2026-11-26');
      const remote =
          StreakState(current: 7, longest: 12, lastActiveDay: '2026-11-20');
      final m = StreakState.merge(local, remote);
      expect(m.current, 2);
      expect(m.longest, 12);
      expect(m.lastActiveDay, '2026-11-26');
      expect(StreakState.merge(remote, local), m);
    });

    test('a copy with no date only contributes its longest', () {
      const remote = StreakState(current: 5, longest: 8);
      const local =
          StreakState(current: 1, longest: 1, lastActiveDay: '2026-11-26');
      final m = StreakState.merge(local, remote);
      expect(m.current, 1);
      expect(m.longest, 8);
      expect(m.lastActiveDay, '2026-11-26');
    });

    test('fresh install restores the server streak', () {
      const remote =
          StreakState(current: 5, longest: 8, lastActiveDay: '2026-11-25');
      final m = StreakState.merge(StreakState.empty, remote);
      expect(m, remote);
      expect(m.displayOn('2026-11-26'), 5);
    });

    test('record on a fresh install joins the server run', () {
      const remote =
          StreakState(current: 5, longest: 8, lastActiveDay: '2026-11-25');
      final local = StreakState.empty.recordActivity('2026-11-26');
      final m = StreakState.merge(local, remote);
      expect(m.current, 6);
      expect(m.longest, 8);
      expect(m.lastActiveDay, '2026-11-26');
      expect(StreakState.merge(remote, local), m);
    });

    test('overlapping runs join, separated runs do not', () {
      const local =
          StreakState(current: 3, longest: 3, lastActiveDay: '2026-11-26');
      const overlapping =
          StreakState(current: 10, longest: 10, lastActiveDay: '2026-11-24');
      expect(StreakState.merge(local, overlapping).current, 12);
      expect(StreakState.merge(local, overlapping).longest, 12);

      const separated =
          StreakState(current: 10, longest: 10, lastActiveDay: '2026-11-22');
      expect(StreakState.merge(local, separated).current, 3);
      expect(StreakState.merge(local, separated).longest, 10);
    });

    test('same day on both copies keeps the larger streak', () {
      const a = StreakState(current: 1, longest: 1, lastActiveDay: '2026-11-26');
      const b = StreakState(current: 5, longest: 5, lastActiveDay: '2026-11-26');
      expect(StreakState.merge(a, b), b);
      expect(StreakState.merge(b, a), b);
      expect(StreakState.merge(a, a), a);
    });

    test('a wrong-clock copy from the future loses when today is known', () {
      const good =
          StreakState(current: 40, longest: 40, lastActiveDay: '2026-11-26');
      const future =
          StreakState(current: 1, longest: 1, lastActiveDay: '2030-01-01');
      final m = StreakState.merge(good, future, today: '2026-11-26');
      expect(m.current, 40);
      expect(m.longest, 40);
      expect(m.lastActiveDay, '2026-11-26');
    });

    test('a dated copy with a zero streak does not win', () {
      const zero = StreakState(current: 0, longest: 0, lastActiveDay: '2026-11-26');
      const real =
          StreakState(current: 5, longest: 8, lastActiveDay: '2026-11-25');
      expect(StreakState.merge(zero, real), real);
    });

    test('the result always carries a plain yyyy-MM-dd day', () {
      const iso = StreakState(
        current: 2,
        longest: 2,
        lastActiveDay: '2026-11-26T09:00:00Z',
      );
      final m = StreakState.merge(iso, StreakState.empty);
      expect(m.lastActiveDay, '2026-11-26');
      expect(m.current, 2);
    });

    test('two empty copies stay empty', () {
      expect(StreakState.merge(StreakState.empty, StreakState.empty),
          StreakState.empty);
    });
  });
}
