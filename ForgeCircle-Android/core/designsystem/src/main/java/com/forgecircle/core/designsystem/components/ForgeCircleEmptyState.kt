package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.forgecircle.core.designsystem.theme.ForgeCircleSpacing
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * ForgeCircle empty state.
 *
 * A centered illustration-style placeholder shown when a list or section has no
 * content. Mirrors the web empty-state component: icon + title + message + optional action.
 *
 * @param icon Leading icon representing the empty state.
 * @param title Short title.
 * @param message Descriptive message.
 * @param modifier Modifier.
 * @param action Optional action composable (e.g. a [ForgeCircleButton]).
 */
@Composable
fun ForgeCircleEmptyState(
    icon: ImageVector,
    title: String,
    message: String,
    modifier: Modifier = Modifier,
    action: (@Composable () -> Unit)? = null,
) {
    val colors = ForgeCircleTheme.colors
    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(ForgeCircleSpacing.xxl),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Icon(
            imageVector = icon,
            contentDescription = null,
            tint = colors.textMuted,
            modifier = Modifier.size(56.dp),
        )
        Spacer(Modifier.size(ForgeCircleSpacing.lg))
        Text(
            text = title,
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.SemiBold,
            color = colors.textDark,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.size(ForgeCircleSpacing.sm))
        Text(
            text = message,
            style = MaterialTheme.typography.bodyMedium,
            color = colors.textLight,
            textAlign = TextAlign.Center,
        )
        if (action != null) {
            Spacer(Modifier.size(ForgeCircleSpacing.lg))
            action()
        }
    }
}
