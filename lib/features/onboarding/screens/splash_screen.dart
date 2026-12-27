import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../providers/providers.dart';
import '../../../services/revenuecat_service.dart';
import '../widgets/entry_page.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _resolveDestination();
  }

  Future<void> _resolveDestination() async {
    await Future<void>.delayed(const Duration(milliseconds: 950));
    if (!mounted) return;
    if (!ref.read(isAuthenticatedProvider)) {
      context.go(AppRoutes.login);
      return;
    }
    final premium = await RevenueCatService.instance.hasPremiumAccess();
    if (mounted) context.go(premium ? AppRoutes.home : AppRoutes.renew);
  }

  @override
  Widget build(BuildContext context) => const EntryPage();
}
