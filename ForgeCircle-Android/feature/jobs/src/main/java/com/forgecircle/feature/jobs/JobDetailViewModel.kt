package com.forgecircle.feature.jobs

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Job
import com.forgecircle.core.domain.repository.JobRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import timber.log.Timber
import javax.inject.Inject

data class JobDetailUiState(
    val job: Job? = null,
    val isLoading: Boolean = false,
    val error: String? = null,
    val hasApplied: Boolean = false,
    val isApplying: Boolean = false,
    val applyError: String? = null,
)

@HiltViewModel
class JobDetailViewModel @Inject constructor(
    private val jobRepository: JobRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(JobDetailUiState())
    val uiState: StateFlow<JobDetailUiState> = _uiState.asStateFlow()

    fun loadJob(jobId: String) {
        _uiState.update { it.copy(isLoading = true, error = null) }
        viewModelScope.launch {
            try {
                val job = jobRepository.getJob(jobId)
                _uiState.update {
                    it.copy(
                        job = job,
                        isLoading = false,
                        error = if (job == null) "Job not found" else null,
                    )
                }
            } catch (e: Exception) {
                Timber.w(e, "Failed to load job %s", jobId)
                _uiState.update { it.copy(isLoading = false, error = e.message ?: "Failed to load job") }
            }
        }
    }

    fun applyForJob(coverLetter: String? = null) {
        val jobId = _uiState.value.job?.id ?: return
        _uiState.update { it.copy(isApplying = true, applyError = null) }
        viewModelScope.launch {
            try {
                val application = jobRepository.applyForJob(jobId, coverLetter)
                _uiState.update {
                    it.copy(
                        isApplying = false,
                        hasApplied = application != null,
                        applyError = if (application == null) "Failed to apply" else null,
                    )
                }
            } catch (e: Exception) {
                Timber.w(e, "Failed to apply for job %s", jobId)
                _uiState.update { it.copy(isApplying = false, applyError = e.message ?: "Failed to apply") }
            }
        }
    }
}
