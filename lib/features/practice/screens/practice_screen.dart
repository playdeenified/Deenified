import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/app_page.dart';
import '../../impostor/impostor_banner.dart';

/// Trivia screen — topic-based quiz categories
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  static const _categories = [
    _Category('Quran', 'Quranic Knowledge', Icons.menu_book_rounded, 'quran'),
    _Category('99 Names of Allah', 'Asma ul-Husna', Icons.auto_awesome_rounded,
        'names_of_allah'),
    _Category('Prophets', 'Stories of the Prophets', Icons.people_alt_rounded,
        'prophets'),
    _Category('Seerah', "The Prophet's Biography", Icons.auto_stories_rounded,
        'seerah'),
    _Category('General', 'Mixed Topics', Icons.lightbulb_rounded, 'general'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppPage(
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
                      'Play with friends or pick a quiz topic',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
            ),

            const SliverPadding(
              padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg, 4, AppSpacing.lg, AppSpacing.lg),
              sliver: SliverToBoxAdapter(child: ImpostorBanner()),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg, 0, AppSpacing.lg, 12),
                child: Text(
                  'Quiz topics',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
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
                  return _CategoryRow(category: _categories[index]);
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

/// Full-width row card: gold icon medallion, title/subtitle, chevron.
class _CategoryRow extends StatelessWidget {
  final _Category category;

  const _CategoryRow({required this.category});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/practice-quiz/${category.key}');
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: previewAppStyle
            ? AppPage.card
            : BoxDecoration(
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

            // Title + subtitle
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
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),

            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.darkGold,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}
