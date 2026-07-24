package com.forgecircle.feature.jobs

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

/**
 * Jobs read-only screen.
 *
 * Phase 2: placeholder. Future implementation will wire [JobRepository]
 * to list, search, and filter job postings.
 */
@Composable
fun JobsScreen() {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text(
            text = "Jobs",
            style = MaterialTheme.typography.headlineMedium,
        )
        Text(
            text = "Phase 2 read-only job listings will be rendered here.",
            style = MaterialTheme.typography.bodyMedium,
        )
    }
}
