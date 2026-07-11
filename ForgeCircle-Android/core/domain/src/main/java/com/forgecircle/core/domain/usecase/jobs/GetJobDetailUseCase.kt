package com.forgecircle.core.domain.usecase.jobs

import com.forgecircle.core.domain.model.Job
import com.forgecircle.core.domain.repository.JobRepository

/**
 * Use case for fetching a single job by ID.
 */
class GetJobDetailUseCase(
    private val jobRepository: JobRepository,
) {
    suspend operator fun invoke(id: String): Job? = jobRepository.getJob(id)
}
