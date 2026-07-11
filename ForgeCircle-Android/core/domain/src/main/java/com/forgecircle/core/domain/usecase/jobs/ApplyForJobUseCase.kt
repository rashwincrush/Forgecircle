package com.forgecircle.core.domain.usecase.jobs

import com.forgecircle.core.domain.model.JobApplication
import com.forgecircle.core.domain.repository.JobRepository

/**
 * Use case for applying to a job.
 */
class ApplyForJobUseCase(
    private val jobRepository: JobRepository,
) {
    suspend operator fun invoke(
        jobId: String,
        coverLetter: String? = null,
        resumeUrl: String? = null,
    ): JobApplication? = jobRepository.applyForJob(jobId, coverLetter, resumeUrl)
}
