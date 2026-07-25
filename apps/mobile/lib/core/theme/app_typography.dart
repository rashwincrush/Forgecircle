import 'package:flutter/material.dart';

/// ForgeCircle spacing tokens.
///
/// A 4px base grid. All padding, margins, and gaps should reference
/// these tokens rather than using ad-hoc pixel values.
abstract final class AppSpacing {
  /// 4px — hairline spacing for tight icon/label pairs.
  static const double xs = 4;

  /// 8px — small spacing inside cards and chips.
  static const double sm = 8;

  /// 12px — default spacing between related elements.
  static const double md = 12;

  /// 16px — standard padding inside cards and list items.
  static const double lg = 16;

  /// 24px — section padding between groups of content.
  static const double xl = 24;

  /// 32px — page-level padding and major section gaps.
  static const double xxl = 32;

  /// 48px — hero / top-of-page spacing.
  static const double xxxl = 48;

  // ── Convenience EdgeInsets ──────────────────────────────────────────
  static const EdgeInsets allXs = EdgeInsets.all(xs);
  static const EdgeInsets allSm = EdgeInsets.all(sm);
  static const EdgeInsets allMd = EdgeInsets.all(md);
  static const EdgeInsets allLg = EdgeInsets.all(lg);
  static const EdgeInsets allXl = EdgeInsets.all(xl);

  static const EdgeInsets horizontalLg = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets horizontalXl = EdgeInsets.symmetric(horizontal: xl);
  static const EdgeInsets verticalLg = EdgeInsets.symmetric(vertical: lg);
  static const EdgeInsets verticalXl = EdgeInsets.symmetric(vertical: xl);

  /// Standard page padding for full-width screens.
  static const EdgeInsets page = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: lg,
  );
}

/// ForgeCircle border radius tokens.
abstract final class AppRadius {
  /// 4px — small controls, chips.
  static const double sm = 4;

  /// 8px — buttons, inputs, cards.
  static const double md = 8;

  /// 12px — large cards, bottom sheets.
  static const double lg = 12;

  /// 16px — modals, dialogs.
  static const double xl = 16;

  /// 9999px — fully rounded (pills, avatars).
  static const double pill = 9999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

/// ForgeCircle typography scale.
///
/// Built on top of Material 3's text theme with brand-specific font
/// weights and sizes. Uses the system font by default; a custom font
/// family can be set via `AppTheme` if a brand font is added later.
abstract final class AppTypography {
  /// Font family for all text. Defaults to the platform system font.
  static const String? fontFamily = null;

  /// Font weights used across the app.
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;

  /// Brand text styles. These are the raw styles; the `AppTheme`
  /// ThemeData maps them onto the M3 TextTheme slots.
  static const TextStyle display = TextStyle(
    fontSize: 32,
    fontWeight: bold,
    height: 1.2,
    letterSpacing: -0.5,
  );

  static const TextStyle headline = TextStyle(
    fontSize: 24,
    fontWeight: semibold,
    height: 1.3,
    letterSpacing: -0.25,
  );

  static const TextStyle title = TextStyle(
    fontSize: 18,
    fontWeight: semibold,
    height: 1.4,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: regular,
    height: 1.5,
  );

  static const TextStyle label = TextStyle(
    fontSize: 12,
    fontWeight: medium,
    height: 1.4,
    letterSpacing: 0.1,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 11,
    fontWeight: regular,
    height: 1.4,
  );

  /// Builds a Material 3 [TextTheme] from the brand typography.
  static TextTheme textTheme() {
    return TextTheme(
      displayLarge: display,
      displayMedium: display.copyWith(fontSize: 28),
      displaySmall: display.copyWith(fontSize: 24),
      headlineLarge: headline,
      headlineMedium: headline.copyWith(fontSize: 22),
      headlineSmall: headline.copyWith(fontSize: 20),
      titleLarge: title,
      titleMedium: title.copyWith(fontSize: 16),
      titleSmall: title.copyWith(fontSize: 14, fontWeight: medium),
      bodyLarge: body.copyWith(fontSize: 16),
      bodyMedium: body,
      bodySmall: body.copyWith(fontSize: 12),
      labelLarge: label.copyWith(fontSize: 14),
      labelMedium: label,
      labelSmall: caption,
    );
  }
}
