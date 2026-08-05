package com.forgecircle.feature.jobs

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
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
import androidx.compose.ui.Alignment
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
fun JobDetailScreen(
    jobId: String,
    onBack: () -> Unit,
    viewModel: JobDetailViewModel = hiltViewModel(),
) {
    LaunchedEffect(jobId) { viewModel.loadJob(jobId) }
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()

    when {
        uiState.isLoading -> ForgeCircleLoadingIndicator(label = "Loading job…")

        uiState.error != null -> ForgeCircleErrorView(
            message = uiState.error!!,
            onRetry = { viewModel.loadJob(jobId) },
        )

        uiState.job != null -> {
            val job = uiState.job!!
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
            ) {
                Text(
                    text = job.title,
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.Bold,
                )
                Spacer(Modifier.height(8.dp))
                job.company?.let {
                    Text(
                        text = it,
                        style = MaterialTheme.typography.titleMedium,
                        color = MaterialTheme.colorScheme.primary,
                    )
                }
                Spacer(Modifier.height(12.dp))

                // Key details
                DetailRow("Location", job.location)
                DetailRow("Job Type", job.jobType?.replaceFirstChar { it.uppercase() })
                DetailRow("Experience", job.experienceLevel)
                if (job.salaryMin != null && job.salaryMax != null) {
                    DetailRow(
                        "Salary",
                        "${job.salaryCurrency} ${job.salaryMin} – ${job.salaryMax}",
                    )
                }
                DetailRow("Deadline", job.applicationDeadline)

                if (job.skillsRequired.isNotEmpty()) {
                    Spacer(Modifier.height(12.dp))
                    Text(
                        text = "Skills Required",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.SemiBold,
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        text = job.skillsRequired.joinToString(", "),
                        style = MaterialTheme.typography.bodyMedium,
                    )
                }

                job.description?.let {
                    Spacer(Modifier.height(16.dp))
                    Text(
                        text = "Description",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.SemiBold,
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        text = it,
                        style = MaterialTheme.typography.bodyMedium,
                    )
                }

                job.requirements?.let {
                    Spacer(Modifier.height(16.dp))
                    Text(
                        text = "Requirements",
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

                // Apply button
                if (uiState.hasApplied) {
                    Text(
                        text = "✓ You have applied for this job",
                        style = MaterialTheme.typography.bodyLarge,
                        color = MaterialTheme.colorScheme.primary,
                    )
                } else {
                    ForgeCircleButton(
                        label = if (uiState.isApplying) "Applying…" else "Apply Now",
                        onClick = { viewModel.applyForJob() },
                        fullWidth = true,
                        enabled = !uiState.isApplying,
                    )
                    uiState.applyError?.let { err ->
                        Spacer(Modifier.height(8.dp))
                        Text(
                            text = err,
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.error,
                        )
                    }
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
