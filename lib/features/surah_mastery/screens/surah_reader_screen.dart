import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../core/router/app_router.dart';
import '../../../providers/reading_progress.dart';
import '../../../services/quran_api_service.dart';
import '../../../services/quran_audio_service.dart';
import '../../../services/surah_settings_service.dart';
import '../widgets/reading_viewport.dart';
import '../widgets/reciter_picker_sheet.dart';
import '../widgets/surah_settings_sheet.dart';
import '../widgets/tajweed_text.dart';

final readerAudioProvider = Provider((ref) => QuranAudioService.instance);
final readerApiProvider = Provider((ref) => QuranApiService.instance);

/// Full Surah reading screen with Arabic text, translation,
/// expandable word-by-word breakdowns, and reciter audio playback.
class SurahReaderScreen extends ConsumerStatefulWidget {
  final int surahId;
  final String surahName;
  final ReaderLaunch? launch;

  const SurahReaderScreen({
    super.key,
    required this.surahId,
    required this.surahName,
    this.launch,
  });

  @override
  ConsumerState<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends ConsumerState<SurahReaderScreen> {
  late Future<List<QuranVerse>> _versesFuture;
  final Set<int> _expandedVerses = {};
  final _viewport = GlobalKey<ReadingViewportState>();
  late final ReadingProgress _progress;
  late final QuranAudioService _audio;
  late final QuranApiService _api;
  late final StreamSubscription<int?> _playback;
  late final AppLifecycleListener _lifecycle;
  Timer? _checkpointTimer;
  int? _activeAyah;
  bool _loaded = false;
  bool _asking = false;
  bool _closing = false;
  bool _dirty = true;
  bool _promptOnReturn = false;
  ReadingPlace? _recovery;

  // Per-verse repeat cycle state. Only one verse is "active" at a time —
  // tapping the repeat-cycle icon advances through:
  //   idle → 1× → 2× → 3× → ∞ → idle (stops)
  int? _activeRepeatVerseIndex;
  int _activeRepeatCount = 0; // 0 = idle, 1/2/3 = count, -1 = infinite

  String? _selectedReciterName;

  @override
  void initState() {
    super.initState();
    _progress = ref.read(readingProgressProvider);
    _audio = ref.read(readerAudioProvider);
    _api = ref.read(readerApiProvider);
    final launch = widget.launch;
    _expandedVerses.addAll(launch?.place.expanded ?? const []);
    _recovery = launch?.recover == true ? launch!.place : null;
    _promptOnReturn = _recovery != null;
    _versesFuture = _loadVerses();
    _audio.setSurahDisplayName(widget.surahName);
    _playback = _audio.playingAyahs(widget.surahId).listen(_onPlayback);
    _audio.warmUp(widget.surahId,
        fromAyah: launch == null ? null : launch.place.ayah ?? 1);
    _refreshSelectedReciterName();
    _lifecycle = AppLifecycleListener(
      onInactive: _checkpoint,
      onHide: _onBackground,
      onPause: _onBackground,
      onResume: _showReturnPrompt,
    );
    SurahSettingsService.instance.addListener(_onSettingsChanged);
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refreshSelectedReciterName() async {
    try {
      final id = await _audio.getSelectedReciterId();
      final reciters = await _api.getReciters();
      final match = reciters.firstWhere(
        (r) => r.id == id,
        orElse: () => Reciter(id: id, reciterName: 'Reciter $id'),
      );
      if (mounted) setState(() => _selectedReciterName = match.reciterName);
    } catch (_) {
      // Best-effort — fine if it fails (e.g. offline)
    }
  }

  @override
  void dispose() {
    // Note: we intentionally do NOT stop playback here — background audio is
    // enabled, so leaving this screen (or backgrounding the app) should not
    // silence the recitation. The user stops it from the playback bar or
    // the lock-screen controls.
    SurahSettingsService.instance.removeListener(_onSettingsChanged);
    _lifecycle.dispose();
    _checkpointTimer?.cancel();
    _playback.cancel();
    super.dispose();
  }

  Future<void> _openReciterPicker() async {
    final pickedId = await showReciterPickerSheet(context);
    if (pickedId != null) {
      await _refreshSelectedReciterName();
      // Prefetch with the new reciter so the next play tap is instant.
      _audio.warmUp(widget.surahId);
    }
  }

  Future<void> _playWholeSurah() async {
    HapticFeedback.lightImpact();
    setState(() {
      _activeRepeatVerseIndex = null;
      _activeRepeatCount = 0;
    });
    try {
      await _audio.playSurah(widget.surahId);
    } catch (_) {
      _showAudioError();
    }
  }

  /// Per-verse repeat-cycle: advance through idle → 1 → 2 → 3 → ∞ → idle.
  Future<void> _cycleRepeat(int verseIndex) async {
    HapticFeedback.lightImpact();
    int nextCount;
    if (_activeRepeatVerseIndex != verseIndex) {
      // First tap on a fresh verse — start at "play once".
      nextCount = 1;
    } else {
      switch (_activeRepeatCount) {
        case 1:
          nextCount = 2;
          break;
        case 2:
          nextCount = 3;
          break;
        case 3:
          nextCount = -1; // ∞
          break;
        case -1:
        default:
          nextCount = 0; // stop
          break;
      }
    }

    setState(() {
      _activeRepeatVerseIndex = nextCount == 0 ? null : verseIndex;
      _activeRepeatCount = nextCount;
    });

    try {
      if (nextCount == 0) {
        await _audio.stop();
      } else {
        await _audio.repeatVerse(widget.surahId, verseIndex, nextCount);
      }
    } catch (_) {
      _showAudioError();
    }
  }

  Future<void> _playFromVerse(int verseIndex) async {
    HapticFeedback.lightImpact();
    setState(() {
      _activeRepeatVerseIndex = null;
      _activeRepeatCount = 0;
    });
    try {
      await _audio.playFromVerse(widget.surahId, verseIndex);
    } catch (_) {
      _showAudioError();
    }
  }

  Future<void> _showRepeatSheet(int verseIndex, int verseNumber) async {
    HapticFeedback.mediumImpact();
    final choice = await showModalBottomSheet<_RepeatChoice>(
      context: context,
      backgroundColor: AppColors.deepCharcoal,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => _RepeatOptionsSheet(verseNumber: verseNumber),
    );
    if (choice == null) return;
    try {
      if (choice.isPlayFromHere) {
        await _playFromVerse(verseIndex);
        return;
      }
      setState(() {
        _activeRepeatVerseIndex = verseIndex;
        _activeRepeatCount = choice.repeatCount;
      });
      await _audio.repeatVerse(widget.surahId, verseIndex, choice.repeatCount);
    } catch (_) {
      _showAudioError();
    }
  }

  Future<void> _onSettingsTap() async {
    HapticFeedback.lightImpact();
    await showSurahSettingsSheet(context);
  }

  void _showAudioError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not load audio. Check your connection.'),
        backgroundColor: AppColors.error,
      ),
    );
  }

  Future<List<QuranVerse>> _loadVerses() async {
    // Lay out the restored verse with the user's font settings from frame one.
    try {
      await SurahSettingsService.instance.ensureLoaded();
    } catch (_) {
      // Keep reading with the default font if preferences are unavailable.
    }
    return _api.getVersesByChapter(widget.surahId);
  }

  void _onPlayback(int? ayah) {
    if (!mounted || _activeAyah == ayah) return;
    setState(() => _activeAyah = ayah);
    if (ayah != null && _loaded && !_asking && !_closing) {
      _dirty = true;
      _viewport.currentState?.follow(ayah);
      _checkpoint();
    }
  }

  void _onReaderReady() {
    if (!mounted || _loaded || _closing) return;
    _loaded = true;
    if (_promptOnReturn) {
      _showReturnPrompt();
    } else {
      if (_activeAyah != null && widget.launch?.place.ayah == null) {
        _viewport.currentState?.follow(_activeAyah!);
      }
      _checkpoint();
    }
  }

  ReadingPlace _capture() {
    final playing = _audio.playingAyah(widget.surahId);
    final position = _viewport.currentState?.capture();
    final saved = widget.launch?.place;
    return ReadingPlace(
      surahId: widget.surahId,
      name: widget.surahName,
      ayah: playing ?? position?.ayah ?? saved?.ayah ?? 1,
      top: playing != null && playing != position?.ayah
          ? 0
          : position?.top ?? saved?.top ?? 0,
      expanded: _expandedVerses.toList(),
      listening: playing != null,
    );
  }

  void _moved() {
    if (!_loaded || _asking || _closing) return;
    _dirty = true;
    _checkpointTimer ??= Timer(const Duration(milliseconds: 250), _checkpoint);
  }

  void _checkpoint() {
    _checkpointTimer?.cancel();
    _checkpointTimer = null;
    if (!_loaded || !_dirty || _asking || _closing) return;
    unawaited(_progress.checkpoint(_capture()));
  }

  void _onBackground() {
    if (_closing || _asking || !_dirty) return;
    _promptOnReturn = true;
    _checkpoint();
  }

  void _showReturnPrompt() {
    if (!mounted ||
        !_loaded ||
        !_promptOnReturn ||
        _asking ||
        _closing ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _promptOnReturn = false;
    _askToSave(exit: false, recovered: _recovery);
    _recovery = null;
  }

  void _close() {
    _closing = true;
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _askToSave({required bool exit, ReadingPlace? recovered}) async {
    if (_asking || _closing) return;
    if (!_loaded || !_dirty) {
      if (exit) _close();
      return;
    }
    _checkpointTimer?.cancel();
    _checkpointTimer = null;
    _asking = true;
    final place = recovered ?? _capture();
    unawaited(_progress.checkpoint(place));
    final save = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: const Text('Do you want to save your progress?',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.2,
                color: AppColors.textPrimary)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${place.name} · Ayah ${place.ayah}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16, color: AppColors.textSecondary)),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.softGold,
                foregroundColor: AppColors.heroBlack,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save progress',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Don’t save progress',
                  style: TextStyle(color: AppColors.textSecondary))),
        ]),
        contentPadding: const EdgeInsets.fromLTRB(22, 12, 22, 10),
      ),
    );
    if (!mounted) return;
    if (save == null) {
      _asking = false;
      return;
    }
    final ok = await _progress.finish(place, save: save);
    if (!mounted) return;
    _asking = false;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Couldn’t update your reading progress. Please try again.')));
      return;
    }
    _dirty = false;
    if (exit) {
      _close();
    } else if (_activeAyah != null && _activeAyah != place.ayah) {
      _viewport.currentState?.follow(_activeAyah!);
      _moved();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _askToSave(exit: true);
      },
      child: _reader(context),
    );
  }

  Widget _reader(BuildContext context) {
    final tajweedOn = SurahSettingsService.instance.tajweedEnabled;
    final fontSize = SurahSettingsService.instance.arabicFontSize;
    return AppPage(
      appBar: AppBar(
        leading: CloseButton(onPressed: () => _askToSave(exit: true)),
        centerTitle: true,
        backgroundColor:
            previewAppStyle ? Colors.transparent : AppColors.richBlack,
        surfaceTintColor:
            previewAppStyle ? Colors.transparent : AppColors.richBlack,
        elevation: 0,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.surahName,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Surah ${widget.surahId} · Reading',
              style: const TextStyle(
                color: AppColors.metallicGold,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          _AppBarActionButton(
            icon: Icons.record_voice_over_rounded,
            tooltip: 'Choose Reciter',
            onTap: _openReciterPicker,
          ),
          const SizedBox(width: AppSpacing.xs),
          _AppBarActionButton(
            icon: Icons.play_arrow_rounded,
            tooltip: 'Listen to whole Surah',
            filled: true,
            onTap: _playWholeSurah,
          ),
          const SizedBox(width: AppSpacing.md),
        ],
      ),
      body: FutureBuilder<List<QuranVerse>>(
        future: _versesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: AppColors.metallicGold,
                  ),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    'Loading Surah...',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          }

          if (snapshot.hasError) {
            // A pending save decision is still available when offline.
            if (_recovery != null && !_loaded) {
              WidgetsBinding.instance
                  .addPostFrameCallback((_) => _onReaderReady());
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.cloud_off,
                      color: AppColors.textTertiary,
                      size: 48,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Could not load Surah',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Please check your internet connection and try again.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _versesFuture = _loadVerses();
                        });
                      },
                      icon: const Icon(Icons.refresh,
                          color: AppColors.metallicGold),
                      label: const Text('Retry',
                          style: TextStyle(color: AppColors.metallicGold)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.metallicGold),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final verses = snapshot.data!;
          if (!_loaded) {
            WidgetsBinding.instance
                .addPostFrameCallback((_) => _onReaderReady());
          }
          return Stack(children: [
            ReadingViewport(
              key: _viewport,
              count: verses.length,
              initial: widget.launch?.place,
              onScrolled: _moved,
              builder: (context, index) {
                if (index == 0) {
                  return widget.surahId == 9
                      ? const SizedBox.shrink()
                      : _buildBismillahHeader(context);
                }
                final verse = verses[index - 1];
                return _buildVerseCard(
                  context,
                  verse,
                  index - 1,
                  _expandedVerses.contains(verse.verseNumber),
                  _activeAyah == verse.verseNumber,
                  _activeRepeatVerseIndex == index - 1,
                  tajweedOn,
                  fontSize,
                );
              },
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _PlaybackBar(
                audio: _audio,
                surahId: widget.surahId,
                reciterName: _selectedReciterName,
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _buildBismillahHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        AppColors.metallicGold.withValues(alpha: 0.5),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Icon(
                  Icons.auto_awesome,
                  color: AppColors.metallicGold.withValues(alpha: 0.6),
                  size: 16,
                ),
              ),
              Expanded(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.metallicGold.withValues(alpha: 0.5),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (widget.surahId != 1)
            Text(
              'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
              style: SurahSettingsService.instance.arabicTextStyle(
                color: AppColors.metallicGold,
                fontSize: 28,
                height: 2.0,
              ),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
            ),
          if (widget.surahId != 1)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                'In the name of Allah, the Most Gracious, the Most Merciful',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                textAlign: TextAlign.center,
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        AppColors.metallicGold.withValues(alpha: 0.5),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Icon(
                  Icons.auto_awesome,
                  color: AppColors.metallicGold.withValues(alpha: 0.6),
                  size: 16,
                ),
              ),
              Expanded(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.metallicGold.withValues(alpha: 0.5),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVerseCard(
    BuildContext context,
    QuranVerse verse,
    int verseIndex,
    bool isExpanded,
    bool isActive,
    bool isRepeatActive,
    bool tajweedOn,
    double fontSize,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        decoration: previewAppStyle
            ? AppPage.card.copyWith(
                color: isActive ? const Color(0xFFFFF8DD) : Colors.white,
                border: isActive
                    ? Border.all(color: AppColors.metallicGold, width: 1.5)
                    : null)
            : BoxDecoration(
                color: isActive
                    ? AppColors.metallicGold.withValues(alpha: 0.06)
                    : AppColors.deepCharcoal,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color:
                      isActive ? AppColors.metallicGold : AppColors.glassBorder,
                  width: isActive ? 1.5 : 0.5,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: AppColors.metallicGold.withValues(alpha: 0.15),
                          blurRadius: 18,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Verse number + action buttons row
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.metallicGold.withValues(alpha: 0.08),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.md),
                  topRight: Radius.circular(AppRadius.md),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.metallicGold,
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${verse.verseNumber}',
                        style: const TextStyle(
                          color: AppColors.metallicGold,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    verse.verseKey,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textTertiary,
                        ),
                  ),
                  const Spacer(),
                  _RepeatCycleButton(
                    repeatCount: isRepeatActive ? _activeRepeatCount : 0,
                    onTap: () => _cycleRepeat(verseIndex),
                    onLongPress: () =>
                        _showRepeatSheet(verseIndex, verse.verseNumber),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _VerseActionButton(
                    icon: Icons.settings_rounded,
                    tooltip: 'Reader settings',
                    onTap: _onSettingsTap,
                  ),
                ],
              ),
            ),

            // Arabic text — optional tajweed coloring, no interactions
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: _ArabicVerseText(
                verse: verse,
                fontSize: fontSize,
                tajweedOn: tajweedOn,
              ),
            ),

            // English translation
            if (verse.translationText != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Text(
                  _cleanTranslation(verse.translationText!),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.6,
                        fontStyle: FontStyle.italic,
                      ),
                ),
              ),

            // Word-by-word toggle
            if (verse.words.isNotEmpty)
              InkWell(
                onTap: () {
                  setState(() {
                    _moved();
                    if (isExpanded) {
                      _expandedVerses.remove(verse.verseNumber);
                    } else {
                      _expandedVerses.add(verse.verseNumber);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: AppColors.glassBorder.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        color: AppColors.softGold,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                          child: Text(
                        isExpanded
                            ? 'Hide Word-by-Word'
                            : 'Word-by-Word Translation',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.softGold,
                            ),
                      )),
                    ],
                  ),
                ),
              ),

            if (isExpanded && verse.words.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: verse.words.map((word) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.richBlack,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                          color: AppColors.glassBorder,
                          width: 0.5,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (word.transliterationText != null)
                            Text(
                              word.transliterationText!,
                              style: const TextStyle(
                                color: AppColors.softGold,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          if (word.translationText != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                word.translationText!,
                                style: const TextStyle(
                                  color: AppColors.textTertiary,
                                  fontSize: 10,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Remove HTML tags from translation text
  String _cleanTranslation(String text) {
    return text.replaceAll(RegExp(r'<[^>]*>'), '');
  }
}

/// Renders a verse's Arabic text with optional Tajweed coloring. Non-interactive.
class _ArabicVerseText extends StatelessWidget {
  final QuranVerse verse;
  final double fontSize;
  final bool tajweedOn;

  const _ArabicVerseText({
    required this.verse,
    required this.fontSize,
    required this.tajweedOn,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = SurahSettingsService.instance.arabicTextStyle(
      color: AppColors.textPrimary,
      fontSize: fontSize,
    );

    // Prefer the verse-level tajweed string when present — it's a single
    // continuous run and shapes more reliably than per-word fragments.
    final markup = tajweedOn
        ? (verse.textUthmaniTajweed ?? verse.textUthmani)
        : verse.textUthmani;

    return Text.rich(
      TextSpan(
        children: TajweedTextSpan.build(
          markup,
          baseStyle: baseStyle,
          enabled: tajweedOn,
        ),
      ),
      textAlign: TextAlign.right,
      textDirection: TextDirection.rtl,
    );
  }
}

/// A compact circular icon button used inside a verse card row.
class _VerseActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _VerseActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.metallicGold.withValues(alpha: 0.12),
          ),
          child: Icon(
            icon,
            color: AppColors.heroBlack,
            size: 22,
          ),
        ),
      ),
    );
  }
}

/// Per-verse repeat-cycle button. Single tap cycles through:
///   idle → 1× → 2× → 3× → ∞ → idle.
/// Shows the current count as a gold badge over the repeat icon.
/// Long-press opens the full repeat menu.
class _RepeatCycleButton extends StatelessWidget {
  final int repeatCount; // 0=idle, 1/2/3, -1=infinite
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _RepeatCycleButton({
    required this.repeatCount,
    required this.onTap,
    required this.onLongPress,
  });

  String? get _badgeLabel {
    if (repeatCount == 0) return null;
    if (repeatCount == -1) return '∞';
    return '$repeatCount×';
  }

  @override
  Widget build(BuildContext context) {
    final active = repeatCount != 0;
    final label = _badgeLabel;
    return Tooltip(
      message: active
          ? 'Repeating $label — tap to advance, hold to stop or change'
          : 'Tap to play once · tap again for 2×, 3×, ∞ · long-press for more',
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? AppColors.metallicGold
                    : AppColors.metallicGold.withValues(alpha: 0.12),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: AppColors.metallicGold.withValues(alpha: 0.35),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                Icons.repeat_rounded,
                color: active ? AppColors.heroBlack : AppColors.heroBlack,
                size: 22,
              ),
            ),
            if (label != null)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.heroBlack,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.metallicGold,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.metallicGold,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bottom-of-screen mini player. Only visible when audio is loaded for this
/// surah. Shows reciter + current verse + play/pause + close.
class _PlaybackBar extends StatelessWidget {
  final int surahId;
  final String? reciterName;

  final QuranAudioService audio;
  const _PlaybackBar(
      {required this.audio, required this.surahId, required this.reciterName});

  @override
  Widget build(BuildContext context) {
    final svc = audio;
    return StreamBuilder<PlayerState>(
      stream: svc.player.playerStateStream,
      builder: (context, snap) {
        final state = snap.data;
        final isThisSurah = svc.currentSurahId == surahId;
        final processing = state?.processingState ?? ProcessingState.idle;
        final hasAudio = isThisSurah && processing != ProcessingState.idle;

        if (!hasAudio) return const SizedBox.shrink();

        final isPlaying = state?.playing ?? false;
        final isLoading = processing == ProcessingState.loading ||
            processing == ProcessingState.buffering;

        return StreamBuilder<SequenceState>(
          stream: svc.player.sequenceStateStream,
          builder: (context, _) {
            final verseNum = svc.currentAyah(surahId);

            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Container(
                  decoration: previewAppStyle
                      ? AppPage.card
                      : BoxDecoration(
                          color: AppColors.deepCharcoal,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          border: Border.all(
                            color:
                                AppColors.metallicGold.withValues(alpha: 0.4),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.metallicGold
                                  .withValues(alpha: 0.18),
                              blurRadius: 24,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.metallicGold.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.graphic_eq_rounded,
                          color: AppColors.metallicGold,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              reciterName ?? 'Reciter',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              verseNum != null
                                  ? 'Verse $surahId:$verseNum'
                                  : 'Surah $surahId',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.metallicGold,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Previous verse',
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          svc.player.seekToPrevious();
                        },
                        icon: const Icon(
                          Icons.skip_previous_rounded,
                          color: AppColors.heroBlack,
                          size: 28,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          if (isPlaying) {
                            svc.pause();
                          } else {
                            svc.resume();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: const BoxDecoration(
                            color: AppColors.metallicGold,
                            shape: BoxShape.circle,
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: AppColors.heroBlack,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: AppColors.heroBlack,
                                  size: 26,
                                ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next verse',
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          svc.player.seekToNext();
                        },
                        icon: const Icon(
                          Icons.skip_next_rounded,
                          color: AppColors.heroBlack,
                          size: 28,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Stop',
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          svc.stop();
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textTertiary,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Long-press menu — gives explicit control over repeat count, plus a
/// "Play from here" entry now that the inline play-from-here button has
/// been replaced by Tajweed.
class _RepeatOptionsSheet extends StatelessWidget {
  final int verseNumber;
  const _RepeatOptionsSheet({required this.verseNumber});

  @override
  Widget build(BuildContext context) {
    const options = <_RepeatMenuItem>[
      _RepeatMenuItem(
        label: 'Play once',
        choice: _RepeatChoice.count(1),
        icon: Icons.play_arrow_rounded,
      ),
      _RepeatMenuItem(
        label: 'Repeat 3 times',
        choice: _RepeatChoice.count(3),
        icon: Icons.repeat_rounded,
      ),
      _RepeatMenuItem(
        label: 'Repeat 5 times',
        choice: _RepeatChoice.count(5),
        icon: Icons.repeat_rounded,
      ),
      _RepeatMenuItem(
        label: 'Repeat 10 times',
        choice: _RepeatChoice.count(10),
        icon: Icons.repeat_rounded,
      ),
      _RepeatMenuItem(
        label: 'Repeat indefinitely',
        choice: _RepeatChoice.count(-1),
        icon: Icons.all_inclusive_rounded,
      ),
      _RepeatMenuItem(
        label: 'Play from here to end',
        choice: _RepeatChoice.playFromHere(),
        icon: Icons.playlist_play_rounded,
      ),
    ];

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: AppSpacing.sm),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textTertiary.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.repeat_rounded,
                  color: AppColors.metallicGold,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Verse $verseNumber',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.glassBorder),
          ...options.map(
            (o) => InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).pop(o.choice);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Icon(
                      o.icon,
                      color: AppColors.metallicGold,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      o.label,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

class _RepeatMenuItem {
  final String label;
  final IconData icon;
  final _RepeatChoice choice;
  const _RepeatMenuItem({
    required this.label,
    required this.icon,
    required this.choice,
  });
}

/// Result type for the repeat-options sheet — either a repeat count or a
/// "play from here through end" request.
class _RepeatChoice {
  final int repeatCount;
  final bool isPlayFromHere;
  const _RepeatChoice.count(this.repeatCount) : isPlayFromHere = false;
  const _RepeatChoice.playFromHere()
      : repeatCount = 0,
        isPlayFromHere = true;
}

/// A bigger, more visible app-bar action button. [filled] makes it a solid
/// gold circle (used for the primary "Listen to whole Surah" action).
class _AppBarActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool filled;

  const _AppBarActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          customBorder: const CircleBorder(),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled
                  ? AppColors.metallicGold
                  : AppColors.metallicGold.withValues(alpha: 0.12),
              border: filled
                  ? null
                  : Border.all(
                      color: AppColors.metallicGold.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
              boxShadow: filled
                  ? [
                      BoxShadow(
                        color: AppColors.metallicGold.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              color: filled ? AppColors.heroBlack : AppColors.metallicGold,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}
