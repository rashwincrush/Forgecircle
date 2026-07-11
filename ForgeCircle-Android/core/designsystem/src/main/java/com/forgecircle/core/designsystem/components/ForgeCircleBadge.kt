package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.sizeIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * ForgeCircle notification count badge.
 *
 * A small circular badge displaying a count, intended to overlay a notification
 * bell icon. When [count] is 0 or less, nothing is rendered.
 *
 * @param count Notification count.
 * @param modifier Modifier.
 * @param maxDisplay When [count] exceeds this, displays "$maxDisplay+". Defaults to 99.
 */
@Composable
fun ForgeCircleBadge(
    count: Int,
    modifier: Modifier = Modifier,
    maxDisplay: Int = 99,
) {
    if (count <= 0) return
    val colors = ForgeCircleTheme.colors
    val text = if (count > maxDisplay) "$maxDisplay+" else count.toString()

    Box(
        modifier = modifier
            .sizeIn(minWidth = 18.dp, minHeight = 18.dp)
            .clip(CircleShape)
            .background(colors.danger)
            .padding(horizontal = 5.dp, vertical = 1.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = text,
            color = colors.white,
            fontWeight = FontWeight.Bold,
            style = androidx.compose.material3.MaterialTheme.typography.labelSmall,
        )
    }
}
