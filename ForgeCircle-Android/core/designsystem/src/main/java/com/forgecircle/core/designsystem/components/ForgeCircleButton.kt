package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * Visual style variants for [ForgeCircleButton], mirroring the web button styles.
 */
enum class ForgeCircleButtonVariant {
    PRIMARY,
    SECONDARY,
    OUTLINED,
    TEXT,
    DANGER,
}

/**
 * ForgeCircle button.
 *
 * @param label Button text.
 * @param onClick Click handler.
 * @param variant Visual variant. Defaults to [ForgeCircleButtonVariant.PRIMARY].
 * @param icon Optional leading icon.
 * @param enabled Whether the button is interactive.
 * @param fullWidth When true, the button fills its parent width.
 * @param modifier Modifier.
 */
@Composable
fun ForgeCircleButton(
    label: String,
    onClick: () -> Unit,
    variant: ForgeCircleButtonVariant = ForgeCircleButtonVariant.PRIMARY,
    icon: ImageVector? = null,
    enabled: Boolean = true,
    fullWidth: Boolean = false,
    modifier: Modifier = Modifier,
) {
    val colors = ForgeCircleTheme.colors
    val contentPadding = PaddingValues(horizontal = 16.dp, vertical = 10.dp)
    val buttonModifier = if (fullWidth) modifier.fillMaxWidth() else modifier

    val leadingIcon: @Composable (() -> Unit)? = if (icon != null) {
        {
            Icon(imageVector = icon, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(8.dp))
        }
    } else null

    when (variant) {
        ForgeCircleButtonVariant.PRIMARY -> Button(
            onClick = onClick,
            enabled = enabled,
            modifier = buttonModifier,
            contentPadding = contentPadding,
            colors = ButtonDefaults.buttonColors(
                containerColor = colors.primary,
                contentColor = colors.white,
                disabledContainerColor = colors.primary.copy(alpha = 0.5f),
                disabledContentColor = colors.white,
            ),
        ) {
            leadingIcon?.invoke()
            Text(label, fontWeight = FontWeight.SemiBold)
        }

        ForgeCircleButtonVariant.SECONDARY -> Button(
            onClick = onClick,
            enabled = enabled,
            modifier = buttonModifier,
            contentPadding = contentPadding,
            colors = ButtonDefaults.buttonColors(
                containerColor = colors.surfaceAlt,
                contentColor = colors.textDark,
                disabledContainerColor = colors.surfaceAlt.copy(alpha = 0.5f),
                disabledContentColor = colors.textMuted,
            ),
        ) {
            leadingIcon?.invoke()
            Text(label, fontWeight = FontWeight.SemiBold)
        }

        ForgeCircleButtonVariant.OUTLINED -> OutlinedButton(
            onClick = onClick,
            enabled = enabled,
            modifier = buttonModifier,
            contentPadding = contentPadding,
            colors = ButtonDefaults.outlinedButtonColors(
                contentColor = colors.primary,
                disabledContentColor = colors.primary.copy(alpha = 0.5f),
            ),
            border = BorderStroke(1.dp, colors.borderStrong),
        ) {
            leadingIcon?.invoke()
            Text(label, fontWeight = FontWeight.SemiBold)
        }

        ForgeCircleButtonVariant.TEXT -> TextButton(
            onClick = onClick,
            enabled = enabled,
            modifier = buttonModifier,
            contentPadding = contentPadding,
            colors = ButtonDefaults.textButtonColors(
                contentColor = colors.primary,
                disabledContentColor = colors.primary.copy(alpha = 0.5f),
            ),
        ) {
            leadingIcon?.invoke()
            Text(label, fontWeight = FontWeight.Medium)
        }

        ForgeCircleButtonVariant.DANGER -> Button(
            onClick = onClick,
            enabled = enabled,
            modifier = buttonModifier,
            contentPadding = contentPadding,
            colors = ButtonDefaults.buttonColors(
                containerColor = colors.danger,
                contentColor = colors.white,
                disabledContainerColor = colors.danger.copy(alpha = 0.5f),
                disabledContentColor = colors.white,
            ),
        ) {
            leadingIcon?.invoke()
            Text(label, fontWeight = FontWeight.SemiBold)
        }
    }
}
