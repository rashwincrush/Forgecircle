package com.forgecircle.feature.events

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
fun EventDetailScreen(
    eventId: String,
    onBack: () -> Unit,
    viewModel: EventDetailViewModel = hiltViewModel(),
) {
    LaunchedEffect(eventId) { viewModel.loadEvent(eventId) }
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()

    when {
        uiState.isLoading -> ForgeCircleLoadingIndicator(label = "Loading event…")

        uiState.error != null -> ForgeCircleErrorView(
            message = uiState.error!!,
            onRetry = { viewModel.loadEvent(eventId) },
        )

        uiState.event != null -> {
            val event = uiState.event!!
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
            ) {
                Text(
                    text = event.title,
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.Bold,
                )
                Spacer(Modifier.height(8.dp))

                event.eventDate?.let { date ->
                    DetailRow("Start", formatEventDate(date))
                }
                event.endDate?.let { date ->
                    DetailRow("End", formatEventDate(date))
                }
                DetailRow("Location", event.location)
                DetailRow("Virtual", if (event.isVirtual) "Yes" else "No")

                if (event.isVirtual && event.meetingUrl != null) {
                    Spacer(Modifier.height(12.dp))
                    ForgeCircleButton(
                        label = "Join Virtual Event",
                        onClick = { /* TODO: open meetingUrl via intent */ },
                        variant = ForgeCircleButtonVariant.SECONDARY,
                        fullWidth = true,
                    )
                }

                if (event.capacity != null) {
                    DetailRow("Capacity", event.capacity.toString())
                }

                event.description?.let {
                    Spacer(Modifier.height(16.dp))
                    Text(
                        text = "About this event",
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

                // RSVP button
                ForgeCircleButton(
                    label = when {
                        uiState.isRsvping -> "Updating…"
                        uiState.hasRsvped -> "Cancel RSVP"
                        else -> "RSVP (Going)"
                    },
                    onClick = { viewModel.toggleRsvp() },
                    variant = if (uiState.hasRsvped) ForgeCircleButtonVariant.OUTLINED else ForgeCircleButtonVariant.PRIMARY,
                    fullWidth = true,
                    enabled = !uiState.isRsvping,
                )
                uiState.rsvpError?.let { err ->
                    Spacer(Modifier.height(8.dp))
                    Text(
                        text = err,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.error,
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

private fun formatEventDate(isoString: String): String {
    return try {
        val instant = java.time.Instant.parse(isoString)
        val formatter = java.time.format.DateTimeFormatter
            .ofPattern("MMM d, yyyy 'at' h:mm a")
            .withZone(java.time.ZoneId.systemDefault())
        formatter.format(instant)
    } catch (_: Exception) {
        isoString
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
