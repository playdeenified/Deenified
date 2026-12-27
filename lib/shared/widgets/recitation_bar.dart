import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../providers/reader_audio_provider.dart';
import '../../providers/reading_progress.dart';
import '../../services/quran_audio_service.dart';

/// The reader also shows a prepared queue. In the tab bar, only surface audio
/// the listener has actually started, including a paused session.
class RecitationBar extends ConsumerWidget {
  const RecitationBar(
      {super.key,
      this.readerSurahId,
      this.onShowAyah,
      this.standalone = false});

  final bool standalone;
  final int? readerSurahId;
  final ValueChanged<int>? onShowAyah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(readerAudioProvider);
    return ValueListenableBuilder(
      valueListenable: audio.nowPlaying,
      builder: (context, current, _) {
        final visible = current != null &&
            (current.started || current.surahId == readerSurahId);
        return AnimatedSize(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: !visible
              ? const SizedBox(width: double.infinity)
              : standalone
                  ? SafeArea(
                      top: false,
                      minimum: const EdgeInsets.only(
                          left: 16, right: 16, bottom: 16),
                      child: _player(context, current, audio),
                    )
                  : Padding(
                      padding: EdgeInsets.only(
                          bottom: readerSurahId == null ? 8 : 0),
                      child: _player(context, current, audio),
                    ),
        );
      },
    );
  }

  void _openReader(BuildContext context, Recitation current) {
    if (readerSurahId == current.surahId) {
      onShowAyah?.call(current.ayah);
      return;
    }
    final place = ReadingPlace(
      surahId: current.surahId,
      name: current.name,
      ayah: current.ayah,
      listening: true,
    );
    context.push('/surah/${current.surahId}/read', extra: ReaderLaunch(place));
  }

  Widget _player(
      BuildContext context, Recitation current, QuranAudioService audio) {
    const radius = BorderRadius.all(Radius.circular(40));
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
              color: Color(0x34202A47),
              blurRadius: 18,
              offset: Offset(0, 6),
              spreadRadius: -4),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            key: const ValueKey('recitation-bar'),
            padding: const EdgeInsets.fromLTRB(12, 5, 6, 5),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: const Color(0x5CFFFFFF)),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xE6343E5D),
                  Color(0xEA172039),
                  Color(0xDD343348)
                ],
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: Row(children: [
                Expanded(
                  child: InkWell(
                    borderRadius: radius,
                    onTap: () => _openReader(context, current),
                    child: LayoutBuilder(
                        builder: (context, size) =>
                            _label(current, size.maxWidth >= 140)),
                  ),
                ),
                if (readerSurahId != null && current.hasPrevious)
                  _control('Previous verse', Icons.skip_previous_rounded,
                      audio.previous),
                _control(
                    current.playing ? 'Pause recitation' : 'Resume recitation',
                    current.playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    current.playing ? audio.pause : audio.resume,
                    size: 32),
                if (current.hasNext)
                  _control(
                      'Next verse', Icons.fast_forward_rounded, audio.next),
                _control('Stop recitation', Icons.close_rounded, audio.stop,
                    size: 22, color: const Color(0xFFDEE2ED)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(Recitation current, bool showArtwork) => Semantics(
        button: true,
        label: 'Show ${current.name}, Ayah ${current.ayah}. ${current.reciter}',
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(children: [
            if (showArtwork) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(QuranAudioService.artworkAsset,
                    scale: 1,
                    width: 36,
                    height: 36,
                    cacheWidth: 120,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.menu_book_rounded,
                        color: AppColors.metallicGold,
                        size: 34)),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(
                        child: Text(current.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700))),
                    ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 76),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(' · ${current.surahId}:${current.ayah}',
                                style: const TextStyle(
                                    color: AppColors.softGold,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700)))),
                  ]),
                  Text(current.reciter,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Color(0xFFDBDFEB), fontSize: 12.5)),
                ],
              ),
            ),
          ]),
        ),
      );

  Widget _control(String label, IconData icon, Future<void> Function() action,
          {double size = 28, Color color = Colors.white}) =>
      SizedBox.square(
          dimension: 44,
          child: Builder(
            builder: (context) => IconButton(
              tooltip: label,
              padding: EdgeInsets.zero,
              iconSize: size,
              icon: Icon(icon, color: color),
              onPressed: () async {
                try {
                  await action();
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content:
                          Text('Couldn’t update playback. Please try again.')));
                }
              },
            ),
          ));
}
