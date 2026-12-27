import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_api_service.dart';

/// Read from the actual source, including when a remote control skips an ayah
/// or a single-item repeat queue has an index of zero.
typedef Recitation = ({
  int surahId,
  String name,
  int ayah,
  String reciter,
  bool playing,
  bool started,
  bool hasNext,
  bool hasPrevious,
});

class QuranAudioService {
  QuranAudioService._() {
    _sequence = player.sequenceStateStream.listen((_) => _publish());
    _state = player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        unawaited(_finished());
      } else {
        _publish();
      }
    });
    _errors = player.errorStream.listen((_) {
      // Never let an error in a preload or an old request restart playback.
      if (!player.playing || _stopping) return;
      if (player.hasNext) {
        unawaited(player.seekToNext().catchError((Object _) => stop()));
      } else {
        unawaited(stop());
      }
    });
  }
  static final instance = QuranAudioService._();
  static const _kReciterKey = 'quran_audio_reciter_id';
  static const defaultReciterId = 7;
  static const artworkAsset = 'assets/icons/Deenified_Icon.png';

  final player = AudioPlayer();
  late final StreamSubscription<SequenceState> _sequence;
  late final StreamSubscription<PlayerState> _state;
  late final StreamSubscription<PlayerException> _errors;
  final _nowPlaying = ValueNotifier<Recitation?>(null);
  ValueListenable<Recitation?> get nowPlaying => _nowPlaying;

  int _operation = 0;
  bool _stopping = false;
  bool _started = false;
  int _repeatsRemaining = 0;
  int? _currentSurahId;
  int? _reciterId;
  bool _queueLoaded = false;
  List<VerseAudio> _verses = [];
  String _reciter = 'Reciter';
  final _names = <int, String>{};
  late final Future<Uri?> _artwork = _prepareArtwork();

  void _publish() {
    final item = player.sequenceState.currentSource?.tag;
    if (_stopping ||
        item is! MediaItem ||
        player.processingState == ProcessingState.idle ||
        player.processingState == ProcessingState.completed) {
      _nowPlaying.value = null;
      return;
    }
    if (player.playing) _started = true;
    _nowPlaying.value = (
      surahId: item.extras!['surah'] as int,
      name: item.album!,
      ayah: item.extras!['ayah'] as int,
      reciter: item.artist!,
      playing: player.playing,
      started: _started,
      hasNext: player.sequence.length > 1 && player.hasNext,
      hasPrevious: player.sequence.length > 1 && player.hasPrevious,
    );
  }

  Future<void> _finished() async {
    if (_stopping || player.processingState != ProcessingState.completed) {
      return;
    }
    if (_repeatsRemaining > 0) {
      _repeatsRemaining--;
      final operation = _operation;
      await player.seek(Duration.zero);
      if (operation == _operation && player.playing) await player.play();
    } else {
      await stop();
    }
  }

  // audio_service passes file artwork to Apple's MPNowPlayingInfoCenter.
  Future<Uri?> _prepareArtwork() async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/deenified-recitation.png');
      final data = await rootBundle.load(artworkAsset);
      await file.writeAsBytes(Uint8List.sublistView(data));
      return file.uri;
    } catch (_) {
      // Artwork is optional, even if the cache is unavailable.
      return null;
    }
  }

  Future<int> getSelectedReciterId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kReciterKey) ?? defaultReciterId;
  }

  Future<void> setSelectedReciterId(int id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kReciterKey, id);
    await stop();
    _verses = [];
    _reciterId = null;
    _currentSurahId = null;
  }

  Future<String> _reciterName(int id) async {
    try {
      final reciters = await QuranApiService.instance.getReciters();
      return reciters.firstWhere((r) => r.id == id).reciterName;
    } catch (_) {
      return id == defaultReciterId ? 'Mishari Rashid al-Afasy' : 'Reciter $id';
    }
  }

  Future<bool> _loadVerses(int surah, int operation) async {
    final id = await getSelectedReciterId();
    if (operation != _operation) return false;
    if (_currentSurahId == surah && _reciterId == id && _verses.isNotEmpty) {
      return true;
    }
    final (verses, reciter) = await (
      QuranApiService.instance.getVerseAudios(id, surah),
      _reciterName(id),
    ).wait;
    if (operation != _operation) return false;
    if (verses.isEmpty) throw StateError('No audio for this surah');
    _queueLoaded = false;
    _verses = verses;
    _currentSurahId = surah;
    _reciterId = id;
    _reciter = reciter;
    return true;
  }

  AudioSource _source(VerseAudio verse, Uri? art, {bool loop = false}) {
    final surah = _currentSurahId!;
    final name = _names[surah] ?? 'Surah $surah';
    final ayah = verse.verseNumber;
    return AudioSource.uri(
      Uri.parse(verse.audioUrl),
      tag: MediaItem(
        id: '${_reciterId}_${verse.verseKey}${loop ? "_loop" : ""}',
        extras: {'surah': surah, 'ayah': ayah},
        album: name,
        title: '$name · Ayah $ayah${loop ? " · Loop" : ""}',
        artist: _reciter,
        artUri: art,
      ),
    );
  }

  Future<bool> _loadQueue(int surah, int operation) async {
    if (!await _loadVerses(surah, operation)) return false;
    if (_queueLoaded) return true;
    final art = await _artwork;
    if (operation != _operation) return false;
    await player.setAudioSources([for (final v in _verses) _source(v, art)]);
    if (operation != _operation) return false;
    _queueLoaded = true;
    return true;
  }

  /// A paused recitation is still in use. Opening another chapter must not
  /// replace it or seek away from the listener's exact position.
  Future<void> warmUp(int surahId, {int? fromAyah, String? name}) async {
    if (name != null) _names[surahId] = name;
    if (_started || player.playing) return;
    final operation = ++_operation;
    _stopping = false;
    try {
      if (!await _loadQueue(surahId, operation)) return;
      if (fromAyah != null && !player.playing && !_started) {
        final index = _verses.indexWhere((v) => v.verseNumber == fromAyah);
        if (index >= 0) await player.seek(Duration.zero, index: index);
      }
    } catch (_) {
      // A tap on Play will retry a failed preload.
    }
  }

  Future<void> playSurah(int surahId) => playFromVerse(surahId, 0);

  Future<void> playFromVerse(int surahId, int verseIndex) =>
      _play(surahId, verseIndex);

  Future<void> repeatVerse(int surahId, int verseIndex, int times) =>
      _play(surahId, verseIndex, repeats: times);

  Future<void> _play(int surah, int index, {int? repeats}) async {
    final operation = ++_operation;
    _stopping = false;
    _repeatsRemaining = 0;
    try {
      if (player.loopMode != LoopMode.off) {
        await player.setLoopMode(LoopMode.off);
      }
      if (repeats == null) {
        if (!await _loadQueue(surah, operation)) return;
        await player.seek(Duration.zero, index: index);
      } else {
        if (!await _loadVerses(surah, operation)) return;
        final art = await _artwork;
        if (operation != _operation) return;
        _queueLoaded = false;
        await player
            .setAudioSource(_source(_verses[index], art, loop: repeats < 0));
        if (operation != _operation) return;
        if (repeats < 0) {
          await player.setLoopMode(LoopMode.one);
        } else {
          _repeatsRemaining = repeats - 1;
        }
      }
      if (operation == _operation) await player.play();
    } catch (_) {
      if (operation == _operation) rethrow;
    }
  }

  int? playingAyah(int surahId) {
    final current = _nowPlaying.value;
    return current != null && current.surahId == surahId && current.playing
        ? current.ayah
        : null;
  }

  Stream<int?> playingAyahs(int surahId) => Stream<int?>.multi((events) {
        void emit() => events.add(playingAyah(surahId));
        _nowPlaying.addListener(emit);
        emit();
        events.onCancel = () => _nowPlaying.removeListener(emit);
      }).distinct();

  Future<void> pause() => player.pause();
  Future<void> resume() => player.play();
  Future<void> next() => player.seekToNext();
  Future<void> previous() => player.seekToPrevious();

  Future<void> stop() async {
    final operation = ++_operation;
    _stopping = true;
    _started = false;
    _repeatsRemaining = 0;
    _queueLoaded = false;
    _nowPlaying.value = null;
    await player.stop();
    if (operation != _operation) return;
    if (player.loopMode != LoopMode.off) await player.setLoopMode(LoopMode.off);
    final session = await AudioSession.instance;
    if (operation != _operation) return;
    await session.setActive(false,
        avAudioSessionSetActiveOptions:
            AVAudioSessionSetActiveOptions.notifyOthersOnDeactivation);
  }

  void dispose() {
    _sequence.cancel();
    _state.cancel();
    _errors.cancel();
    _nowPlaying.dispose();
    player.dispose();
  }
}
