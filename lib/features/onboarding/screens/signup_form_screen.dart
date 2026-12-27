import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../providers/user_provider.dart';
import '../../../services/supabase_service.dart';
import '../../../services/local_storekit.dart';
import '../../../services/revenuecat_service.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_ui.dart';

class SignupFormScreen extends ConsumerStatefulWidget {
  const SignupFormScreen({super.key});

  @override
  ConsumerState<SignupFormScreen> createState() => _SignupFormScreenState();
}

class _SignupFormScreenState extends ConsumerState<SignupFormScreen> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Only the interactive iOS test host can verify an Xcode entitlement.
  // Previewing Home creates neither an auth session nor a remote profile.
  Future<void> _openSimulatorPreview() async {
    if (!LocalStoreKit.enabled ||
        _isLoading ||
        !ref.read(onboardingProvider).paywallPassed) {
      return;
    }
    setState(() => _isLoading = true);
    try {
      if (await LocalStoreKit.current() == null || !mounted) return;
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).clearSnackBars();
      ref.read(simulatorFirstNameProvider.notifier).state =
          _firstNameController.text.trim();
      context.go('/home');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSignup() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final result = await SupabaseService.instance.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        data: ref.read(onboardingProvider).signupMetadata(
              firstName: _firstNameController.text,
              lastName: _lastNameController.text,
            ),
      );
      if (!mounted) return;
      final session = result.session;
      if (session == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Check your email to confirm your account, then sign in.'),
        ));
        context.go('/login');
        return;
      }
      await RevenueCatService.instance.login(session.user.id);
      if (mounted) ref.read(onboardingProvider.notifier).completeOnboarding();
    } on AuthException catch (e) {
      if (!mounted) return;
      final reason = e.message.toLowerCase();
      final existing = e.code == 'user_already_exists' ||
          e.code == 'email_exists' ||
          reason.contains('already registered');
      var message = 'We couldn’t create your account. Please try again.';
      if (existing) {
        message = 'This email is already registered. Sign in to continue.';
      } else if (e.code == 'weak_password' || reason.contains('password')) {
        message = 'Please choose a stronger password.';
      } else if (e.statusCode == '429') {
        message = 'Too many attempts. Please wait a minute and try again.';
      } else if (reason.contains('database error saving new user')) {
        message =
            'We couldn’t save your account. Your answers are still here. Please try again later.';
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        action: existing
            ? SnackBarAction(
                label: 'Sign in',
                onPressed: () {
                  if (mounted) context.go('/login');
                })
            : null,
        duration: const Duration(seconds: 8),
      ));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('We couldn’t create your account. Please try again.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stackNames = (MediaQuery.sizeOf(context).width < 390 ||
        MediaQuery.textScalerOf(context).scale(16) > 17);
    final firstName = TextFormField(
      controller: _firstNameController,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: 'First Name',
        prefixIcon: !stackNames ? null : const Icon(Icons.person_outline),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.metallicGold),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Required';
        }
        return null;
      },
    );
    final lastName = TextFormField(
      controller: _lastNameController,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: 'Last Name',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.metallicGold),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Required';
        }
        return null;
      },
    );
    final fields = <Widget>[
      if (stackNames) ...[
        firstName,
        const SizedBox(height: AppSpacing.md),
        lastName,
      ] else
        Row(children: [
          Expanded(child: firstName),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: lastName),
        ]),
      const SizedBox(height: AppSpacing.md),

      // Email Field
      TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        decoration: InputDecoration(
          labelText: 'Email',
          hintText: 'you@example.com',
          prefixIcon: const Icon(Icons.email_outlined),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.glassBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.metallicGold),
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter your email';
          }
          if (!value.contains('@') || !value.contains('.')) {
            return 'Please enter a valid email';
          }
          return null;
        },
      ),

      const SizedBox(height: AppSpacing.md),

      // Password Field
      TextFormField(
        controller: _passwordController,
        obscureText: _obscurePassword,
        decoration: InputDecoration(
          labelText: 'Password',
          hintText: 'At least 6 characters',
          prefixIcon: const Icon(Icons.lock_outlined),
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword ? Icons.visibility_off : Icons.visibility,
              color: AppColors.textTertiary,
            ),
            onPressed: () {
              setState(() => _obscurePassword = !_obscurePassword);
            },
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.glassBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.metallicGold),
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter a password';
          }
          if (value.length < 6) {
            return 'Password must be at least 6 characters';
          }
          return null;
        },
      ),
    ];
    final terms = <Widget>[
      // Terms
      RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: OnboardingPalette.muted,
              ),
          children: [
            const TextSpan(text: 'By creating an account, you agree to our '),
            WidgetSpan(
              child: GestureDetector(
                onTap: () => _launchUrl('https://deenified.com/pages/terms'),
                child: Text(
                  'Terms of Service',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: OnboardingPalette.bronze,
                        decoration: TextDecoration.underline,
                        decorationColor: OnboardingPalette.bronze,
                      ),
                ),
              ),
            ),
            const TextSpan(text: ' and '),
            WidgetSpan(
              child: GestureDetector(
                onTap: () => _launchUrl('https://deenified.com/pages/privacy'),
                child: Text(
                  'Privacy Policy',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: OnboardingPalette.bronze,
                        decoration: TextDecoration.underline,
                        decorationColor: OnboardingPalette.bronze,
                      ),
                ),
              ),
            ),
            const TextSpan(text: '.'),
          ],
        ),
      ),
    ];
    return OnboardingPage(
      footer: Column(mainAxisSize: MainAxisSize.min, children: [
        if (LocalStoreKit.enabled &&
            ref.watch(onboardingProvider).paywallPassed)
          TextButton(
            onPressed: _isLoading ? null : _openSimulatorPreview,
            child: const Text('Preview Home on Simulator'),
          ),
        OnboardingButton('Create account & start learning',
            busy: _isLoading, onPressed: _handleSignup),
      ]),
      child: Form(
          key: _formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const OnboardingArt(),
            const SizedBox(height: 14),
            const OnboardingTitle('Create Your Account',
                detail:
                    'Almost there! Set up your account to save your progress.'),
            const SizedBox(height: 24),
            OnboardingCard(
                padding: const EdgeInsets.all(14),
                child: Column(children: fields)),
            const SizedBox(height: 18),
            ...terms,
          ])),
    );
  }
}
