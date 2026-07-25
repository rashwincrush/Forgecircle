import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forgecircle_mobile/core/theme/app_colors.dart';
import 'package:forgecircle_mobile/core/theme/app_theme.dart';
import 'package:forgecircle_mobile/core/theme/app_typography.dart';

void main() {
  group('AppColors', () {
    test('sidebar color matches locked Penpot template (#111b2e)', () {
      // The locked Penpot Employer Dashboard Map template uses #111b2e
      // for the sidebar background. This is a non-negotiable brand token.
      expect(AppColors.sidebar, const Color(0xFF111B2E));
    });

    test('primary accent is teal/green family', () {
      expect(AppColors.primary, const Color(0xFF14B8A6));
    });

    test('roleAccent returns correct color per role', () {
      expect(AppColors.roleAccent('alumni'), AppColors.roleAlumni);
      expect(AppColors.roleAccent('student'), AppColors.roleStudent);
      expect(
        AppColors.roleAccent('placement_officer'),
        AppColors.rolePlacementOfficer,
      );
      expect(AppColors.roleAccent('admin'), AppColors.roleAdmin);
    });

    test('roleAccent falls back to primary for unknown roles', () {
      expect(AppColors.roleAccent('unknown'), AppColors.primary);
      expect(AppColors.roleAccent(null), AppColors.primary);
    });
  });

  group('AppTypography', () {
    test('textTheme provides all M3 text styles', () {
      final textTheme = AppTypography.textTheme();
      expect(textTheme.displayLarge, isNotNull);
      expect(textTheme.headlineLarge, isNotNull);
      expect(textTheme.titleLarge, isNotNull);
      expect(textTheme.bodyLarge, isNotNull);
      expect(textTheme.labelLarge, isNotNull);
    });

    test('display style has bold weight', () {
      expect(AppTypography.display.fontWeight, FontWeight.w700);
    });
  });

  group('AppTheme', () {
    test('lightTheme uses Material 3', () {
      expect(AppTheme.lightTheme.useMaterial3, isTrue);
    });

    test('darkTheme uses Material 3', () {
      expect(AppTheme.darkTheme.useMaterial3, isTrue);
    });

    test('lightTheme scaffold background is the brand background', () {
      expect(AppTheme.lightTheme.scaffoldBackgroundColor, AppColors.background);
    });

    test('darkTheme scaffold background is the dark brand background', () {
      expect(
        AppTheme.darkTheme.scaffoldBackgroundColor,
        AppColors.darkBackground,
      );
    });

    test('lightTheme primary color is the brand primary', () {
      expect(AppTheme.lightTheme.colorScheme.primary, AppColors.primary);
    });

    test('darkTheme primary color is the brand primary', () {
      expect(AppTheme.darkTheme.colorScheme.primary, AppColors.primary);
    });
  });
}
