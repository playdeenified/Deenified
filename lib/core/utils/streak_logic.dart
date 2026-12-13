/// Pure day + streak helpers.
///
/// No Flutter or plugin imports, so everything here is unit-testable with
/// plain `flutter test` (see test/streak_logic_test.dart).
library;

/// A stored "last active" day more than this many days in the future can't
/// be explained by travel across time zones — it means the device clock was
/// wrong when it was written, so it is ignored.
const int _maxClockSkewDays = 2;

final RegExp _dayKeyPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?![0-9])');

/// `yyyy-MM-dd` for the calendar day of [d], in whatever zone [d] is in
/// (callers pass `DateTime.now()`, i.e. device local time).
String dayKey(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

/// Parses a `yyyy-MM-dd` key into a UTC-midnight [DateTime].
///
/// Also accepts longer ISO strings (`2026-11-26T08:00:00Z`) by reading only
/// the date part. Returns null for anything that isn't a real date.
DateTime? parseDayKey(String? key) {
  if (key == null) return null;
  final match = _dayKeyPattern.firstMatch(key);
  if (match == null) return null;
  final y = int.parse(match.group(1)!);
  final m = int.parse(match.group(2)!);
  final d = int.parse(match.group(3)!);
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final date = DateTime.utc(y, m, d);
  // Reject overflow dates like 2026-02-31 (DateTime would roll them forward).
  if (date.year != y || date.month != m || date.day != d) return null;
  return date;
}

/// Whole calendar days from [fromKey] to [toKey] (positive when [toKey] is
/// later). Null if either key is missing or invalid.
///
/// Uses UTC-midnight dates, so daylight-saving changes never produce an
/// off-by-one.
int? daysBetweenDayKeys(String? fromKey, String? toKey) {
  final from = parseDayKey(fromKey);
  final to = parseDayKey(toKey);
  if (from == null || to == null) return null;
  return to.difference(from).inDays;
}

/// A user's streak: consecutive calendar days with activity.
class StreakState {
  const StreakState({
    this.current = 0,
    this.longest = 0,
    this.lastActiveDay,
  });

  static const empty = StreakState();

  /// Streak length as of [lastActiveDay]. May be stale — use [displayOn].
  final int current;

  /// Best streak ever reached.
  final int longest;

  /// `yyyy-MM-dd` of the last day that counted, or null if never active.
  final String? lastActiveDay;

  /// Days from [lastActiveDay] to [today]. Null if never active, or if the
  /// stored day is implausibly far in the future (wrong device clock).
  int? _gapTo(String today) {
    final gap = daysBetweenDayKeys(lastActiveDay, today);
    if (gap == null || gap < -_maxClockSkewDays) return null;
    return gap;
  }

  /// Whether [today] has already been counted.
  bool isActiveOn(String today) =>
      current > 0 && daysBetweenDayKeys(lastActiveDay, today) == 0;

  /// The streak to show on [today].
  ///
  /// The streak is alive if the user was last active today or yesterday
  /// (they still have today to extend it). After a fully missed day it is 0.
  int displayOn(String today) {
    final gap = _gapTo(today);
    if (gap == null || gap > 1 || current < 0) return 0;
    return current;
  }

  /// The state after the user is active on [today].
  ///
  /// * already counted today      -> unchanged
  /// * last active yesterday      -> streak + 1
  /// * missed a day / first ever  -> streak restarts at 1
  /// * last active a day or two "in the future" (time zone or clock moved
  ///   backwards)                 -> unchanged, never punish the user
  StreakState recordActivity(String today) {
    final todayDate = parseDayKey(today);
    if (todayDate == null) return this;

    final gap = _gapTo(today);
    if (gap != null && gap <= 0 && current > 0) return this;

    final base = current < 0 ? 0 : current;
    final next = gap == 1 ? base + 1 : 1;
    return StreakState(
      current: next,
      longest: next > longest ? next : longest,
      lastActiveDay: dayKey(todayDate),
    );
  }

  /// Combines two copies of the same user's streak (this device and the
  /// server). The copy with the most recent activity wins; `longest` is the
  /// best value either copy has seen.
  ///
  /// If the older copy's run ends inside, or the day before, the newer copy's
  /// run, the two are one unbroken run and are joined. Example: a fresh
  /// install records today (1, today) while the server still has
  /// (5, yesterday) -> 6.
  ///
  /// Pass [today] so a copy dated implausibly far in the future (written
  /// while a device clock was wrong) can't pin the streak.
  static StreakState merge(StreakState a, StreakState b, {String? today}) {
    final todayDate = parseDayKey(today);

    // A copy only has a say in `current` if it holds a real run with a
    // believable date.
    DateTime? usableDate(StreakState s) {
      if (s.current <= 0) return null;
      final date = parseDayKey(s.lastActiveDay);
      if (date == null) return null;
      if (todayDate != null &&
          date.difference(todayDate).inDays > _maxClockSkewDays) {
        return null;
      }
      return date;
    }

    final aDate = usableDate(a);
    final bDate = usableDate(b);

    var current = 0;
    DateTime? lastDate;

    if (aDate != null || bDate != null) {
      final bool aWins;
      if (bDate == null) {
        aWins = true;
      } else if (aDate == null) {
        aWins = false;
      } else if (aDate.isAtSameMomentAs(bDate)) {
        aWins = a.current >= b.current;
      } else {
        aWins = aDate.isAfter(bDate);
      }

      final winner = aWins ? a : b;
      final loser = aWins ? b : a;
      final winnerDate = aWins ? aDate! : bDate!;
      final loserDate = aWins ? bDate : aDate;

      current = winner.current;
      lastDate = winnerDate;

      if (loserDate != null) {
        final gap = winnerDate.difference(loserDate).inDays;
        if (gap > 0 && gap <= current && loser.current + gap > current) {
          current = loser.current + gap;
        }
      }
    }

    var longest = a.longest > b.longest ? a.longest : b.longest;
    for (final candidate in [a.current, b.current, current]) {
      if (candidate > longest) longest = candidate;
    }

    return StreakState(
      current: current,
      longest: longest,
      lastActiveDay: lastDate == null ? null : dayKey(lastDate),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is StreakState &&
      other.current == current &&
      other.longest == longest &&
      other.lastActiveDay == lastActiveDay;

  @override
  int get hashCode => Object.hash(current, longest, lastActiveDay);

  @override
  String toString() =>
      'StreakState(current: $current, longest: $longest, '
      'lastActiveDay: $lastActiveDay)';
}
