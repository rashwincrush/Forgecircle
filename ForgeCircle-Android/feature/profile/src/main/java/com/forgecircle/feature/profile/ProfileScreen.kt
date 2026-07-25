package com.forgecircle.feature.profile

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel

/**
 * Profile screen.
 *
 * Displays the current user's profile loaded from [ProfileRepository].
 * Edit/avatar flows are wired through [ProfileViewModel] for Phase 3.
 */
@Composable
fun ProfileScreen(
    viewModel: ProfileViewModel = hiltViewModel(),
) {
    val state by viewModel.uiState.collectAsState()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = if (state.isLoading || state.profile == null) Arrangement.Center else Arrangement.Top,
    ) {
        when {
            state.isLoading -> {
                Text(
                    text = "Loading profile...",
                    style = MaterialTheme.typography.bodyLarge,
                )
            }
            state.profile == null -> {
                Text(
                    text = state.error ?: "No profile found.",
                    style = MaterialTheme.typography.bodyMedium,
                )
            }
            else -> {
                val profile = state.profile!!
                Text(
                    text = profile.fullName ?: "Unnamed User",
                    style = MaterialTheme.typography.headlineMedium,
                )
                Text(
                    text = profile.email,
                    style = MaterialTheme.typography.bodyMedium,
                    modifier = Modifier.padding(top = 4.dp),
                )
                Text(
                    text = "Role: ${profile.role.replaceFirstChar { it.uppercase() }}",
                    style = MaterialTheme.typography.bodySmall,
                    modifier = Modifier.padding(top = 8.dp),
                )
                profile.headline?.takeIf { it.isNotBlank() }?.let { headline ->
                    Text(
                        text = headline,
                        style = MaterialTheme.typography.bodyLarge,
                        modifier = Modifier.padding(top = 16.dp),
                    )
                }
                profile.bio?.takeIf { it.isNotBlank() }?.let { bio ->
                    Text(
                        text = bio,
                        style = MaterialTheme.typography.bodyMedium,
                        modifier = Modifier.padding(top = 8.dp),
                    )
                }
                if (profile.currentCompany?.isNotBlank() == true || profile.currentJobTitle?.isNotBlank() == true) {
                    Text(
                        text = listOfNotNull(profile.currentJobTitle, profile.currentCompany)
                            .joinToString(" at "),
                        style = MaterialTheme.typography.bodyMedium,
                        modifier = Modifier.padding(top = 16.dp),
                    )
                }
                profile.location?.takeIf { it.isNotBlank() }?.let { location ->
                    Text(
                        text = "Location: $location",
                        style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier.padding(top = 8.dp),
                    )
                }
                state.error?.let { error ->
                    Text(
                        text = error,
                        style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier.padding(top = 16.dp),
                    )
                }
            }
        }
    }
}
