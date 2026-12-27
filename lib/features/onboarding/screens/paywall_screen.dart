import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../services/revenuecat_service.dart';
import '../../../services/local_storekit.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  List<Package> _packages = [];
  String _selectedPlan = 'yearly'; // Track selection by plan name, not Package
  bool _isLoading = true;
  bool _isPurchasing = false;

  @override
  void initState() {
    super.initState();
    _loadOfferings();
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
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
            'Loaded ${_packages.length} packages from offering',
            name: 'Paywall',
          );
          for (final pkg in _packages) {
            developer.log(
              '  ${pkg.identifier} | type=${pkg.packageType} | '
              '${pkg.storeProduct.priceString}',
              name: 'Paywall',
            );
          }
        } else {
          developer.log('No offering loaded from RevenueCat', name: 'Paywall');
        }
        _isLoading = false;
      });
    }
  }

  bool get _localStoreUnavailable =>
      LocalStoreKit.enabled && _localPrices.isEmpty;

  /// Get the Package for the currently selected plan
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

  /// Get a package's price string by type, with fallback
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
        ref.read(onboardingProvider.notifier).markPaywallPassed();
        ref.read(onboardingProvider.notifier).nextStep();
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
        if (mounted) {
          ref.read(onboardingProvider.notifier).markPaywallPassed();
          ref.read(onboardingProvider.notifier).nextStep();
        }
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

      // Sync to Supabase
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
          ref.read(onboardingProvider.notifier).markPaywallPassed();
          ref.read(onboardingProvider.notifier).nextStep();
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

  @override
  Widget build(BuildContext context) {
    final benefits = <Widget>[
      // Value Props
      _buildValueProp(
        icon: Icons.menu_book_rounded,
        text: 'Qur\'an Reader with Recitation',
      ),
      const SizedBox(height: 10),
      _buildValueProp(
        icon: Icons.emoji_events,
        text: 'Surah Mastery Tracking',
      ),
      const SizedBox(height: 10),
      _buildValueProp(
        icon: Icons.quiz,
        text: 'Gamified Trivia & Quizzes',
      ),
      const SizedBox(height: 10),
      _buildValueProp(
        icon: Icons.groups_rounded,
        text: 'Unlimited Impostor Games',
      ),
      const SizedBox(height: 10),
      _buildValueProp(
        icon: Icons.local_fire_department,
        text: 'Streaks & XP Rewards',
      ),
    ];
    final plans = <Widget>[
      if (_isLoading)
        const Center(
          child: CircularProgressIndicator(color: AppColors.metallicGold),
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
    ];
    final legal = <Widget>[
      Text(
        'Subscriptions renew automatically until canceled. Cancel anytime in your store settings.',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: OnboardingPalette.muted,
            ),
        textAlign: TextAlign.center,
      ),

      const SizedBox(height: AppSpacing.sm),

      // Restore Purchases
      TextButton(
        onPressed:
            _isPurchasing || _localStoreUnavailable ? null : _handleRestore,
        child: const Text(
          'Restore Purchases',
          style: TextStyle(
            color: OnboardingPalette.muted,
            fontSize: 13,
          ),
        ),
      ),

      // Terms of Use & Privacy Policy (required by Apple 3.1.2c)
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          GestureDetector(
            onTap: () => _launchUrl('https://deenified.com/pages/terms'),
            child: Text(
              'Terms of Use',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: OnboardingPalette.bronze,
                    decoration: TextDecoration.underline,
                    decorationColor: OnboardingPalette.bronze,
                    fontSize: 12,
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '•',
              style: TextStyle(
                color: OnboardingPalette.muted,
                fontSize: 12,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => _launchUrl('https://deenified.com/pages/privacy'),
            child: Text(
              'Privacy Policy',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: OnboardingPalette.bronze,
                    decoration: TextDecoration.underline,
                    decorationColor: OnboardingPalette.bronze,
                    fontSize: 12,
                  ),
            ),
          ),
        ],
      ),
    ];
    return OnboardingPage(
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OnboardingTitle('Unlock Full Access',
                label: LocalStoreKit.enabled
                    ? 'StoreKit test · Simulator only'
                    : null,
                detail: 'Start your journey with the Qur\'an today.'),
            const SizedBox(height: 18),
            OnboardingCard(child: Column(children: benefits)),
            const SizedBox(height: 16),
            ...plans,
            if (!_isLoading && _localStoreUnavailable)
              const OnboardingBody(
                  'Local plans unavailable. Relaunch the StoreKit test.'),
            const SizedBox(height: 18),
            OnboardingButton('Subscribe now',
                busy: _isPurchasing,
                onPressed: _isLoading || _localStoreUnavailable
                    ? null
                    : _handlePurchase),
            const SizedBox(height: 18),
            ...legal,
          ]),
    );
  }

  Widget _buildValueProp({required IconData icon, required String text}) {
    return Row(children: [
      Icon(icon, color: OnboardingPalette.bronze, size: 21),
      const SizedBox(width: 12),
      Expanded(
          child: Text(text,
              style: const TextStyle(
                  color: OnboardingPalette.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 15))),
    ]);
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
    return OnboardingCard(
      selected: isSelected,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(children: [
        Icon(isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
            color: isSelected
                ? OnboardingPalette.bronze
                : OnboardingPalette.muted),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: OnboardingPalette.ink)),
          Text(badge ?? subtitle,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: OnboardingPalette.bronze)),
        ])),
        const SizedBox(width: 8),
        Flexible(
            child: Text(price == 'Unavailable' ? price : '$price$period',
                textAlign: TextAlign.end,
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: OnboardingPalette.ink))),
      ]),
    );
  }
}
