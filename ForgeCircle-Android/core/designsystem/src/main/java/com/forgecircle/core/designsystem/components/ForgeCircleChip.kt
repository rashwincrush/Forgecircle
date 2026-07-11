package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.layout.padding
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.forgecircle.core.designsystem.theme.ForgeCircleRadius
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * Status chip tone, mirroring the web status badge colors.
 */
enum class ForgeCircleChipStatus {
    SUCCESS,
    WARNING,
    DANGER,
    INFO,
    NEUTRAL,
}

/**
 * ForgeCircle filter chip.
 *
 * A selectable chip used in filter rows. Uses the primary brand color when selected.
 *
 * @param label Chip label.
 * @param selected Whether the chip is currently selected.
 * @param onSelectedChange Callback invoked with the new selection state.
 * @param modifier Modifier.
 * @param enabled Whether the chip is interactive.
 */
@Composable
fun ForgeCircleChip(
    label: String,
    selected: Boolean,
    onSelectedChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
) {
    val colors = ForgeCircleTheme.colors
    FilterChip(
        selected = selected,
        onClick = { onSelectedChange(!selected) },
        label = { Text(label, fontWeight = FontWeight.Medium) },
        modifier = modifier,
        enabled = enabled,
        colors = FilterChipDefaults.filterChipColors(
            selectedContainerColor = colors.primary,
            selectedLabelColor = colors.white,
            selectedLeadingIconColor = colors.white,
            containerColor = colors.surfaceAlt,
            labelColor = colors.textBody,
            leadingIconColor = colors.textLight,
            disabledContainerColor = colors.surfaceAlt,
            disabledLabelColor = colors.textMuted,
        ),
    )
}

/**
 * ForgeCircle status chip.
 *
 * A non-interactive colored chip for displaying status (e.g. "Active", "Pending").
 * The background and content colors are derived from [status].
 *
 * @param label Chip label.
 * @param status Status tone.
 * @param modifier Modifier.
 */
@Composable
fun ForgeCircleStatusChip(
    label: String,
    status: ForgeCircleChipStatus,
    modifier: Modifier = Modifier,
) {
    val colors = ForgeCircleTheme.colors
    val (bg, fg) = when (status) {
        ForgeCircleChipStatus.SUCCESS -> colors.successLight to colors.success
        ForgeCircleChipStatus.WARNING -> colors.warningLight to colors.warning
        ForgeCircleChipStatus.DANGER -> colors.dangerLight to colors.danger
        ForgeCircleChipStatus.INFO -> colors.infoLight to colors.info
        ForgeCircleChipStatus.NEUTRAL -> colors.neutralLight to colors.neutral
    }

    Surface(
        modifier = modifier,
        shape = ForgeCircleRadius.pill,
        color = bg,
        contentColor = fg,
    ) {
        Text(
            text = label,
            modifier = Modifier.padding(horizontal = 12.dp, vertical = 4.dp),
            fontWeight = FontWeight.SemiBold,
            color = fg,
        )
    }
}
