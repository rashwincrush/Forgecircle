package com.forgecircle.core.domain.usecase.jobs

import com.forgecircle.core.domain.model.Job
import com.forgecircle.core.domain.repository.JobRepository

/**
 * Use case for creating a new job posting (employer/admin only).
 */
class PostJobUseCase(
    private val jobRepository: JobRepository,
) {
    suspend operator fun invoke(job: Job): Job? = jobRepository.createJob(job)
}
