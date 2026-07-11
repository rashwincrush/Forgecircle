package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextFieldColors
import androidx.compose.material3.TextFieldDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.font.FontWeight
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * ForgeCircle outlined text field with label and error support.
 *
 * @param value Current text value.
 * @param onValueChange Value change callback.
 * @param label Field label.
 * @param modifier Modifier.
 * @param enabled Whether the field is editable.
 * @param singleLine When true, restricts to a single line.
 * @param isError When true, renders the error state with [errorText].
 * @param errorText Optional error message shown beneath the field.
 * @param placeholder Optional placeholder shown when empty.
 * @param leadingIcon Optional leading icon composable.
 * @param trailingIcon Optional trailing icon composable.
 * @param keyboardOptions Keyboard configuration.
 * @param visualTransformation Visual transformation (e.g. password mask).
 */
@Composable
fun ForgeCircleTextField(
    value: String,
    onValueChange: (String) -> Unit,
    label: String,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    singleLine: Boolean = true,
    isError: Boolean = false,
    errorText: String? = null,
    placeholder: String? = null,
    leadingIcon: @Composable (() -> Unit)? = null,
    trailingIcon: @Composable (() -> Unit)? = null,
    keyboardOptions: KeyboardOptions = KeyboardOptions.Default,
    visualTransformation: VisualTransformation = VisualTransformation.None,
) {
    val colors = ForgeCircleTheme.colors
    val fieldColors: TextFieldColors = remember(colors) {
        TextFieldDefaults.colors(
            focusedContainerColor = colors.surface,
            unfocusedContainerColor = colors.surface,
            disabledContainerColor = colors.surfaceAlt,
            errorContainerColor = colors.dangerLight,
            focusedIndicatorColor = colors.primary,
            unfocusedIndicatorColor = colors.border,
            disabledIndicatorColor = colors.borderStrong,
            errorIndicatorColor = colors.danger,
            focusedLabelColor = colors.primary,
            unfocusedLabelColor = colors.textLight,
            disabledLabelColor = colors.textMuted,
            errorLabelColor = colors.danger,
            focusedPlaceholderColor = colors.textMuted,
            unfocusedPlaceholderColor = colors.textMuted,
            cursorColor = colors.primary,
        )
    }

    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        label = { Text(label) },
        modifier = modifier.fillMaxWidth(),
        enabled = enabled,
        singleLine = singleLine,
        isError = isError,
        supportingText = if (errorText != null) {
            { Text(errorText, fontWeight = FontWeight.Normal) }
        } else null,
        placeholder = if (placeholder != null) { { Text(placeholder) } } else null,
        leadingIcon = leadingIcon,
        trailingIcon = trailingIcon,
        keyboardOptions = keyboardOptions,
        visualTransformation = visualTransformation,
        colors = fieldColors,
    )
}
