import 'package:flutter/material.dart';

/// ForgeCircle design system color tokens.
///
/// Derived from the locked Penpot Employer Dashboard Map template:
/// - Sidebar background: `#111b2e` (deep navy)
/// - Accent: teal/green family
/// - Role accent colors for alumni / student / placement_officer / admin
///
/// These tokens are the single source of truth for brand colors. The
/// `AppTheme` ThemeData constructs ColorSchemes that reference these
/// tokens so that Material 3 components stay on-brand.
abstract final class AppColors {
  // ── Brand / Sidebar ────────────────────────────────────────────────
  /// Deep navy sidebar background (`#111b2e`).
  static const Color sidebar = Color(0xFF111B2E);

  /// Slightly lighter navy used for sidebar hover/active states.
  static const Color sidebarSurface = Color(0xFF1B2740);

  /// Foreground (text/icon) on the navy sidebar.
  static const Color onSidebar = Color(0xFFE6EDF5);

  /// Muted foreground on the navy sidebar (secondary labels).
  static const Color onSidebarMuted = Color(0xFF8A97AD);

  // ── Primary (Teal/Green accent) ────────────────────────────────────
  /// Primary brand accent — teal/green.
  static const Color primary = Color(0xFF14B8A6);

  /// Dark variant of the primary accent.
  static const Color primaryDark = Color(0xFF0F8F82);

  /// Light tint of the primary accent for surfaces.
  static const Color primaryTint = Color(0xFFCCFBF1);

  /// Foreground on top of the primary accent.
  static const Color onPrimary = Color(0xFF04201C);

  // ── Secondary (cool gray) ──────────────────────────────────────────
  static const Color secondary = Color(0xFF475569);
  static const Color onSecondary = Color(0xFFFFFFFF);

  // ── Status ─────────────────────────────────────────────────────────
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // ── Surfaces (light theme) ─────────────────────────────────────────
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color onBackground = Color(0xFF0F172A);
  static const Color onSurface = Color(0xFF0F172A);
  static const Color onSurfaceVariant = Color(0xFF475569);
  static const Color outline = Color(0xFFCBD5E1);
  static const Color outlineVariant = Color(0xFFE2E8F0);

  // ── Surfaces (dark theme) ──────────────────────────────────────────
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF111B2E);
  static const Color darkSurfaceVariant = Color(0xFF1B2740);
  static const Color darkOnBackground = Color(0xFFE6EDF5);
  static const Color darkOnSurface = Color(0xFFE6EDF5);
  static const Color darkOnSurfaceVariant = Color(0xFF8A97AD);
  static const Color darkOutline = Color(0xFF334155);
  static const Color darkOutlineVariant = Color(0xFF1E293B);

  // ── Role accent colors ─────────────────────────────────────────────
  /// Accent for the alumni role.
  static const Color roleAlumni = Color(0xFF14B8A6);

  /// Accent for the student role.
  static const Color roleStudent = Color(0xFF3B82F6);

  /// Accent for the placement_officer role.
  static const Color rolePlacementOfficer = Color(0xFFF59E0B);

  /// Accent for the employer role.
  static const Color roleEmployer = Color(0xFF8B5CF6);

  /// Accent for the admin role.
  static const Color roleAdmin = Color(0xFFEF4444);

  /// Accent for the institute_admin role.
  static const Color roleInstituteAdmin = Color(0xFFDC2626);

  /// Returns the accent [Color] for a given role name.
  ///
  /// Falls back to [primary] for unknown roles.
  static Color roleAccent(String? role) {
    return switch (role) {
      'alumni' => roleAlumni,
      'student' => roleStudent,
      'placement_officer' => rolePlacementOfficer,
      'employer' => roleEmployer,
      'admin' => roleAdmin,
      'institute_admin' => roleInstituteAdmin,
      'super_admin' => roleInstituteAdmin, // legacy fallback
      _ => primary,
    };
  }
}
