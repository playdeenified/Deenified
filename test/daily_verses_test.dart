import 'package:deenified/core/constants/daily_verses.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('verse list is well formed', () {
    expect(dailyVerses.length, greaterThanOrEqualTo(30));
    final refs = <String>{};
    for (final v in dailyVerses) {
      expect(v.arabic.trim(), isNotEmpty);
      expect(v.translation.trim(), isNotEmpty);
      // Hizb marks are mushaf page-division signs, not part of the ayah.
      expect(v.arabic.contains('\u06DE'), isFalse);
      expect(RegExp(r'[.?!]$').hasMatch(v.translation), isTrue);
      expect(v.surah.trim(), isNotEmpty);
      expect(RegExp(r'^\d{1,3}:\d{1,3}$').hasMatch(v.reference), isTrue);
      expect(refs.add(v.reference), isTrue, reason: 'duplicate ${v.reference}');
      expect(v.source, '${v.surah} · ${v.reference}');
    }
  });

  test('same verse all day', () {
    final morning = verseOfTheDay(DateTime(2026, 11, 26, 0, 0, 1));
    final night = verseOfTheDay(DateTime(2026, 11, 26, 23, 59, 59));
    expect(night.reference, morning.reference);
  });

  test('changes every single day for two years, including DST days', () {
    var day = DateTime(2026, 1, 1, 12);
    var previous = verseOfTheDay(day);
    for (var i = 0; i < 730; i++) {
      day = DateTime(day.year, day.month, day.day + 1, 12);
      final current = verseOfTheDay(day);
      expect(current.reference, isNot(previous.reference),
          reason: 'repeated on $day');
      previous = current;
    }
  });

  test('changes exactly at local midnight', () {
    final before = verseOfTheDay(DateTime(2026, 11, 26, 23, 59, 59));
    final after = verseOfTheDay(DateTime(2026, 11, 27, 0, 0, 0));
    expect(after.reference, isNot(before.reference));
  });

  test('cycles through every verse before repeating', () {
    final seen = <String>{};
    var day = DateTime(2026, 6, 1, 12);
    for (var i = 0; i < dailyVerses.length; i++) {
      seen.add(verseOfTheDay(day).reference);
      day = DateTime(day.year, day.month, day.day + 1, 12);
    }
    expect(seen.length, dailyVerses.length);
  });

  test('works for dates before the epoch anchor', () {
    expect(() => verseOfTheDay(DateTime(2001, 3, 4)), returnsNormally);
  });
}
