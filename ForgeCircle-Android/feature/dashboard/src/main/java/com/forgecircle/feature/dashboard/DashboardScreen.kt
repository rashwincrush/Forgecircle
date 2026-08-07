package com.forgecircle.feature.dashboard

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Message
import androidx.compose.material.icons.filled.Apps
import androidx.compose.material.icons.filled.Business
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.Dashboard
import androidx.compose.material.icons.filled.Handshake
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.People
import androidx.compose.material.icons.filled.School
import androidx.compose.material.icons.filled.Shield
import androidx.compose.material.icons.filled.VolunteerActivism
import androidx.compose.material.icons.filled.Work
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.forgecircle.core.auth.AppRole
import com.forgecircle.core.designsystem.components.ForgeCircleCard
import com.forgecircle.core.designsystem.theme.ForgeCircleSpacing
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * Maps an icon string key to a Material [ImageVector].
 */
private fun iconFor(key: String): ImageVector = when (key) {
    "work" -> Icons.Filled.Work
    "event" -> Icons.Filled.CalendarMonth
    "message" -> Icons.AutoMirrored.Filled.Message
    "people" -> Icons.Filled.People
    "business" -> Icons.Filled.Business
    "school" -> Icons.Filled.School
    "handshake" -> Icons.Filled.Handshake
    "volunteer" -> Icons.Filled.VolunteerActivism
    "apps" -> Icons.Filled.Apps
    "dashboard" -> Icons.Filled.Dashboard
    "shield" -> Icons.Filled.Shield
    "notification" -> Icons.Filled.Notifications
    else -> Icons.Filled.Dashboard
}

/**
 * Maps a tint string key to a ForgeCircle brand color.
 */
@Composable
private fun tintFor(key: String): Color {
    val c = ForgeCircleTheme.colors
    return when (key) {
        "primary" -> c.primary
        "success" -> c.success
        "warning" -> c.warning
        "danger" -> c.danger
        "info" -> c.info
        else -> c.primary
    }
}

/**
 * Dashboard entry point for authenticated users.
 *
 * Shows role-aware stat cards and quick actions. Uses [DashboardViewModel]
 * for data — fetches real counts from core repositories via Supabase,
 * falling back to placeholder values ("—") if a repository call fails.
 *
 * @param userId   The authenticated user's ID.
 * @param role     The authenticated user's role.
 * @param displayName  Optional display name for the welcome message.
 * @param onNavigate  Callback to navigate to a route when a card/action is tapped.
 */
@Composable
fun DashboardScreen(
    userId: String,
    role: AppRole,
    displayName: String = role.label,
    onNavigate: (String) -> Unit = {},
    viewModel: DashboardViewModel = hiltViewModel(),
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()

    LaunchedEffect(role, userId) {
        viewModel.loadForRole(role, displayName)
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(horizontal = ForgeCircleSpacing.lg)
            .verticalScroll(rememberScrollState()),
    ) {
        Spacer(Modifier.height(ForgeCircleSpacing.lg))

        // Welcome header
        Text(
            text = uiState.welcomeMessage,
            style = MaterialTheme.typography.headlineSmall,
            fontWeight = FontWeight.Bold,
            color = ForgeCircleTheme.colors.textDark,
        )
        Text(
            text = "Here's what's happening today.",
            style = MaterialTheme.typography.bodyMedium,
            color = ForgeCircleTheme.colors.textLight,
        )

        Spacer(Modifier.height(ForgeCircleSpacing.xl))

        // Stat cards — 2 per row
        val stats = uiState.stats
        val rows = stats.chunked(2)
        rows.forEach { rowStats ->
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(ForgeCircleSpacing.md),
            ) {
                rowStats.forEach { stat ->
                    StatCard(
                        stat = stat,
                        onClick = { stat.route?.let { onNavigate(it) } },
                        modifier = Modifier.weight(1f),
                    )
                }
                // Fill empty slot if odd number
                if (rowStats.size == 1) {
                    Spacer(Modifier.weight(1f))
                }
            }
            Spacer(Modifier.height(ForgeCircleSpacing.md))
        }

        // Quick actions
        if (uiState.quickActions.isNotEmpty()) {
            Spacer(Modifier.height(ForgeCircleSpacing.lg))
            Text(
                text = "Quick Actions",
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold,
                color = ForgeCircleTheme.colors.textDark,
            )
            Spacer(Modifier.height(ForgeCircleSpacing.sm))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(ForgeCircleSpacing.sm),
            ) {
                uiState.quickActions.forEach { action ->
                    QuickActionButton(
                        action = action,
                        onClick = { onNavigate(action.route) },
                        modifier = Modifier.weight(1f),
                    )
                }
            }
        }

        Spacer(Modifier.height(ForgeCircleSpacing.xxl))
    }
}

// ── Stat Card ─────────────────────────────────────────────────────

@Composable
private fun StatCard(
    stat: DashboardStat,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val tintColor = tintFor(stat.tint)
    ForgeCircleCard(
        content = {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(ForgeCircleSpacing.md),
            ) {
                Box(
                    modifier = Modifier.size(44.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        imageVector = iconFor(stat.icon),
                        contentDescription = null,
                        tint = tintColor,
                        modifier = Modifier.size(28.dp),
                    )
                }
                Column {
                    Text(
                        text = stat.value,
                        style = MaterialTheme.typography.titleLarge,
                        fontWeight = FontWeight.Bold,
                        color = ForgeCircleTheme.colors.textDark,
                    )
                    Text(
                        text = stat.label,
                        style = MaterialTheme.typography.bodySmall,
                        color = ForgeCircleTheme.colors.textLight,
                    )
                }
            }
        },
        modifier = modifier,
        onClick = onClick,
        contentPadding = ForgeCircleSpacing.lg,
    )
}

// ── Quick Action Button ───────────────────────────────────────────

@Composable
private fun QuickActionButton(
    action: DashboardQuickAction,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = ForgeCircleTheme.colors
    ForgeCircleCard(
        content = {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(ForgeCircleSpacing.xs),
            ) {
                Icon(
                    imageVector = iconFor(action.icon),
                    contentDescription = action.label,
                    tint = colors.primary,
                    modifier = Modifier.size(24.dp),
                )
                Text(
                    text = action.label,
                    style = MaterialTheme.typography.labelSmall,
                    color = colors.textBody,
                    maxLines = 1,
                )
            }
        },
        modifier = modifier,
        onClick = onClick,
        contentPadding = ForgeCircleSpacing.md,
    )
}
