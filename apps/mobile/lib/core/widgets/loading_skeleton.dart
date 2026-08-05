import 'package:flutter/material.dart';

import '../theme/app_typography.dart';

/// A simple shimmer-style loading skeleton built without external packages.
///
/// Renders a rounded rectangle of the given [width] and [height] that pulses
/// between a base color and a slightly lighter highlight using an infinite
/// [AnimationController]. Use it as a placeholder while content loads.
///
/// Example:
/// ```dart
/// LoadingSkeleton(width: double.infinity, height: 80)
/// ```
class LoadingSkeleton extends StatefulWidget {
  const LoadingSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = AppRadius.sm,
  });

  /// The width of the skeleton box. Defaults to fill available space.
  final double width;

  /// The height of the skeleton box.
  final double height;

  /// The corner radius of the skeleton box.
  final double borderRadius;

  @override
  State<LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseColor = theme.colorScheme.surfaceContainerHighest;
    final highlightColor = baseColor.withValues(alpha: 0.4);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Ease the 0→1→0 triangle wave into a smooth pulse.
        final t = Curves.easeInOut.transform(_controller.value);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.all(
              Radius.circular(widget.borderRadius),
            ),
            color: Color.lerp(baseColor, highlightColor, t),
          ),
        );
      },
    );
  }
}

/// A convenience widget that stacks a list of [LoadingSkeleton] lines to
/// approximate a loading list item or card.
class LoadingSkeletonBlock extends StatelessWidget {
  const LoadingSkeletonBlock({
    super.key,
    this.lines = 3,
    this.spacing = AppSpacing.sm,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  /// The number of skeleton lines to render.
  final int lines;

  /// Vertical spacing between lines.
  final double spacing;

  /// Outer padding around the block.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < lines; i++) ...[
            LoadingSkeleton(
              width: i == lines - 1 ? 0.6 : double.infinity,
              height: 14,
            ),
            if (i < lines - 1) SizedBox(height: spacing),
          ],
        ],
      ),
    );
  }
}
