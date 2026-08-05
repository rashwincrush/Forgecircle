package com.forgecircle.feature.groups

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.forgecircle.core.designsystem.components.ForgeCircleButton
import com.forgecircle.core.designsystem.components.ForgeCircleButtonVariant
import com.forgecircle.core.designsystem.components.ForgeCircleErrorView
import com.forgecircle.core.designsystem.components.ForgeCircleLoadingIndicator

@Composable
fun GroupDetailScreen(
    groupId: String,
    onBack: () -> Unit,
    viewModel: GroupDetailViewModel = hiltViewModel(),
) {
    LaunchedEffect(groupId) { viewModel.loadGroup(groupId) }
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()

    when {
        uiState.isLoading -> ForgeCircleLoadingIndicator(label = "Loading group…")

        uiState.error != null -> ForgeCircleErrorView(
            message = uiState.error!!,
            onRetry = { viewModel.loadGroup(groupId) },
        )

        uiState.group != null -> {
            val group = uiState.group!!
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
            ) {
                Text(
                    text = group.name,
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.Bold,
                )
                Spacer(Modifier.height(8.dp))

                DetailRow("Members", group.memberCount.toString())
                DetailRow("Privacy", if (group.isPrivate) "Private" else "Public")
                DetailRow("Your Role", group.memberRole?.replaceFirstChar { it.uppercase() })

                if (group.tags.isNotEmpty()) {
                    Spacer(Modifier.height(12.dp))
                    Text(
                        text = "Tags",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.SemiBold,
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        text = group.tags.joinToString(", "),
                        style = MaterialTheme.typography.bodyMedium,
                    )
                }

                group.description?.let {
                    Spacer(Modifier.height(16.dp))
                    Text(
                        text = "About this group",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.SemiBold,
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        text = it,
                        style = MaterialTheme.typography.bodyMedium,
                    )
                }

                Spacer(Modifier.height(24.dp))

                // Join/Leave button
                if (!uiState.hasJoined) {
                    ForgeCircleButton(
                        label = if (uiState.isJoining) "Joining…" else "Join Group",
                        onClick = { viewModel.joinGroup() },
                        fullWidth = true,
                        enabled = !uiState.isJoining,
                    )
                    uiState.joinError?.let { err ->
                        Spacer(Modifier.height(8.dp))
                        Text(
                            text = err,
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.error,
                        )
                    }
                } else {
                    Text(
                        text = "✓ You are a member of this group",
                        style = MaterialTheme.typography.bodyLarge,
                        color = MaterialTheme.colorScheme.primary,
                    )
                }

                Spacer(Modifier.height(16.dp))
                ForgeCircleButton(
                    label = "Back",
                    onClick = onBack,
                    variant = ForgeCircleButtonVariant.TEXT,
                )
            }
        }
    }
}

@Composable
private fun DetailRow(label: String, value: String?) {
    if (value.isNullOrBlank()) return
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 4.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        Text(
            text = label,
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        Text(
            text = value,
            style = MaterialTheme.typography.bodyMedium,
            fontWeight = FontWeight.Medium,
        )
    }
}
