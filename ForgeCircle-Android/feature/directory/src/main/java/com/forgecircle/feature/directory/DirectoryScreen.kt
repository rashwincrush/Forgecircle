package com.forgecircle.feature.directory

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
 * Directory read-only screen.
 *
 * Phase 2: placeholder. Future implementation will wire [DirectoryRepository]
 * to search, filter, and display alumni/profiles.
 */
@Composable
fun DirectoryScreen() {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text(
            text = "Directory",
            style = MaterialTheme.typography.headlineMedium,
        )
        Text(
            text = "Phase 2 read-only directory list will be rendered here.",
            style = MaterialTheme.typography.bodyMedium,
        )
    }
}
