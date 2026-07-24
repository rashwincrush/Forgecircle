package com.forgecircle.feature.mentorship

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
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.forgecircle.core.domain.model.Profile

@Composable
fun MentorshipScreen(
    viewModel: MentorshipViewModel = hiltViewModel(),
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    val requestsToMe by viewModel.requestsToMe.collectAsStateWithLifecycle()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text(
            text = "Mentorship",
            style = MaterialTheme.typography.headlineMedium,
        )

        if (uiState.isLoading) {
            CircularProgressIndicator(
                modifier = Modifier.align(Alignment.CenterHorizontally),
            )
        }
        uiState.error?.let {
            Text(
                text = it,
                color = MaterialTheme.colorScheme.error,
                modifier = Modifier.align(Alignment.CenterHorizontally),
            )
        }

        if (requestsToMe.isNotEmpty()) {
            Text(
                text = "Requests for you (${requestsToMe.size})",
                style = MaterialTheme.typography.titleMedium,
            )
            requestsToMe.forEach { request ->
                Card(modifier = Modifier.fillMaxWidth()) {
                    Column(modifier = Modifier.padding(16.dp)) {
                        Text(
                            text = request.message ?: "No message",
                            style = MaterialTheme.typography.bodyMedium,
                        )
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            Button(onClick = { viewModel.acceptRequest(request.id) }) {
                                Text("Accept")
                            }
                            Button(onClick = { viewModel.rejectRequest(request.id) }) {
                                Text("Reject")
                            }
                        }
                    }
                }
            }
        }

        Text(
            text = "Find a mentor",
            style = MaterialTheme.typography.titleMedium,
        )

        LazyColumn(
            modifier = Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(8.dp),
            contentPadding = PaddingValues(vertical = 8.dp),
        ) {
            items(uiState.mentors, key = { it.id }) { mentor ->
                MentorCard(
                    mentor = mentor,
                    requestMessage = uiState.requestMessage,
                    onMessageChange = viewModel::updateRequestMessage,
                    onSendRequest = { viewModel.sendRequest(mentor.id) },
                )
            }
        }
    }
}

@Composable
private fun MentorCard(
    mentor: Profile,
    requestMessage: String,
    onMessageChange: (String) -> Unit,
    onSendRequest: () -> Unit,
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(
                text = mentor.fullName ?: "Unknown",
                style = MaterialTheme.typography.titleMedium,
            )
            mentor.headline?.let {
                Text(
                    text = it,
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            OutlinedTextField(
                value = requestMessage,
                onValueChange = onMessageChange,
                modifier = Modifier.fillMaxWidth(),
                placeholder = { Text("Write a message...") },
            )
            Button(onClick = onSendRequest) {
                Text("Request mentorship")
            }
        }
    }
}
