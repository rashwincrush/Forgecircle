package com.forgecircle.feature.directory

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilterChip
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.forgecircle.core.domain.model.Connection
import com.forgecircle.core.domain.model.Profile

/**
 * Directory screen for searching and browsing alumni/profiles.
 *
 * Displays a search field, filter chips, and a paginated list of [Profile] results
 * from [DirectoryViewModel]. Each card now shows the current connection state and,
 * for mentors, a mentorship request CTA.
 */
@Composable
fun DirectoryScreen(
    viewModel: DirectoryViewModel = hiltViewModel(),
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    val connections by viewModel.connections.collectAsStateWithLifecycle()
    val currentUserId = viewModel.currentUserId

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        OutlinedTextField(
            value = uiState.query,
            onValueChange = viewModel::onQueryChange,
            label = { Text("Search alumni") },
            modifier = Modifier.fillMaxWidth(),
            singleLine = true,
        )

        FilterBar(
            activeFilters = uiState.activeFilters,
            onSetFilter = viewModel::setFilter,
            onClearFilter = viewModel::clearFilter,
        )

        when {
            uiState.isLoading -> {
                CircularProgressIndicator(
                    modifier = Modifier.align(Alignment.CenterHorizontally),
                )
            }
            uiState.error != null -> {
                Text(
                    text = uiState.error.orEmpty(),
                    color = MaterialTheme.colorScheme.error,
                    modifier = Modifier.align(Alignment.CenterHorizontally),
                )
            }
        }

        LazyColumn(
            modifier = Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(8.dp),
            contentPadding = PaddingValues(vertical = 8.dp),
        ) {
            items(uiState.profiles, key = { it.id }) { profile ->
                val connection = connections.find { it.requesterId == profile.id || it.recipientId == profile.id }
                ProfileCard(
                    profile = profile,
                    currentUserId = currentUserId,
                    connection = connection,
                    onConnect = { viewModel.sendConnection(profile.id) },
                    onAccept = { connection?.id?.let(viewModel::acceptConnection) },
                    onRequestMentorship = { viewModel.requestMentorship(profile.id, "", "") },
                )
            }
        }
    }
}

private data class FilterOption(val key: String, val label: String, val value: String)

private val FILTER_OPTIONS = listOf(
    FilterOption("isMentor", "Mentors only", "true"),
    FilterOption("graduationYear", "Class of 2018", "2018"),
    FilterOption("department", "Computer Science", "Computer Science"),
    FilterOption("location", "Bengaluru", "Bengaluru"),
)

@Composable
private fun FilterBar(
    activeFilters: Map<String, String>,
    onSetFilter: (String, String) -> Unit,
    onClearFilter: (String) -> Unit,
) {
    LazyRow(
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        contentPadding = PaddingValues(horizontal = 0.dp),
    ) {
        items(FILTER_OPTIONS) { option ->
            val isActive = activeFilters.containsKey(option.key)
            FilterChip(
                selected = isActive,
                onClick = {
                    if (isActive) {
                        onClearFilter(option.key)
                    } else {
                        onSetFilter(option.key, option.value)
                    }
                },
                label = { Text(option.label) },
            )
        }
    }
}

@Composable
private fun ProfileCard(
    profile: Profile,
    currentUserId: String?,
    connection: Connection?,
    onConnect: () -> Unit,
    onAccept: () -> Unit,
    onRequestMentorship: () -> Unit,
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp),
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(
                text = profile.fullName ?: "Unnamed",
                style = MaterialTheme.typography.titleMedium,
            )
            if (!profile.headline.isNullOrBlank()) {
                Text(
                    text = profile.headline!!,
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            val roleLine = listOfNotNull(profile.currentJobTitle, profile.currentCompany)
                .joinToString(" at ")
            if (roleLine.isNotBlank()) {
                Text(
                    text = roleLine,
                    style = MaterialTheme.typography.bodySmall,
                )
            }
            if (!profile.location.isNullOrBlank()) {
                Text(
                    text = profile.location!!,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            if (profile.isMentor) {
                Text(
                    text = "Mentor" + (profile.mentorExpertiseAreas.takeIf { it.isNotEmpty() }
                        ?.let { " • ${it.joinToString(", ")}" } ?: ""),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.primary,
                )
            }

            Spacer(modifier = Modifier.height(8.dp))

            val connectionLabel = when (connection?.status?.lowercase()) {
                "accepted", "connected" -> "Connected"
                "pending" -> when {
                    connection.requesterId == currentUserId -> "Request sent"
                    connection.recipientId == currentUserId -> "Accept request"
                    else -> "Pending"
                }
                else -> null
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.End),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                if (!connectionLabel.isNullOrBlank()) {
                    Text(
                        text = connectionLabel,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.primary,
                    )
                }

                when (connection?.status?.lowercase()) {
                    null, "rejected", "blocked" -> {
                        Button(onClick = onConnect) {
                            Text("Connect")
                        }
                    }
                    "pending" -> {
                        if (connection.recipientId == currentUserId) {
                            Button(onClick = onAccept) {
                                Text("Accept")
                            }
                        } else {
                            OutlinedButton(onClick = { /* already pending */ }, enabled = false) {
                                Text("Pending")
                            }
                        }
                    }
                    else -> {
                        OutlinedButton(onClick = { /* already connected */ }, enabled = false) {
                            Text("Connected")
                        }
                    }
                }

                if (profile.isMentor) {
                    Spacer(modifier = Modifier.width(8.dp))
                    OutlinedButton(onClick = onRequestMentorship) {
                        Text("Mentorship")
                    }
                }
            }
        }
    }
}
