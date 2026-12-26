import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_api_service.dart';

/// Singleton audio service for Quran surah recitation.
///
/// Wraps an [AudioPlayer] with a queue of per-verse MP3s pulled from
/// quran.com. Exposes streams the UI can listen to for
/// "current verse" highlighting and persists the user's reciter choice.
class QuranAudioService {
  QuranAudioService._() {
    // If a single verse fails to load (CDN 404, transient network blip),
    // just_audio surfaces it through playbackEventStream.onError and the
    // player stalls. We auto-advance to the next verse so the queue keeps
    // moving instead of going silent for the rest of the surah.
    player.playbackEventStream.listen(
      (_) {},
      onError: (Object _, StackTrace __) async {
        final next = player.nextIndex;
        if (next == null) return;
        try {
          await player.seekToNext();
          await player.play();
        } catch (_) {
          // best-effort — if even seekToNext fails, give up silently
        }
      },
    );
  }
  static final instance = QuranAudioService._();

  static const _kReciterKey = 'quran_audio_reciter_id';

  /// Mishary Rashid al-`Afasy — the de facto default on Quran.com / Quran app.
  static const int defaultReciterId = 7;

  final AudioPlayer player = AudioPlayer();

  int? _currentSurahId;
  int? get currentSurahId => _currentSurahId;

  int _loadedForReciterId = -1;
  bool _queueLoaded = false;

  List<VerseAudio> _verses = [];
  List<VerseAudio> get verses => _verses;

  String _currentReciterName = 'Reciter';
  String _currentSurahName = 'Surah';

  /// Optional surah display name set by the screen before playback so the
  /// lock-screen notification can show "Al-Fatihah" instead of "Surah 1".
  void setSurahDisplayName(String name) {
    _currentSurahName = name;
  }

  StreamSubscription<int?>? _stopAfterSub;
  StreamSubscription<PlayerState>? _repeatSub;
  int _repeatCount = 0;
  int _repeatTarget = 0;

  Future<int> getSelectedReciterId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kReciterKey) ?? defaultReciterId;
  }

  Future<void> setSelectedReciterId(int id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kReciterKey, id);
    await stop();
    _queueLoaded = false;
    _verses = [];
    _loadedForReciterId = -1;
    _currentSurahId = null;
  }

  /// Load the full surah as a concatenated queue (one audio source per ayah).
  /// Cheap if already loaded for the same surah+reciter.
  Future<void> _ensureQueueLoaded(int surahId) async {
    final reciterId = await getSelectedReciterId();
    if (_queueLoaded &&
        _currentSurahId == surahId &&
        _loadedForReciterId == reciterId) {
      return;
    }
    _verses = await QuranApiService.instance.getVerseAudios(reciterId, surahId);
    _currentSurahId = surahId;
    _loadedForReciterId = reciterId;
    await _refreshReciterName(reciterId);
    final sources = _verses
        .map<AudioSource>(
          (v) => AudioSource.uri(
            Uri.parse(v.audioUrl),
            tag: MediaItem(
              id: '${reciterId}_${v.verseKey}',
              extras: {'surah': surahId, 'ayah': v.verseNumber},
              album: _currentSurahName,
              title: 'Verse ${v.verseNumber}',
              artist: _currentReciterName,
            ),
          ),
        )
        .toList();
    await player.setAudioSources(sources);
    _queueLoaded = true;
  }

  Future<void> _refreshReciterName(int reciterId) async {
    try {
      final reciters = await QuranApiService.instance.getReciters();
      final match = reciters.firstWhere(
        (r) => r.id == reciterId,
        orElse: () => Reciter(id: reciterId, reciterName: 'Reciter $reciterId'),
      );
      _currentReciterName = match.reciterName;
    } catch (_) {
      _currentReciterName = 'Reciter';
    }
  }

  /// Pre-load the full audio queue for a surah WITHOUT starting playback.
  ///
  /// Called from `SurahReaderScreen.initState` so that by the time the user
  /// taps play, the verse-list fetch + `setAudioSources` round-trip is
  /// already done and just_audio has begun buffering the first MP3. Result:
  /// playback starts the moment they tap, instead of after a 1–3 s round-trip
  /// to api.quran.com. No-op if already loaded for this surah+reciter, and
  /// silently swallows errors (real errors surface on the actual play call).
  Future<void> warmUp(int surahId, {int? fromAyah}) async {
    try {
      // Never replace a playing queue just because another reader was opened.
      if (player.playing) {
        if (player.processingState != ProcessingState.completed) return;
        // just_audio can still report playing after the last item finishes.
        // Loading the bookmarked queue must not start recitation on its own.
        await player.pause();
      }
      await _ensureQueueLoaded(surahId);
      if (fromAyah != null &&
          _queueLoaded &&
          _currentSurahId == surahId &&
          !player.playing) {
        final index =
            _verses.indexWhere((verse) => verse.verseNumber == fromAyah);
        if (index >= 0) {
          await player.seek(Duration.zero, index: index);
        }
      }
    } catch (_) {
      // Best-effort prefetch — don't disturb the UI if it fails.
    }
  }

  /// Load just the verse list (without setting up the queue) — used by
  /// [repeatVerse] which sets a single-source URL instead.
  Future<void> _ensureVerseList(int surahId) async {
    final reciterId = await getSelectedReciterId();
    if (_currentSurahId == surahId &&
        _loadedForReciterId == reciterId &&
        _verses.isNotEmpty) {
      return;
    }
    _verses = await QuranApiService.instance.getVerseAudios(reciterId, surahId);
    _currentSurahId = surahId;
    _loadedForReciterId = reciterId;
    await _refreshReciterName(reciterId);
  }

  /// Play the entire surah from verse 1.
  Future<void> playSurah(int surahId) async {
    await _cancelExtras();
    await _ensureQueueLoaded(surahId);
    await player.setLoopMode(LoopMode.off);
    await player.seek(Duration.zero, index: 0);
    await player.play();
  }

  /// Play from a specific verse and continue through the rest of the surah.
  Future<void> playFromVerse(int surahId, int verseIndex) async {
    await _cancelExtras();
    await _ensureQueueLoaded(surahId);
    await player.setLoopMode(LoopMode.off);
    await player.seek(Duration.zero, index: verseIndex);
    await player.play();
  }

  /// Play exactly one verse, then stop.
  Future<void> playOneVerse(int surahId, int verseIndex) async {
    await repeatVerse(surahId, verseIndex, 1);
  }

  /// Repeat a single verse [times] times. Pass -1 for infinite repeat.
  Future<void> repeatVerse(int surahId, int verseIndex, int times) async {
    await _cancelExtras();
    await _ensureVerseList(surahId);
    if (verseIndex < 0 || verseIndex >= _verses.length) return;

    final v = _verses[verseIndex];
    final reciterId = _loadedForReciterId;
    final source = AudioSource.uri(
      Uri.parse(v.audioUrl),
      tag: MediaItem(
        id: '${reciterId}_${v.verseKey}_loop',
        extras: {'surah': surahId, 'ayah': v.verseNumber},
        album: _currentSurahName,
        title: times < 0
            ? 'Verse ${v.verseNumber} · Loop'
            : 'Verse ${v.verseNumber}',
        artist: _currentReciterName,
      ),
    );
    await player.setAudioSource(source);
    // We've switched to a single-source player; mark the queue as stale.
    _queueLoaded = false;

    if (times < 0) {
      await player.setLoopMode(LoopMode.one);
    } else if (times == 1) {
      await player.setLoopMode(LoopMode.off);
    } else {
      await player.setLoopMode(LoopMode.off);
      _repeatCount = 1;
      _repeatTarget = times;
      _repeatSub = player.playerStateStream.listen((state) async {
        if (state.processingState == ProcessingState.completed) {
          if (_repeatCount < _repeatTarget) {
            _repeatCount++;
            await player.seek(Duration.zero);
            await player.play();
          } else {
            await _cancelExtras();
          }
        }
      });
    }
    await player.play();
  }

  // A repeated ayah is a one-item queue, so index zero may be any ayah.
  int? currentAyah(int surahId) {
    final item = player.sequenceState.currentSource?.tag;
    if (item is! MediaItem || item.extras?['surah'] != surahId) return null;
    return item.extras?['ayah'] as int?;
  }

  int? playingAyah(int surahId) {
    if (!player.playing ||
        player.processingState == ProcessingState.idle ||
        player.processingState == ProcessingState.completed) {
      return null;
    }
    return currentAyah(surahId);
  }

  Stream<int?> playingAyahs(int surahId) => Stream<int?>.multi((events) {
        void emit(Object? _) => events.add(playingAyah(surahId));
        final queue = player.sequenceStateStream.listen(emit);
        final playback = player.playerStateStream.listen(emit);
        events.onCancel = () async {
          await queue.cancel();
          await playback.cancel();
        };
      }).distinct();

  Future<void> pause() => player.pause();
  Future<void> resume() => player.play();

  Future<void> stop() async {
    await _cancelExtras();
    await player.stop();
  }

  Future<void> _cancelExtras() async {
    await _stopAfterSub?.cancel();
    _stopAfterSub = null;
    await _repeatSub?.cancel();
    _repeatSub = null;
    if (player.loopMode != LoopMode.off) {
      await player.setLoopMode(LoopMode.off);
    }
  }

  void dispose() {
    _stopAfterSub?.cancel();
    _repeatSub?.cancel();
    player.dispose();
  }
}
