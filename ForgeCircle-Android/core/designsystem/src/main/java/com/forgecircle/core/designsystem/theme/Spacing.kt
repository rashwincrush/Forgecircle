package com.forgecircle.core.designsystem.theme

import androidx.compose.ui.unit.dp

/**
 * ForgeCircle Design Tokens — Spacing.
 *
 * 1:1 port of `--spacing-*` from `design-tokens.css`.
 */
object ForgeCircleSpacing {
    val xs = 4.dp
    val sm = 8.dp
    val md = 12.dp
    val lg = 16.dp
    val xl = 24.dp
    val xxl = 32.dp // 2xl
    val xxxl = 48.dp // 3xl
}

/**
 * ForgeCircle Design Tokens — Elevation (shadow dp).
 *
 * 1:1 port of `--shadow-*` from `design-tokens.css`, expressed as Compose elevation.
 */
object ForgeCircleElevation {
    val xs = 1.dp
    val sm = 2.dp
    val md = 4.dp
    val lg = 8.dp
    val xl = 12.dp
}

/**
 * ForgeCircle Design Tokens — Layout dimensions.
 *
 * 1:1 port of `--sidebar-width`, `--sidebar-collapsed`, `--header-height`,
 * and `--content-max` from `design-tokens.css`.
 */
object ForgeCircleLayout {
    val sidebarWidth = 260.dp
    val sidebarCollapsed = 72.dp
    val headerHeight = 64.dp
    val contentMaxWidth = 1400.dp
}
