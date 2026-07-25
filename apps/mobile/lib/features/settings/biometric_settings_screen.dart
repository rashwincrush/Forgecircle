import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/auth/session_manager.dart';
import '../../core/security/biometric_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/generated/app_localizations.dart';

/// Settings screen for managing biometric authentication preferences.
///
/// Allows users to opt in to (or opt out of) biometric app unlock
/// (Face ID / Touch ID / fingerprint). When enabled, the app will
/// prompt for biometric authentication on launch and after session
/// timeout.
///
/// The toggle is only visible if the device supports biometrics and
/// the user has at least one biometric enrolled. If biometrics are
/// unavailable, an informational message is shown instead.
class BiometricSettingsScreen extends ConsumerStatefulWidget {
  const BiometricSettingsScreen({super.key});

  @override
  ConsumerState<BiometricSettingsScreen> createState() =>
      _BiometricSettingsScreenState();
}

class _BiometricSettingsScreenState
    extends ConsumerState<BiometricSettingsScreen> {
  bool _isLoading = true;
  bool _isToggling = false;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;
  List<BiometricType> _enrolledBiometrics = const [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final service = ref.read(biometricServiceProvider);
    try {
      final available = await service.isBiometricAvailable();
      final enabled = await service.isBiometricEnabled();
      final enrolled = await service.enrolledBiometrics();
      if (!mounted) return;
      setState(() {
        _biometricAvailable = available;
        _biometricEnabled = enabled;
        _enrolledBiometrics = enrolled;
        _isLoading = false;
      });
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_isToggling) return;
    setState(() {
      _isToggling = true;
      _errorMessage = null;
    });

    final service = ref.read(biometricServiceProvider);

    try {
      if (value) {
        // Verify biometric auth works before enabling.
        final authenticated = await service.authenticate(
          reason: AppLocalizations.of(context).biometricEnablePrompt,
        );
        if (!authenticated) {
          if (!mounted) return;
          setState(() {
            _errorMessage = AppLocalizations.of(context).biometricAuthFailed;
            _isToggling = false;
          });
          return;
        }
        await service.enableBiometric();
        // Notify session manager to start tracking.
        await ref.read(sessionManagerProvider).onBiometricEnabled();
      } else {
        await service.disableBiometric();
        // Notify session manager to stop tracking.
        await ref.read(sessionManagerProvider).onBiometricDisabled();
      }
      if (!mounted) return;
      setState(() {
        _biometricEnabled = value;
        _isToggling = false;
      });
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isToggling = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.biometricSettingsTitle)),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.page,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _buildContent(context, l10n, theme),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    if (!_biometricAvailable) {
      return _buildUnavailable(context, l10n, theme);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Description ────────────────────────────────────────────
        Text(
          l10n.biometricSettingsDescription,
          style: AppTypography.body.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // ── Enrolled biometrics info ───────────────────────────────
        if (_enrolledBiometrics.isNotEmpty) ...[
          Text(
            l10n.biometricEnrolledLabel(
              _enrolledBiometrics.map(_biometricTypeToLabel).join(', '),
            ),
            style: AppTypography.caption.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        // ── Toggle ─────────────────────────────────────────────────
        _BiometricToggleTile(
          value: _biometricEnabled,
          isProcessing: _isToggling,
          onChanged: _toggleBiometric,
        ),
        const SizedBox(height: AppSpacing.md),
        // ── Error message ──────────────────────────────────────────
        if (_errorMessage != null)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppColors.error,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: AppTypography.body.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xl),
        // ── Help text ──────────────────────────────────────────────
        Text(
          l10n.biometricSettingsHelp,
          style: AppTypography.caption.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildUnavailable(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.fingerprint_outlined,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.biometricUnavailableTitle,
            style: AppTypography.headline.copyWith(
              color: theme.colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.biometricUnavailableMessage,
            style: AppTypography.body.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Maps a [BiometricType] to a user-friendly label.
String _biometricTypeToLabel(BiometricType type) {
  switch (type) {
    case BiometricType.fingerprint:
      return 'Fingerprint';
    case BiometricType.face:
      return 'Face ID';
    case BiometricType.iris:
      return 'Iris';
    case BiometricType.strong:
    case BiometricType.weak:
      return 'Biometric';
  }
}

/// A toggle tile for enabling/disabling biometric auth.
class _BiometricToggleTile extends StatelessWidget {
  const _BiometricToggleTile({
    required this.value,
    required this.isProcessing,
    required this.onChanged,
  });

  final bool value;
  final bool isProcessing;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: value
              ? AppColors.roleAlumni.withValues(alpha: 0.4)
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: value
                  ? AppColors.roleAlumni.withValues(alpha: 0.12)
                  : theme.colorScheme.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.fingerprint,
              color: value
                  ? AppColors.roleAlumni
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.biometricToggleTitle,
                  style: AppTypography.title.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  value
                      ? l10n.biometricToggleEnabled
                      : l10n.biometricToggleDisabled,
                  style: AppTypography.caption.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (isProcessing)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
