package com.forgecircle.core.designsystem.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color

/**
 * The active ForgeCircle color token set exposed to composables.
 *
 * This holds the raw design-token colors (independent of Material3's
 * [androidx.compose.material3.ColorScheme]) so components can reference exact
 * brand values such as [ForgeCircleColors.sidebarDark] even when the Material3
 * scheme is remapped for light/dark.
 */
data class ForgeCircleColors(
    // Brand: sidebar
    val sidebarDark: Color,
    val sidebarDark2: Color,
    val sidebarHover: Color,
    val sidebarActive: Color,
    // Brand: primary
    val primary: Color,
    val primaryHover: Color,
    val primaryActive: Color,
    val primaryLight: Color,
    val primaryLighter: Color,
    // Status
    val success: Color,
    val successLight: Color,
    val warning: Color,
    val warningLight: Color,
    val danger: Color,
    val dangerLight: Color,
    val info: Color,
    val infoLight: Color,
    val neutral: Color,
    val neutralLight: Color,
    // Surface & text
    val white: Color,
    val background: Color,
    val surface: Color,
    val surfaceAlt: Color,
    val textDark: Color,
    val textBody: Color,
    val textLight: Color,
    val textMuted: Color,
    val textOnDark: Color,
    val textOnDarkMuted: Color,
    // Border
    val border: Color,
    val borderStrong: Color,
    val borderDark: Color,
)

val LocalForgeCircleColors = staticCompositionLocalOf<ForgeCircleColors> {
    error("ForgeCircleColors not provided. Wrap content in ForgeCircleTheme.")
}

/** The canonical light-theme ForgeCircle color tokens (exact web values). */
val ForgeCircleLightColors = ForgeCircleColors(
    sidebarDark = SidebarDark,
    sidebarDark2 = SidebarDark2,
    sidebarHover = SidebarHover,
    sidebarActive = SidebarActive,
    primary = Primary,
    primaryHover = PrimaryHover,
    primaryActive = PrimaryActive,
    primaryLight = PrimaryLight,
    primaryLighter = PrimaryLighter,
    success = Success,
    successLight = SuccessLight,
    warning = Warning,
    warningLight = WarningLight,
    danger = Danger,
    dangerLight = DangerLight,
    info = Info,
    infoLight = InfoLight,
    neutral = Neutral,
    neutralLight = NeutralLight,
    white = White,
    background = Background,
    surface = Surface,
    surfaceAlt = SurfaceAlt,
    textDark = TextDark,
    textBody = TextBody,
    textLight = TextLight,
    textMuted = TextMuted,
    textOnDark = TextOnDark,
    textOnDarkMuted = TextOnDarkMuted,
    border = Border,
    borderStrong = BorderStrong,
    borderDark = BorderDark,
)

/**
 * The canonical dark-theme ForgeCircle color tokens.
 *
 * The dark theme uses `sidebarDark` (#1a1f3a) as the primary background and
 * `sidebarDark2` (#232a4d) as the surface, with light text. Brand primary and
 * status colors stay vivid; their light tints are remapped to darker variants
 * for contrast on dark surfaces.
 */
val ForgeCircleDarkColors = ForgeCircleColors(
    sidebarDark = SidebarDark,
    sidebarDark2 = SidebarDark2,
    sidebarHover = SidebarHover,
    sidebarActive = SidebarActive,
    primary = Primary,
    primaryHover = PrimaryHover,
    primaryActive = PrimaryActive,
    primaryLight = PrimaryActive,
    primaryLighter = SidebarHover,
    success = Success,
    successLight = Success.copy(alpha = 0.25f),
    warning = Warning,
    warningLight = Warning.copy(alpha = 0.25f),
    danger = Danger,
    dangerLight = Danger.copy(alpha = 0.25f),
    info = Info,
    infoLight = Info.copy(alpha = 0.25f),
    neutral = Neutral,
    neutralLight = SidebarHover,
    white = White,
    background = SidebarDark,
    surface = SidebarDark2,
    surfaceAlt = SidebarHover,
    textDark = White,
    textBody = TextOnDark,
    textLight = TextOnDarkMuted,
    textMuted = TextOnDarkMuted.copy(alpha = 0.7f),
    textOnDark = White,
    textOnDarkMuted = TextOnDarkMuted,
    border = BorderDark,
    borderStrong = SidebarHover,
    borderDark = BorderDark,
)

/** Access the current [ForgeCircleColors] token set. */
object ForgeCircleTheme {
    val colors: ForgeCircleColors
        @Composable get() = LocalForgeCircleColors.current
}

/**
 * ForgeCircle Compose theme.
 *
 * Wraps Material3 [MaterialTheme] with a ForgeCircle color scheme mapped from the
 * design tokens, and provides the raw [ForgeCircleColors] token set via
 * [LocalForgeCircleColors] for components that need exact brand values.
 *
 * @param darkTheme Whether to use the dark color scheme. Defaults to the system setting.
 * @param dynamicColor Unused — ForgeCircle uses a fixed brand palette, not Material You.
 * @param content The composable content to theme.
 */
@Composable
fun ForgeCircleTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    dynamicColor: Boolean = false,
    content: @Composable () -> Unit,
) {
    val fcColors = if (darkTheme) ForgeCircleDarkColors else ForgeCircleLightColors
    val colorScheme = if (darkTheme) {
        darkColorScheme(
            primary = fcColors.primary,
            onPrimary = fcColors.white,
            primaryContainer = fcColors.primaryActive,
            onPrimaryContainer = fcColors.white,
            secondary = fcColors.sidebarActive,
            onSecondary = fcColors.white,
            tertiary = fcColors.info,
            onTertiary = fcColors.white,
            background = fcColors.background,
            onBackground = fcColors.textBody,
            surface = fcColors.surface,
            onSurface = fcColors.textBody,
            surfaceVariant = fcColors.surfaceAlt,
            onSurfaceVariant = fcColors.textLight,
            error = fcColors.danger,
            onError = fcColors.white,
            errorContainer = fcColors.dangerLight,
            onErrorContainer = fcColors.danger,
            outline = fcColors.border,
            outlineVariant = fcColors.borderStrong,
        )
    } else {
        lightColorScheme(
            primary = fcColors.primary,
            onPrimary = fcColors.white,
            primaryContainer = fcColors.primaryLighter,
            onPrimaryContainer = fcColors.primaryActive,
            secondary = fcColors.sidebarActive,
            onSecondary = fcColors.white,
            tertiary = fcColors.info,
            onTertiary = fcColors.white,
            background = fcColors.background,
            onBackground = fcColors.textBody,
            surface = fcColors.surface,
            onSurface = fcColors.textBody,
            surfaceVariant = fcColors.surfaceAlt,
            onSurfaceVariant = fcColors.textLight,
            error = fcColors.danger,
            onError = fcColors.white,
            errorContainer = fcColors.dangerLight,
            onErrorContainer = fcColors.danger,
            outline = fcColors.border,
            outlineVariant = fcColors.borderStrong,
        )
    }

    CompositionLocalProvider(LocalForgeCircleColors provides fcColors) {
        MaterialTheme(
            colorScheme = colorScheme,
            typography = ForgeCircleTypography,
            shapes = ForgeCircleShapes,
            content = content,
        )
    }
}
