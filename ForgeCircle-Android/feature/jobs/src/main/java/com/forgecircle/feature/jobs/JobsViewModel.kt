package com.forgecircle.feature.jobs

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Job
import com.forgecircle.core.domain.model.JobApplication
import com.forgecircle.core.domain.repository.JobRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import javax.inject.Inject

/**
 * UI state for the jobs screen.
 */
data class JobsUiState(
    val query: String = "",
    val jobs: List<Job> = emptyList(),
    val isLoading: Boolean = false,
    val error: String? = null,
    val activeFilters: Map<String, String> = emptyMap(),
)

/**
 * ViewModel for the jobs feature.
 *
 * Exposes job listings, search, and apply actions from [JobRepository].
 */
@HiltViewModel
class JobsViewModel @Inject constructor(
    private val jobRepository: JobRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(JobsUiState())
    val uiState: StateFlow<JobsUiState> = _uiState.asStateFlow()

    val applications: StateFlow<List<JobApplication>> =
        jobRepository
            .getMyApplications()
            .stateIn(
                scope = viewModelScope,
                started = SharingStarted.WhileSubscribed(5000),
                initialValue = emptyList(),
            )

    init {
        loadJobs()
    }

    fun onQueryChange(query: String) {
        _uiState.update { it.copy(query = query) }
        loadJobs()
    }

    fun setFilter(key: String, value: String) {
        _uiState.update { it.copy(activeFilters = it.activeFilters + (key to value)) }
        loadJobs()
    }

    fun clearFilter(key: String) {
        _uiState.update { it.copy(activeFilters = it.activeFilters - key) }
        loadJobs()
    }

    fun applyForJob(jobId: String, coverLetter: String? = null, resumeUrl: String? = null) {
        viewModelScope.launch {
            jobRepository.applyForJob(jobId, coverLetter, resumeUrl)
        }
    }

    fun dismissError() {
        _uiState.update { it.copy(error = null) }
    }

    private fun loadJobs() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true, error = null) }
            val state = _uiState.value
            val result = jobRepository.getJobs(
                query = state.query,
                filters = state.activeFilters,
                offset = 0,
                limit = 50,
            )
            _uiState.update {
                it.copy(
                    jobs = result.items,
                    isLoading = false,
                    error = if (result.items.isEmpty() && state.query.isNotBlank()) {
                        "No jobs found"
                    } else {
                        null
                    },
                )
            }
        }
    }
}
