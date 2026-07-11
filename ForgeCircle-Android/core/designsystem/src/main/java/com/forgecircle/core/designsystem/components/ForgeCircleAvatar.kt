package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import coil3.compose.AsyncImage
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * ForgeCircle circular avatar with Coil image loading and initials fallback.
 *
 * When [avatarUrl] is non-blank, the image is loaded via Coil. Otherwise the
 * avatar renders the [name]'s initials over a brand-tinted background.
 *
 * @param name Display name used to derive fallback initials.
 * @param avatarUrl Optional avatar image URL.
 * @param modifier Modifier.
 * @param size Avatar diameter. Defaults to 40.dp.
 * @param contentDescription Accessibility description. Defaults to the name.
 */
@Composable
fun ForgeCircleAvatar(
    name: String,
    avatarUrl: String?,
    modifier: Modifier = Modifier,
    size: Dp = 40.dp,
    contentDescription: String? = name,
) {
    val colors = ForgeCircleTheme.colors
    val initials = remember(name) { deriveInitials(name) }
    val bgColor = remember(name) { avatarColorFor(name, colors.primary) }

    Box(
        modifier = modifier
            .size(size)
            .clip(CircleShape)
            .background(bgColor),
        contentAlignment = Alignment.Center,
    ) {
        if (!avatarUrl.isNullOrBlank()) {
            AsyncImage(
                model = avatarUrl,
                contentDescription = contentDescription,
                contentScale = ContentScale.Crop,
                modifier = Modifier.size(size).clip(CircleShape),
            )
        } else {
            Text(
                text = initials,
                color = colors.white,
                fontWeight = FontWeight.SemiBold,
                style = MaterialTheme.typography.labelLarge,
            )
        }
    }
}

/** Derives up to two uppercase initials from a full name. */
private fun deriveInitials(name: String): String {
    val trimmed = name.trim()
    if (trimmed.isEmpty()) return "?"
    val parts = trimmed.split(' ').filter { it.isNotEmpty() }
    if (parts.size == 1) return parts[0].take(2).uppercase()
    return (parts.first().first().toString() + parts.last().first().toString()).uppercase()
}

/** Picks a deterministic avatar background color from the name, anchored on the brand primary. */
private fun avatarColorFor(name: String, primary: Color): Color {
    val palette = listOf(
        primary,
        Color(0xFF2D3768),
        Color(0xFF0891B2),
        Color(0xFF16A34A),
        Color(0xFFD97706),
        Color(0xFF6B7280),
    )
    val hash = name.fold(0) { acc, c -> acc * 31 + c.code }
    return palette[((hash % palette.size) + palette.size) % palette.size]
}
