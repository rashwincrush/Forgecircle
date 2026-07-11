package com.forgecircle.core.domain.usecase.jobs

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Job
import com.forgecircle.core.domain.repository.JobRepository

/**
 * Use case for fetching a paginated list of jobs.
 */
class GetJobsUseCase(
    private val jobRepository: JobRepository,
) {
    suspend operator fun invoke(
        query: String? = null,
        filters: Map<String, String> = emptyMap(),
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<Job> = jobRepository.getJobs(query, filters, offset, limit)
}
