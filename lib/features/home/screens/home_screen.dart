import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../core/constants/daily_verses.dart';
import '../../../core/router/app_router.dart';
import '../../../providers/providers.dart';
import '../../../providers/reading_progress.dart';
import '../../../providers/reader_audio_provider.dart';
import '../../../shared/widgets/widgets.dart';
import '../../impostor/impostor_banner.dart';

/// Redesigned home screen — Cream & Gold theme.
/// Mirrors the design reference: greeting row, "continue reading" hero card,
/// streak + today stats, verse of the day, surah list.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recoverReading());
  }

  Future<void> _recoverReading() async {
    if (!mounted) return;
    final progress = ref.read(readingProgressProvider);
    await progress.ready;
    if (!mounted ||
        progress != ref.read(readingProgressProvider) ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    final draft = progress.takeRecovery();
    if (draft != null) {
      context.push('/surah/${draft.surahId}/read',
          extra: ReaderLaunch(draft, recover: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final firstName = ref.watch(homeFirstNameProvider);
    final lastName = ref.watch(userProfileProvider).valueOrNull?['last_name'];
    final surahsAsync = ref.watch(surahsProvider);

    return AppPage(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              sliver: SliverToBoxAdapter(
                  child: _TopBar(
                      firstName: firstName,
                      lastName: lastName is String ? lastName.trim() : '')),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: SliverToBoxAdapter(
                child: ValueListenableBuilder(
                  valueListenable: ref.watch(readerAudioProvider).nowPlaying,
                  builder: (_, current, __) =>
                      _ContinueReadingCard(compact: current?.started == true),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: const SliverToBoxAdapter(child: _StatsRow()),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: const SliverToBoxAdapter(child: _VerseOfTheDayCard()),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
              sliver: SliverToBoxAdapter(child: ImpostorBanner(compact: true)),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: const SliverToBoxAdapter(child: _SurahSectionHeader()),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: _SurahList(surahsAsync: surahsAsync),
            ),
            SliverToBoxAdapter(
              child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 16),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Top bar: avatar + Assalamu greeting + search button
// ---------------------------------------------------------------------------

class _TopBar extends StatelessWidget {
  const _TopBar({required this.firstName, required this.lastName});

  final String firstName;
  final String lastName;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(firstName, lastName);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () => context.go(AppRoutes.profile),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.softGold, AppColors.metallicGold],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.metallicGold.withValues(alpha: 0.30),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.heroBlack,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            firstName.isEmpty
                ? 'Assalamu alaykum'
                : 'Assalamu alaykum, $firstName',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.12,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _CircleIconButton(
          icon: Icons.search,
          onTap: () => context.push(AppRoutes.surahSearch),
        ),
      ],
    );
  }

  String _initials(String first, String last) {
    final f = first.isNotEmpty ? first.characters.first.toUpperCase() : '';
    final l = last.isNotEmpty ? last.characters.first.toUpperCase() : '';
    final result = '$f$l';
    return result.isEmpty ? '🌙' : result;
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.deepCharcoal,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: AppColors.textPrimary),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Hero "continue reading" card
// ---------------------------------------------------------------------------

class _ContinueReadingCard extends ConsumerWidget {
  const _ContinueReadingCard({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(readingProgressProvider).last;
    final place = last ?? const ReadingPlace(surahId: 1, name: 'Al-Fatiha');
    final chapters = ref.watch(surahsProvider).valueOrNull;
    final chapter =
        chapters?.where((row) => row['id'] == place.surahId).firstOrNull;
    final surahArabic = chapter?['name_arabic'] as String? ??
        (place.surahId == 1 ? 'سُورَةُ الفَاتِحَة' : 'Surah ${place.surahId}');
    final arabicNumeral = String.fromCharCodes(
        place.surahId.toString().codeUnits.map((d) => d - 48 + 0x660));
    final caption = last == null
        ? 'Begin your journey with the Qur’an'
        : place.ayah == null
            ? 'Read this Surah from the beginning'
            : 'Ayah ${place.ayah} · Continue where you left off';

    return GestureDetector(
      onTap: () => context.push('/surah/${place.surahId}/read',
          extra: ReaderLaunch(place)),
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 158 : 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.heroBlack, AppColors.heroBlackSoft],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Soft gold glow + faint Arabic numeral in the right
            Positioned(
              right: -10,
              top: 0,
              bottom: 0,
              child: Container(
                width: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: RadialGradient(
                    center: const Alignment(0.5, 0),
                    radius: 0.9,
                    colors: [
                      AppColors.metallicGold.withValues(alpha: 0.18),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 28,
              top: 24,
              child: Text(
                arabicNumeral,
                style: GoogleFonts.amiri(
                  fontSize: 130,
                  color: AppColors.metallicGold.withValues(alpha: 0.12),
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ),
            // Foreground content — right padding leaves room for the
            // floating book button so text never runs under it.
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: compact ? AppSpacing.md : AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.metallicGold,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                          child: Text(
                        last == null
                            ? 'START HERE'
                            : place.ayah == null
                                ? 'LAST SURAH'
                                : 'CONTINUE READING',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.metallicGold,
                          letterSpacing: 2,
                        ),
                      )),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(right: 64),
                    child: Text(
                      place.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textOnHero,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(right: 64),
                    child: Text(
                      surahArabic,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.amiri(
                        fontSize: 18,
                        color: AppColors.textOnHeroMuted,
                        height: 1.2,
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 14 : 26),
                  // Tagline stops short of the book button.
                  Padding(
                    padding: const EdgeInsets.only(right: 72),
                    child: Text(
                      caption,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: AppColors.textOnHeroMuted,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Book button (bottom right)
            Positioned(
              right: 18,
              bottom: 18,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.metallicGold,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.metallicGold.withValues(alpha: 0.45),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  size: 26,
                  color: AppColors.heroBlack,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Stats row: Streak + Today
// ---------------------------------------------------------------------------

class _StatsRow extends ConsumerWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Both values come from the activity tracker (see activity_provider.dart).
    // `select` keeps this row from rebuilding on every 5-second timer tick.
    final streak = ref.watch(activityProvider.select((s) => s.currentStreak));
    final minutesToday =
        ref.watch(activityProvider.select((s) => s.minutesToday));

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.softGold.withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_fire_department,
                color: AppColors.metallicGold,
                size: 20,
              ),
            ),
            label: 'STREAK',
            value: '$streak ${streak == 1 ? 'day' : 'days'}',
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatCard(
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                '$minutesToday',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.mintDeep,
                ),
              ),
            ),
            label: 'TODAY',
            value: '$minutesToday ${minutesToday == 1 ? 'minute' : 'minutes'}',
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.leading,
    required this.label,
    required this.value,
  });

  final Widget leading;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: previewAppStyle
          ? AppPage.card
          : BoxDecoration(
              color: AppColors.deepCharcoal,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Verse of the day card
// ---------------------------------------------------------------------------

class _VerseOfTheDayCard extends ConsumerWidget {
  const _VerseOfTheDayCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watching the tracker's current day rebuilds this card when the date
    // rolls over (at midnight, or when the app is reopened on a new day).
    final day = ref.watch(activityProvider.select((s) => s.day));
    final verse = verseOfTheDay(DateTime.parse(day));
    final arabic = verse.arabic;
    final translation = '\u201C${verse.translation}\u201D';
    final source = verse.source;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        // Pale GOLD wash + gold border (not cream).
        color: AppColors.metallicGold.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.metallicGold.withValues(alpha: 0.30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'VERSE OF THE DAY',
            style: GoogleFonts.outfit(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.darkGold,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Arabic gets the full card width — daily verses vary in length.
          SizedBox(
            width: double.infinity,
            child: Text(
              arabic,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: GoogleFonts.amiri(
                fontSize: 22,
                color: AppColors.textPrimary,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            translation,
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            source,
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surah section
// ---------------------------------------------------------------------------

class _SurahSectionHeader extends StatelessWidget {
  const _SurahSectionHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Surah',
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap a chapter to begin reciting',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => context.go(AppRoutes.surahs),
          child: Row(
            children: [
              Text(
                'See all',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkGold,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.chevron_right,
                size: 18,
                color: AppColors.darkGold,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SurahList extends StatelessWidget {
  const _SurahList({required this.surahsAsync});

  final AsyncValue<List<Map<String, dynamic>>> surahsAsync;

  @override
  Widget build(BuildContext context) {
    return surahsAsync.when(
      data: (surahs) {
        final preview = surahs.take(5).toList();
        return SliverList.separated(
          itemCount: preview.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, i) => _SurahCard(data: preview[i]),
        );
      },
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.metallicGold),
          ),
        ),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            'Couldn\'t load surahs',
            style: GoogleFonts.outfit(color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _SurahCard extends StatelessWidget {
  const _SurahCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final id = (data['id'] as int?) ?? 0;
    final name = (data['name_english'] as String?) ??
        (data['name'] as String?) ??
        'Surah';
    final meaning = (data['translation'] as String?) ??
        (data['english_meaning'] as String?) ??
        '';
    final arabic = (data['name_arabic'] as String?) ?? '';
    final revelation =
        (data['revelation_place'] as String?)?.toUpperCase() ?? '';
    final verses = data['ayah_count'] ?? data['verse_count'] ?? data['verses'];
    final juz = data['juz'] ?? data['juz_number'];

    final isMeccan = revelation.toLowerCase().contains('mecc');
    final dotColor = isMeccan ? AppColors.metallicGold : AppColors.mintDeep;
    final revelationLabel = isMeccan
        ? 'Meccan'
        : (revelation.toLowerCase().contains('medina') ? 'Medinan' : '');

    return GestureDetector(
      onTap: () => context.push('/surah/$id', extra: name),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: previewAppStyle
            ? AppPage.card
            : BoxDecoration(
                color: AppColors.deepCharcoal,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
        child: Row(
          children: [
            _SurahNumberBadge(number: id),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (meaning.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            meaning,
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      if (revelationLabel.isNotEmpty) ...[
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(
                          revelationLabel,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (verses != null) ...[
                        Text(
                          '·',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: AppColors.textTertiary,
                          ),
                        ),
                        Text(
                          '$verses verses',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (juz != null) ...[
                        Text(
                          '·',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: AppColors.textTertiary,
                          ),
                        ),
                        Text(
                          'Juz $juz',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (arabic.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.sm),
                child: Text(
                  arabic,
                  style: GoogleFonts.amiri(
                    fontSize: 22,
                    color: AppColors.metallicGold,
                    height: 1.2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SurahNumberBadge extends StatelessWidget {
  const _SurahNumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return SurahNumberBadge(number: number);
  }
}
