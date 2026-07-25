import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/generated/app_localizations.dart';

/// Screen shown when a user navigates to a route that doesn't exist
/// or attempts to access a route they don't have permission for.
///
/// Displays a friendly error message with a primary action to return
/// to a safe location:
/// - Authenticated users → their role dashboard (resolved by router)
/// - Unauthenticated users → /login
///
/// The [kind] parameter controls the icon and message shown:
/// - [ErrorKind.notFound] — 404, page doesn't exist
/// - [ErrorKind.unauthorized] — 403, user lacks permission
class ErrorScreen extends ConsumerWidget {
  const ErrorScreen({
    super.key,
    this.kind = ErrorKind.notFound,
  });

  /// The kind of error to display.
  final ErrorKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: AppSpacing.page,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Error icon ──────────────────────────────────────────
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: kind == ErrorKind.unauthorized
                        ? AppColors.warning.withValues(alpha: 0.12)
                        : AppColors.surfaceVariant,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    kind == ErrorKind.unauthorized
                        ? Icons.lock_outline
                        : Icons.explore_off,
                    size: 48,
                    color: kind == ErrorKind.unauthorized
                        ? AppColors.warning
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                // ── Error code ──────────────────────────────────────────
                Text(
                  kind == ErrorKind.unauthorized ? '403' : '404',
                  style: AppTypography.display.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                // ── Title ───────────────────────────────────────────────
                Text(
                  kind == ErrorKind.unauthorized
                      ? l10n.errorUnauthorizedTitle
                      : l10n.errorNotFoundTitle,
                  style: AppTypography.headline.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                // ── Description ─────────────────────────────────────────
                Text(
                  kind == ErrorKind.unauthorized
                      ? l10n.errorUnauthorizedMessage
                      : l10n.errorNotFoundMessage,
                  style: AppTypography.body.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xxl),
                // ── Primary action ──────────────────────────────────────
                FilledButton.icon(
                  onPressed: () => _goHome(context),
                  icon: const Icon(Icons.home_outlined),
                  label: Text(l10n.errorGoHome),
                ),
                const SizedBox(height: AppSpacing.md),
                // ── Secondary action ────────────────────────────────────
                TextButton(
                  onPressed: () => _goBack(context),
                  child: Text(l10n.errorGoBack),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Returns to the user's dashboard (or /login if unauthenticated).
  /// The router redirect will handle the auth-based routing.
  void _goHome(BuildContext context) {
    context.go('/');
  }

  /// Pops the current route off the stack, if there's anything to pop.
  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }
}

/// The kind of error to display on the [ErrorScreen].
enum ErrorKind {
  /// The requested route doesn't exist (404).
  notFound,

  /// The user doesn't have permission to access this route (403).
  unauthorized,
}
