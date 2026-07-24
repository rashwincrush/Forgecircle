package com.forgecircle.feature.dashboard

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.forgecircle.core.auth.AppRole

/**
 * Dashboard entry point for authenticated users.
 *
 * Phase 2: read-only shell that greets the user and displays their role.
 * Future iterations will fetch real dashboard summaries (jobs, events,
 * directory counts, unread messages, etc.) from the core repositories.
 */
@Composable
fun DashboardScreen(
    userId: String,
    role: AppRole,
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(12.dp, Alignment.CenterVertically),
    ) {
        Text(
            text = "Dashboard",
            style = MaterialTheme.typography.headlineMedium,
        )
        Text(
            text = "Role: ${role.label}",
            style = MaterialTheme.typography.bodyLarge,
        )
        Text(
            text = "User ID: $userId",
            style = MaterialTheme.typography.bodySmall,
        )
        Spacer(Modifier.height(24.dp))
        Text(
            text = "This is the Phase 2 read-only dashboard placeholder. " +
                "Module-specific cards, counts, and quick actions will be added here.",
            style = MaterialTheme.typography.bodyMedium,
        )
    }
}
