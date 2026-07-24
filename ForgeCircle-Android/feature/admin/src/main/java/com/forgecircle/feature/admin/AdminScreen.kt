package com.forgecircle.feature.admin

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.forgecircle.core.domain.model.Profile

@Composable
fun AdminScreen(
    viewModel: AdminViewModel = hiltViewModel(),
) {
    val worklist by viewModel.worklist.collectAsStateWithLifecycle()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text(
            text = "Admin Worklist",
            style = MaterialTheme.typography.headlineMedium,
        )

        Text(
            text = "Pending approvals: ${worklist.size}",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )

        LazyColumn(
            modifier = Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(8.dp),
            contentPadding = PaddingValues(vertical = 8.dp),
        ) {
            items(worklist, key = { it.id }) { profile ->
                AdminUserCard(
                    profile = profile,
                    onApprove = { viewModel.approveUser(profile.id) },
                    onReject = { viewModel.rejectUser(profile.id) },
                    onBlock = { viewModel.blockUser(profile.id) },
                )
            }
        }
    }
}

@Composable
private fun AdminUserCard(
    profile: Profile,
    onApprove: () -> Unit,
    onReject: () -> Unit,
    onBlock: () -> Unit,
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(
                text = profile.fullName ?: "Unknown",
                style = MaterialTheme.typography.titleMedium,
            )
            Text(
                text = profile.email ?: "",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Button(onClick = onApprove) { Text("Approve") }
                Button(onClick = onReject) { Text("Reject") }
                Button(onClick = onBlock) { Text("Block") }
            }
        }
    }
}
