import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'auth_repository.dart';
import 'oauth_config.dart';

/// Settings screen for managing linked OAuth accounts.
///
/// Allows users who originally signed up with email/password to link
/// their Google or Apple account so they can sign in with either
/// method. Also allows unlinking providers (as long as at least one
/// other sign-in method remains).
class AccountLinkingScreen extends ConsumerStatefulWidget {
  const AccountLinkingScreen({super.key});

  @override
  ConsumerState<AccountLinkingScreen> createState() =>
      _AccountLinkingScreenState();
}

class _AccountLinkingScreenState extends ConsumerState<AccountLinkingScreen> {
  bool _isProcessing = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = ref.read(authRepositoryProvider);
    final hasGoogle = repo.hasLinkedIdentity(OAuthConfig.googleProvider);
    final hasApple = repo.hasLinkedIdentity(OAuthConfig.appleProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Linked Accounts'),
      ),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Link your social accounts to sign in faster. You can '
                'unlink an account at any time, as long as you have at '
                'least one other sign-in method.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _ProviderTile(
                icon: const _GoogleLogo(size: 24),
                providerName: 'Google',
                accent: AppColors.roleEmployer,
                isLinked: hasGoogle,
                isProcessing: _isProcessing,
                onLink: () => _handleLink(OAuthConfig.googleProvider),
                onUnlink: () => _handleUnlink(OAuthConfig.googleProvider),
              ),
              const SizedBox(height: AppSpacing.md),
              _ProviderTile(
                icon: const Icon(Icons.apple, size: 28),
                providerName: 'Apple',
                accent: theme.colorScheme.onSurface,
                isLinked: hasApple,
                isProcessing: _isProcessing,
                onLink: () => _handleLink(OAuthConfig.appleProvider),
                onUnlink: () => _handleUnlink(OAuthConfig.appleProvider),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: theme.colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ],
              if (_successMessage != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: AppSpacing.allMd,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Text(
                    _successMessage!,
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLink(String provider) async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final repo = ref.read(authRepositoryProvider);
      const redirect = OAuthConfig.redirectUrl;
      if (provider == OAuthConfig.googleProvider) {
        await repo.linkGoogleIdentity(redirectTo: redirect);
      } else if (provider == OAuthConfig.appleProvider) {
        await repo.linkAppleIdentity(redirectTo: redirect);
      }
      // The OAuth flow launches the browser. When it completes, the
      // identity is linked and the user returns to this screen.
      if (mounted) {
        setState(() {
          _successMessage = '$provider account linked successfully.';
        });
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } on Exception catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Failed to link account. Try again.');
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleUnlink(String provider) async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.unlinkIdentity(provider: provider);
      if (mounted) {
        setState(() {
          _successMessage = '$provider account unlinked.';
        });
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } on Exception catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Failed to unlink account. Try again.');
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}

/// A tile showing a single OAuth provider's link/unlink status and
/// action button.
class _ProviderTile extends StatelessWidget {
  const _ProviderTile({
    required this.icon,
    required this.providerName,
    required this.accent,
    required this.isLinked,
    required this.isProcessing,
    required this.onLink,
    required this.onUnlink,
  });

  final Widget icon;
  final String providerName;
  final Color accent;
  final bool isLinked;
  final bool isProcessing;
  final VoidCallback onLink;
  final VoidCallback onUnlink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: AppSpacing.allMd,
        child: Row(
          children: [
            icon,
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    providerName,
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    isLinked ? 'Linked' : 'Not linked',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isLinked
                          ? AppColors.success
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (isLinked)
              TextButton(
                onPressed: isProcessing ? null : onUnlink,
                child: Text(
                  'Unlink',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              )
            else
              FilledButton.tonal(
                onPressed: isProcessing ? null : onLink,
                child: const Text('Link'),
              ),
          ],
        ),
      ),
    );
  }
}

/// A minimal Google "G" logo drawn with CustomPaint.
/// (Duplicated from login_screen to keep this file self-contained.)
class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final stroke = radius * 0.18;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas
      ..drawArc(
        rect,
        -1.1,
        1.6,
        false,
        Paint()
          ..color = const Color(0xFF4285F4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      )
      ..drawArc(
        rect,
        0.5,
        1.6,
        false,
        Paint()
          ..color = const Color(0xFFEA4335)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      )
      ..drawArc(
        rect,
        2.1,
        1.6,
        false,
        Paint()
          ..color = const Color(0xFFFBBC05)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      )
      ..drawArc(
        rect,
        3.7,
        1.6,
        false,
        Paint()
          ..color = const Color(0xFF34A853)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
