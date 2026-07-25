import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/generated/app_localizations.dart';

/// Splash screen shown while the app initializes and the auth state
/// resolves.
///
/// Displays the ForgeCircle logo (icon + wordmark) on the navy sidebar
/// background, with a loading indicator at the bottom. This screen is
/// shown at the `/` route while the auth state is loading — once the
/// auth state resolves, the router redirect sends the user to either
/// the login screen or their role dashboard.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.sidebar,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Logo mark ────────────────────────────────────────────
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.diversity_3,
                  size: 48,
                  color: AppColors.onPrimary,
                ),
              ),
              const SizedBox(height: 24),
              // ── Wordmark ─────────────────────────────────────────────
              Text(
                'ForgeCircle',
                style: AppTypography.headline.copyWith(
                  color: AppColors.onSidebar,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.splashSubtitle,
                style: AppTypography.body.copyWith(
                  color: AppColors.onSidebarMuted,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              // ── Loading indicator ────────────────────────────────────
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
