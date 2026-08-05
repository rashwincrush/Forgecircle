package com.forgecircle.feature.directory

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
fun ProfileDetailScreen(
    userId: String,
    onBack: () -> Unit,
    viewModel: ProfileDetailViewModel = hiltViewModel(),
) {
    LaunchedEffect(userId) { viewModel.loadProfile(userId) }
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()

    when {
        uiState.isLoading -> ForgeCircleLoadingIndicator(label = "Loading profile…")

        uiState.error != null -> ForgeCircleErrorView(
            message = uiState.error!!,
            onRetry = { viewModel.loadProfile(userId) },
        )

        uiState.profile != null -> {
            val profile = uiState.profile!!
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
            ) {
                Text(
                    text = profile.fullName ?: "${profile.firstName ?: ""} ${profile.lastName ?: ""}".trim(),
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.Bold,
                )
                profile.headline?.let {
                    Spacer(Modifier.height(4.dp))
                    Text(
                        text = it,
                        style = MaterialTheme.typography.titleMedium,
                        color = MaterialTheme.colorScheme.primary,
                    )
                }
                Spacer(Modifier.height(12.dp))

                DetailRow("Role", profile.role.replaceFirstChar { it.uppercase() })
                DetailRow("Email", profile.email)
                DetailRow("Location", profile.location)
                DetailRow("Department", profile.department)
                DetailRow("Degree", profile.degreeProgram)
                profile.graduationYear?.let { DetailRow("Graduation Year", it.toString()) }
                profile.expectedGraduationYear?.let { DetailRow("Expected Graduation", it.toString()) }
                DetailRow("Current Company", profile.currentCompany)
                DetailRow("Current Title", profile.currentJobTitle)
                DetailRow("Phone", profile.phone)
                profile.isMentor.let { if (it) DetailRow("Mentor", "Yes") }

                if (profile.mentorExpertiseAreas.isNotEmpty()) {
                    Spacer(Modifier.height(12.dp))
                    Text(
                        text = "Mentorship Expertise",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.SemiBold,
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        text = profile.mentorExpertiseAreas.joinToString(", "),
                        style = MaterialTheme.typography.bodyMedium,
                    )
                }

                profile.bio?.let {
                    Spacer(Modifier.height(16.dp))
                    Text(
                        text = "About",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.SemiBold,
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        text = it,
                        style = MaterialTheme.typography.bodyMedium,
                    )
                }

                // Social links
                val hasLinks = listOfNotNull(profile.linkedinUrl, profile.githubUrl, profile.twitterUrl, profile.websiteUrl).isNotEmpty()
                if (hasLinks) {
                    Spacer(Modifier.height(16.dp))
                    Text(
                        text = "Links",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.SemiBold,
                    )
                    Spacer(Modifier.height(4.dp))
                    profile.linkedinUrl?.let { LinkRow("LinkedIn", it) }
                    profile.githubUrl?.let { LinkRow("GitHub", it) }
                    profile.twitterUrl?.let { LinkRow("Twitter", it) }
                    profile.websiteUrl?.let { LinkRow("Website", it) }
                }

                Spacer(Modifier.height(24.dp))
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

@Composable
private fun LinkRow(label: String, url: String) {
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
            text = url,
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.primary,
            fontWeight = FontWeight.Medium,
        )
    }
}
