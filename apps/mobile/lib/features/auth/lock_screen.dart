import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_manager.dart';
import '../../core/security/biometric_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/generated/app_localizations.dart';

/// Full-screen lock overlay shown when the session has expired.
///
/// If biometric unlock is enabled, the user can authenticate with
/// Face ID / fingerprint to unlock. A fallback "Sign out" button is
/// always available.
///
/// The lock screen is shown as an overlay on top of the current
/// route — the underlying widget tree is preserved so the user
/// returns to their previous screen after unlocking.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen>
    with WidgetsBindingObserver {
  bool _isAuthenticating = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Auto-prompt biometric on first show.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _promptBiometric();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _promptBiometric();
    }
  }

  Future<void> _promptBiometric() async {
    if (_isAuthenticating) return;
    final l10n = AppLocalizations.of(context);
    final service = ref.read(biometricServiceProvider);

    setState(() {
      _isAuthenticating = true;
      _errorMessage = null;
    });

    try {
      final success = await service.authenticate(
        reason: l10n.lockScreenPrompt,
      );
      if (!mounted) return;
      if (success) {
        await ref.read(sessionManagerProvider).unlock();
      } else {
        setState(() {
          _errorMessage = l10n.lockScreenAuthFailed;
        });
      }
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  Future<void> _handleSignOut() async {
    final sessionManager = ref.read(sessionManagerProvider);
    await sessionManager.onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.sidebar,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: AppSpacing.page,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Lock icon ──────────────────────────────────────
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  // ── Title ──────────────────────────────────────────
                  Text(
                    l10n.lockScreenTitle,
                    style: AppTypography.headline.copyWith(
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  // ── Subtitle ───────────────────────────────────────
                  Text(
                    l10n.lockScreenSubtitle,
                    style: AppTypography.body.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  // ── Error message ──────────────────────────────────
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.15),
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Text(
                        _errorMessage!,
                        style: AppTypography.body.copyWith(
                          color: AppColors.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  // ── Unlock button ──────────────────────────────────
                  if (_isAuthenticating)
                    const CircularProgressIndicator(color: AppColors.primary)
                  else
                    FilledButton.icon(
                      onPressed: _promptBiometric,
                      icon: const Icon(Icons.fingerprint),
                      label: Text(l10n.lockScreenUnlock),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                          vertical: AppSpacing.md,
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  // ── Sign out button ────────────────────────────────
                  TextButton(
                    onPressed: _handleSignOut,
                    child: Text(
                      l10n.lockScreenSignOut,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
