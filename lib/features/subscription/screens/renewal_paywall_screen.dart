import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../core/router/app_router.dart';
import '../../../shared/widgets/widgets.dart';
import '../../../services/revenuecat_service.dart';
import '../../../services/local_storekit.dart';
import '../../../providers/providers.dart';

/// Standalone paywall shown when a returning user's subscription has expired.
class RenewalPaywallScreen extends ConsumerStatefulWidget {
  const RenewalPaywallScreen({super.key});

  @override
  ConsumerState<RenewalPaywallScreen> createState() =>
      _RenewalPaywallScreenState();
}

class _RenewalPaywallScreenState extends ConsumerState<RenewalPaywallScreen> {
  List<Package> _packages = [];
  String _selectedPlan = 'yearly';
  bool _isLoading = true;
  bool _isPurchasing = false;

  @override
  void initState() {
    super.initState();
    _loadOfferings();
  }

  Map<String, String> _localPrices = const {};

  Future<void> _loadOfferings() async {
    if (LocalStoreKit.enabled) {
      final prices = await LocalStoreKit.prices();
      if (mounted) {
        setState(() {
          _localPrices = prices;
          _isLoading = false;
        });
      }
      return;
    }
    final offering = await RevenueCatService.instance.getCurrentOffering();

    if (mounted) {
      setState(() {
        if (offering != null) {
          _packages = offering.availablePackages;
          developer.log(
            'RenewalPaywall: Loaded ${_packages.length} packages',
            name: 'Paywall',
          );
        } else {
          developer.log(
            'RenewalPaywall: No offering loaded',
            name: 'Paywall',
          );
        }
        _isLoading = false;
      });
    }
  }

  Package? get _selectedPackage {
    try {
      if (_selectedPlan == 'yearly') {
        return _packages.firstWhere((p) => p.packageType == PackageType.annual);
      } else {
        return _packages
            .firstWhere((p) => p.packageType == PackageType.monthly);
      }
    } catch (_) {
      // Never charge a different billing period if the chosen plan is missing.
      return null;
    }
  }

  String _priceFor(PackageType type) {
    if (LocalStoreKit.enabled) {
      return _localPrices[type == PackageType.annual
              ? LocalStoreKit.yearly
              : LocalStoreKit.monthly] ??
          'Unavailable';
    }
    try {
      return _packages
          .firstWhere((p) => p.packageType == type)
          .storeProduct
          .priceString;
    } catch (_) {
      return 'Unavailable';
    }
  }

  Future<void> _handleTestPlan({required bool restore}) async {
    if (_isPurchasing || _localPrices.isEmpty) return;
    setState(() => _isPurchasing = true);
    try {
      final active = restore
          ? await LocalStoreKit.current() != null
          : await LocalStoreKit.purchase(_selectedPlan == 'yearly'
              ? LocalStoreKit.yearly
              : LocalStoreKit.monthly);
      if (!mounted) return;
      if (active) {
        context.go(AppRoutes.home);
      } else if (restore) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No active StoreKit test subscription found.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not verify the StoreKit test subscription.')));
      }
    } finally {
      if (mounted) setState(() => _isPurchasing = false);
    }
  }

  Future<void> _handlePurchase() async {
    if (LocalStoreKit.enabled) return _handleTestPlan(restore: false);
    final pkg = _selectedPackage;
    if (pkg == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Unable to load subscription options. Please check your connection and try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    developer.log('Purchasing: ${pkg.identifier}', name: 'Paywall');
    setState(() => _isPurchasing = true);

    try {
      final customerInfo =
          await RevenueCatService.instance.purchasePackage(pkg);

      if (customerInfo != null &&
          customerInfo.entitlements.active
              .containsKey(RevenueCatService.premiumEntitlement)) {
        if (mounted) context.go(AppRoutes.home);
      }
    } on PlatformException catch (e) {
      if (mounted) {
        final errorCode = PurchasesErrorHelper.getErrorCode(e);
        if (errorCode != PurchasesErrorCode.purchaseCancelledError) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Purchase failed. Please try again.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      developer.log('Purchase error: $e', name: 'Paywall');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Purchase failed. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPurchasing = false);
    }
  }

  Future<void> _handleRestore() async {
    if (LocalStoreKit.enabled) return _handleTestPlan(restore: true);
    setState(() => _isPurchasing = true);

    try {
      final CustomerInfo customerInfo = await Purchases.restorePurchases();

      await RevenueCatService.instance.syncSubscriptionToSupabase(customerInfo);

      if (customerInfo.entitlements.all[RevenueCatService.premiumEntitlement]
              ?.isActive ==
          true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Purchases restored successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          context.go(AppRoutes.home);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No active subscription found.'),
            ),
          );
        }
      }
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Restore failed: ${e.message ?? 'Unknown error'}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPurchasing = false);
    }
  }

  Future<void> _handleSignOut() async {
    await RevenueCatService.instance.logout();
    await ref.read(authProvider.notifier).signOut();
    if (mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - AppSpacing.lg * 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Back / Sign-out row
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: _handleSignOut,
                        tooltip: 'Sign out',
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // Headline
                    Text(
                      'Unlock Deenified',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: AppSpacing.md),

                    Text(
                      'Subscribe to continue your journey through the Qur\'an.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    // Value Props
                    _buildValueProp(
                      icon: Icons.menu_book_rounded,
                      text: 'Qur\'an Reader with Recitation',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildValueProp(
                      icon: Icons.emoji_events,
                      text: 'Surah Mastery Tracking',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildValueProp(
                      icon: Icons.quiz,
                      text: 'Gamified Trivia & Quizzes',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildValueProp(
                      icon: Icons.local_fire_department,
                      text: 'Streaks & XP Rewards',
                    ),

                    const SizedBox(height: AppSpacing.xxl),

                    if (_isLoading)
                      const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.metallicGold),
                      )
                    else ...[
                      // Yearly Plan
                      _buildPricingCard(
                        title: 'Yearly Access',
                        subtitle: '${_priceFor(PackageType.annual)}/year',
                        price: _priceFor(PackageType.annual),
                        period: '/year',
                        badge: 'Best Value',
                        isSelected: _selectedPlan == 'yearly',
                        onTap: () => setState(() => _selectedPlan = 'yearly'),
                      ),

                      const SizedBox(height: AppSpacing.sm),

                      // Monthly Plan
                      _buildPricingCard(
                        title: 'Monthly Access',
                        subtitle: 'Billed monthly',
                        price: _priceFor(PackageType.monthly),
                        period: '/mo',
                        isSelected: _selectedPlan == 'monthly',
                        onTap: () => setState(() => _selectedPlan = 'monthly'),
                      ),
                    ],

                    const SizedBox(height: AppSpacing.lg),

                    // Subscribe Button
                    _isPurchasing
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.metallicGold,
                            ),
                          )
                        : PremiumButton(
                            text: 'SUBSCRIBE NOW',
                            onPressed: _handlePurchase,
                          ),

                    const SizedBox(height: AppSpacing.sm),

                    Text(
                      'Subscriptions renew automatically until canceled. Cancel anytime in your store settings.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textTertiary,
                          ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: AppSpacing.sm),

                    // Restore Purchases
                    TextButton(
                      onPressed: _isPurchasing ? null : _handleRestore,
                      child: const Text(
                        'Restore Purchases',
                        style: TextStyle(
                          color: AppColors.textTertiary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildValueProp({required IconData icon, required String text}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.metallicGold.withValues(alpha: 0.1),
          ),
          child: Icon(icon, color: AppColors.metallicGold, size: 20),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          text,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.textPrimary,
              ),
        ),
      ],
    );
  }

  Widget _buildPricingCard({
    required String title,
    required String subtitle,
    required String price,
    required String period,
    String? badge,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: isSelected
              ? (previewAppStyle
                  ? const Color(0xFFFFF8E0)
                  : AppColors.metallicGold.withValues(alpha: 0.08))
              : AppColors.deepCharcoal,
          elevation: previewAppStyle ? 6 : 0,
          shadowColor: const Color(0x30525890),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            splashColor: AppColors.metallicGold.withValues(alpha: 0.15),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: isSelected
                      ? AppColors.metallicGold
                      : AppColors.glassBorder,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  // Radio indicator
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.metallicGold
                            : AppColors.textTertiary,
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? Center(
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.metallicGold,
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        price,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? AppColors.metallicGold
                                  : AppColors.textPrimary,
                            ),
                      ),
                      Text(
                        period,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        // Badge
        if (badge != null)
          Positioned(
            top: -12,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.metallicGold, AppColors.softGold],
                ),
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  color: AppColors.richBlack,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
