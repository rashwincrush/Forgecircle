package com.forgecircle.core.designsystem.theme

import androidx.compose.material3.Typography
import androidx.compose.runtime.Composable
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp

/**
 * ForgeCircle Design Tokens — Typography.
 *
 * 1:1 port of `--font-sans`, `--fs-*`, `--fw-*`, and `--lh-*` from
 * `design-tokens.css`.
 *
 * Font family: Inter with system fallback. Inter is not bundled here to keep the
 * design-system module dependency-free; consumers may provide an Inter
 * [FontFamily] via [ForgeCircleTypography] override or rely on the system
 * sans-serif fallback (which renders Inter on most Android devices that ship it).
 */
object ForgeCircleFont {
    val Family: FontFamily = FontFamily.SansSerif
}

object ForgeCircleFontSize {
    val xs = 11.sp
    val sm = 13.sp
    val base = 14.sp
    val md = 15.sp
    val lg = 17.sp
    val xl = 20.sp
    val xxl = 24.sp // 2xl
    val xxxl = 30.sp // 3xl
}

object ForgeCircleFontWeight {
    val Normal = FontWeight.Normal // 400
    val Medium = FontWeight.Medium // 500
    val Semibold = FontWeight.SemiBold // 600
    val Bold = FontWeight.Bold // 700
}

object ForgeCircleLineHeight {
    val tight = 1.25f
    val base = 1.5f
    val relaxed = 1.625f
}

/**
 * Material3 [Typography] mapped from the ForgeCircle type tokens.
 *
 * Each style uses the Inter/sans-serif family, the corresponding size token, and
 * a line height derived from the `--lh-*` tokens (tight for display/headline,
 * base for body, relaxed for labels).
 */
val ForgeCircleTypography: Typography
    @Composable
    get() {
        val family = ForgeCircleFont.Family
        val lh = ForgeCircleLineHeight
        val fs = ForgeCircleFontSize
        val w = ForgeCircleFontWeight
        return Typography(
            displayLarge = TextStyle(fontFamily = family, fontWeight = w.Bold, fontSize = fs.xxxl, lineHeight = fs.xxxl * lh.tight),
            displayMedium = TextStyle(fontFamily = family, fontWeight = w.Bold, fontSize = fs.xxl, lineHeight = fs.xxl * lh.tight),
            displaySmall = TextStyle(fontFamily = family, fontWeight = w.Semibold, fontSize = fs.xl, lineHeight = fs.xl * lh.tight),
            headlineLarge = TextStyle(fontFamily = family, fontWeight = w.Semibold, fontSize = fs.xxl, lineHeight = fs.xxl * lh.tight),
            headlineMedium = TextStyle(fontFamily = family, fontWeight = w.Semibold, fontSize = fs.xl, lineHeight = fs.xl * lh.tight),
            headlineSmall = TextStyle(fontFamily = family, fontWeight = w.Semibold, fontSize = fs.lg, lineHeight = fs.lg * lh.base),
            titleLarge = TextStyle(fontFamily = family, fontWeight = w.Semibold, fontSize = fs.lg, lineHeight = fs.lg * lh.base),
            titleMedium = TextStyle(fontFamily = family, fontWeight = w.Medium, fontSize = fs.md, lineHeight = fs.md * lh.base),
            titleSmall = TextStyle(fontFamily = family, fontWeight = w.Medium, fontSize = fs.base, lineHeight = fs.base * lh.base),
            bodyLarge = TextStyle(fontFamily = family, fontWeight = w.Normal, fontSize = fs.base, lineHeight = fs.base * lh.base),
            bodyMedium = TextStyle(fontFamily = family, fontWeight = w.Normal, fontSize = fs.sm, lineHeight = fs.sm * lh.base),
            bodySmall = TextStyle(fontFamily = family, fontWeight = w.Normal, fontSize = fs.xs, lineHeight = fs.xs * lh.base),
            labelLarge = TextStyle(fontFamily = family, fontWeight = w.Medium, fontSize = fs.base, lineHeight = fs.base * lh.relaxed),
            labelMedium = TextStyle(fontFamily = family, fontWeight = w.Medium, fontSize = fs.sm, lineHeight = fs.sm * lh.relaxed),
            labelSmall = TextStyle(fontFamily = family, fontWeight = w.Medium, fontSize = fs.xs, lineHeight = fs.xs * lh.relaxed),
        )
    }
