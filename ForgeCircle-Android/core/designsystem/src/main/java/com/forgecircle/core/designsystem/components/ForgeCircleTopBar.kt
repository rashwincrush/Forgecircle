package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.forgecircle.core.designsystem.theme.ForgeCircleLayout
import com.forgecircle.core.designsystem.theme.ForgeCircleSpacing
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * ForgeCircle top app bar.
 *
 * Renders a fixed-height header with a title, the authenticated user's avatar,
 * a notifications bell (with optional unread badge), and a role badge. Mirrors
 * the web header layout.
 *
 * @param title Header title.
 * @param user Current user (for avatar + role badge).
 * @param notificationCount Unread notification count for the bell badge.
 * @param onNotificationsClick Callback for the notifications bell.
 * @param onAvatarClick Callback for the avatar.
 * @param modifier Modifier.
 * @param actions Optional trailing actions slot rendered before the avatar.
 */
@Composable
fun ForgeCircleTopBar(
    title: String,
    user: ForgeCircleUser?,
    notificationCount: Int = 0,
    onNotificationsClick: () -> Unit = {},
    onAvatarClick: () -> Unit = {},
    modifier: Modifier = Modifier,
    actions: @Composable () -> Unit = {},
) {
    val colors = ForgeCircleTheme.colors
    Surface(
        modifier = modifier.fillMaxWidth().height(ForgeCircleLayout.headerHeight),
        color = colors.surface,
        contentColor = colors.textBody,
        shadowElevation = 1.dp,
    ) {
        Row(
            modifier = Modifier
                .fillMaxHeight()
                .padding(horizontal = ForgeCircleSpacing.lg),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = title,
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.Bold,
                color = colors.textDark,
            )
            Spacer(Modifier.weight(1f))
            actions()
            if (user != null) {
                ForgeCircleStatusChip(
                    label = user.role.replaceFirstChar { it.uppercase() },
                    status = if (user.isAdmin) ForgeCircleChipStatus.INFO else ForgeCircleChipStatus.NEUTRAL,
                )
                Spacer(Modifier.width(ForgeCircleSpacing.md))
            }
            Box {
                IconButton(onClick = onNotificationsClick) {
                    Icon(
                        imageVector = Icons.Outlined.Notifications,
                        contentDescription = "Notifications",
                        tint = colors.textLight,
                    )
                }
                if (notificationCount > 0) {
                    ForgeCircleBadge(
                        count = notificationCount,
                        modifier = Modifier.align(Alignment.TopEnd).padding(4.dp),
                    )
                }
            }
            if (user != null) {
                Spacer(Modifier.width(ForgeCircleSpacing.sm))
                IconButton(onClick = onAvatarClick) {
                    ForgeCircleAvatar(
                        name = user.fullName,
                        avatarUrl = user.avatarUrl,
                        size = 36.dp,
                    )
                }
            }
        }
    }
}
