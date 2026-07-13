import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../providers/providers.dart';

/// Trivia screen — topic-based quiz categories with mastery rings
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  static const _categories = [
    _Category('Quran', 'Quranic Knowledge', Icons.menu_book_rounded, 'quran'),
    _Category('99 Names of Allah', 'Asma ul-Husna', Icons.auto_awesome_rounded,
        'names_of_allah'),
    _Category('Prophets', 'Stories of the Prophets', Icons.people_alt_rounded,
        'prophets'),
    _Category(
        'Seerah', "The Prophet's Biography", Icons.auto_stories_rounded,
        'seerah'),
    _Category('General', 'Mixed Topics', Icons.lightbulb_rounded, 'general'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(categoryProgressProvider);
    final progress = progressAsync.valueOrNull ?? const {};

    return Scaffold(
      backgroundColor: AppColors.richBlack,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trivia',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Pick a topic and level up your knowledge',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
            ),

            // Category rows
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: SliverList.separated(
                itemCount: _categories.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                itemBuilder: (context, index) {
                  final category = _categories[index];
                  final stats = progress[category.key];
                  final total = stats?['total'] ?? 0;
                  final answered = stats?['answered'] ?? 0;
                  return _CategoryRow(
                    category: category,
                    total: total,
                    answered: answered,
                  );
                },
              ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.xxl + AppSpacing.xxl),
            ),
          ],
        ),
      ),
    );
  }
}

class _Category {
  final String name;
  final String subtitle;
  final IconData icon;
  final String key;

  const _Category(this.name, this.subtitle, this.icon, this.key);
}

/// Full-width row card: gold icon medallion, title/subtitle, and a
/// circular mastery ring showing how much of the pool has been answered.
class _CategoryRow extends StatelessWidget {
  final _Category category;
  final int total;
  final int answered;

  const _CategoryRow({
    required this.category,
    required this.total,
    required this.answered,
  });

  double get _fraction => total == 0 ? 0 : (answered / total).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/practice-quiz/${category.key}');
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.deepCharcoal,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.glassBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Gold icon medallion
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.softGold, AppColors.metallicGold],
                ),
              ),
              child: Icon(
                category.icon,
                color: AppColors.heroBlack,
                size: 26,
              ),
            ),
            const SizedBox(width: AppSpacing.md),

            // Title + subtitle + pool size
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    category.subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (total > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '$total questions',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.textTertiary,
                          ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),

            // Mastery ring
            _MasteryRing(fraction: _fraction),
          ],
        ),
      ),
    );
  }
}

class _MasteryRing extends StatelessWidget {
  final double fraction;

  const _MasteryRing({required this.fraction});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              value: fraction,
              strokeWidth: 4.5,
              strokeCap: StrokeCap.round,
              backgroundColor: AppColors.glassBorder,
              color: AppColors.metallicGold,
            ),
          ),
          fraction == 0
              ? const Icon(
                  Icons.play_arrow_rounded,
                  color: AppColors.darkGold,
                  size: 22,
                )
              : Text(
                  '${(fraction * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkGold,
                  ),
                ),
        ],
      ),
    );
  }
}
