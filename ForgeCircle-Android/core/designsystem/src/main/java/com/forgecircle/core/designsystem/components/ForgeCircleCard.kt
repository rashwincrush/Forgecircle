package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import com.forgecircle.core.designsystem.theme.ForgeCircleElevation
import com.forgecircle.core.designsystem.theme.ForgeCircleRadius
import com.forgecircle.core.designsystem.theme.ForgeCircleSpacing
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * ForgeCircle surface card.
 *
 * A rounded, elevated white surface used for grouped content. Mirrors the web
 * `.card` component: white background, 12dp radius, subtle shadow.
 *
 * @param content Card content.
 * @param modifier Modifier.
 * @param elevation Shadow elevation. Defaults to [ForgeCircleElevation.sm].
 * @param onClick Optional click handler. When provided, the card is clickable.
 * @param contentPadding Inner padding. Defaults to [ForgeCircleSpacing.lg].
 */
@Composable
fun ForgeCircleCard(
    content: @Composable ColumnScope.() -> Unit,
    modifier: Modifier = Modifier,
    elevation: androidx.compose.ui.unit.Dp = ForgeCircleElevation.sm,
    onClick: (() -> Unit)? = null,
    contentPadding: androidx.compose.ui.unit.Dp = ForgeCircleSpacing.lg,
) {
    val colors = ForgeCircleTheme.colors
    val shape = ForgeCircleRadius.lg
    val cardColors = CardDefaults.cardColors(
        containerColor = colors.surface,
        contentColor = colors.textBody,
    )
    val cardElevation = CardDefaults.cardElevation(defaultElevation = elevation)

    if (onClick != null) {
        Card(
            onClick = onClick,
            modifier = modifier.fillMaxWidth(),
            shape = shape,
            colors = cardColors,
            elevation = cardElevation,
        ) {
            Column(Modifier.padding(contentPadding), content = content)
        }
    } else {
        Card(
            modifier = modifier.fillMaxWidth(),
            shape = shape,
            colors = cardColors,
            elevation = cardElevation,
        ) {
            Column(Modifier.padding(contentPadding), content = content)
        }
    }
}
