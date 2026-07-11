package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.LinearProgressIndicator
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
 * ForgeCircle circular loading indicator with an optional label.
 *
 * @param label Optional message shown beneath the spinner.
 * @param modifier Modifier.
 * @param size Diameter of the spinner. Defaults to 40.dp.
 */
@Composable
fun ForgeCircleLoadingIndicator(
    label: String? = null,
    modifier: Modifier = Modifier,
    size: androidx.compose.ui.unit.Dp = 40.dp,
) {
    val colors = ForgeCircleTheme.colors
    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(ForgeCircleSpacing.xxl),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        CircularProgressIndicator(
            color = colors.primary,
            strokeWidth = 3.dp,
            modifier = Modifier.size(size),
        )
        if (label != null) {
            Spacer(Modifier.size(ForgeCircleSpacing.md))
            Text(
                text = label,
                style = MaterialTheme.typography.bodyMedium,
                color = colors.textLight,
                textAlign = TextAlign.Center,
            )
        }
    }
}

/**
 * ForgeCircle linear (determinate) progress indicator.
 *
 * @param progress Current progress in `0f..1f`. Pass `null` for an indeterminate bar.
 * @param modifier Modifier.
 */
@Composable
fun ForgeCircleLinearProgress(
    progress: Float? = null,
    modifier: Modifier = Modifier,
) {
    val colors = ForgeCircleTheme.colors
    if (progress != null) {
        LinearProgressIndicator(
            progress = { progress.coerceIn(0f, 1f) },
            color = colors.primary,
            trackColor = colors.surfaceAlt,
            modifier = modifier.fillMaxWidth(),
        )
    } else {
        LinearProgressIndicator(
            color = colors.primary,
            trackColor = colors.surfaceAlt,
            modifier = modifier.fillMaxWidth(),
        )
    }
}
