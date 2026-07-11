package com.forgecircle.core.designsystem.theme

import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Shapes
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.unit.dp

/**
 * ForgeCircle Design Tokens — Shapes / Radius.
 *
 * 1:1 port of `--radius-*` from `design-tokens.css`.
 */
object ForgeCircleRadius {
    val xs: Shape = RoundedCornerShape(4.dp)
    val sm: Shape = RoundedCornerShape(6.dp)
    val md: Shape = RoundedCornerShape(8.dp)
    val lg: Shape = RoundedCornerShape(12.dp)
    val xl: Shape = RoundedCornerShape(16.dp)
    val pill: Shape = CircleShape // 9999px
}

/**
 * Material3 [Shapes] mapped from the ForgeCircle radius tokens.
 */
val ForgeCircleShapes = Shapes(
    extraSmall = ForgeCircleRadius.xs,
    small = ForgeCircleRadius.sm,
    medium = ForgeCircleRadius.md,
    large = ForgeCircleRadius.lg,
    extraLarge = ForgeCircleRadius.xl,
)
