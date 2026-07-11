package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.ErrorOutline
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.forgecircle.core.designsystem.theme.ForgeCircleSpacing
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * ForgeCircle error view.
 *
 * A centered error block with an icon, message, and a retry button. Mirrors the
 * web error-state component.
 *
 * @param message Error message to display.
 * @param onRetry Retry callback. When null, no retry button is shown.
 * @param modifier Modifier.
 * @param title Optional title. Defaults to "Something went wrong".
 */
@Composable
fun ForgeCircleErrorView(
    message: String,
    onRetry: (() -> Unit)? = null,
    modifier: Modifier = Modifier,
    title: String = "Something went wrong",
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
            imageVector = Icons.Outlined.ErrorOutline,
            contentDescription = null,
            tint = colors.danger,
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
        if (onRetry != null) {
            Spacer(Modifier.size(ForgeCircleSpacing.lg))
            ForgeCircleButton(
                label = "Retry",
                onClick = onRetry,
                variant = ForgeCircleButtonVariant.PRIMARY,
            )
        }
    }
}
