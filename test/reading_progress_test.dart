import 'package:deenified/providers/reading_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const manual = ReadingPlace(
      surahId: 2, name: 'Al-Baqarah', ayah: 14, top: -82.5, expanded: [12, 14]);
  const audio =
      ReadingPlace(surahId: 2, name: 'Al-Baqarah', ayah: 101, listening: true);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ReadingProgress> load(String user) async {
    final value = ReadingProgress(user);
    addTearDown(value.dispose);
    await value.ready;
    return value;
  }

  test(
      'an interruption keeps the previous bookmark and a separate recovery point',
      () async {
    final first = await load('a');
    expect(first.last, isNull);
    expect(await first.finish(manual, save: true), isTrue);
    await first.checkpoint(audio);
    final restored = await load('a');
    expect(restored.last!.toJson(), manual.toJson());
    expect(restored.takeRecovery()!.toJson(), audio.toJson());
    expect(restored.takeRecovery(), isNull);
    final other = await load('b');
    expect(other.last, isNull);
    expect(other.takeRecovery(), isNull);
  });

  test(
      'a confirmed decision supersedes queued checkpoints, discard keeps only the Surah',
      () async {
    final progress = await load('a');
    await Future.wait([
      progress.checkpoint(manual),
      progress.checkpoint(audio),
      progress.finish(audio, save: true),
    ]);
    final saved = await load('a');
    expect(saved.last!.toJson(), audio.toJson());
    expect(saved.takeRecovery(), isNull);
    await saved.checkpoint(manual);
    await saved.finish(manual, save: false);
    final declined = await load('a');
    expect(declined.last!.toJson(), {'surah': 2, 'name': 'Al-Baqarah'});
    expect(declined.takeRecovery(), isNull);
  });

  test('invalid or stale device data does not block reading', () async {
    SharedPreferences.setMockInitialValues({'reader.progress.v1.a': '{broken'});
    final restored = await load('a');
    expect(restored.last, isNull);
    expect(restored.takeRecovery(), isNull);
    expect(ReadingPlace.decode({'surah': 200, 'name': 'bad'}), isNull);
    expect(
        ReadingPlace.decode({'surah': 2, 'name': 'Al-Baqarah', 'ayah': 0})!
            .ayah,
        isNull);
  });
}
