package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.Job
import com.forgecircle.core.domain.model.JobApplication
import com.forgecircle.core.domain.model.PaginatedResult
import kotlinx.coroutines.flow.Flow

/**
 * Repository for job postings and applications.
 */
interface JobRepository {

    /**
     * Get a paginated list of active jobs.
     * @param query Optional search term.
     * @param filters Optional filter map (e.g. `jobType`, `location`).
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun getJobs(
        query: String? = null,
        filters: Map<String, String> = emptyMap(),
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<Job>

    /** Get a reactive stream of jobs (for real-time updates). */
    fun getJobsStream(): Flow<List<Job>>

    /** Fetch a single job by ID. */
    suspend fun getJob(id: String): Job?

    /**
     * Create a new job posting (employer/admin only).
     * @return The created [Job], or `null` on failure.
     */
    suspend fun createJob(job: Job): Job?

    /**
     * Update an existing job posting.
     * @return The updated [Job], or `null` on failure.
     */
    suspend fun updateJob(id: String, updates: Map<String, Any?>): Job?

    /**
     * Delete (deactivate) a job posting.
     * @return `true` on success.
     */
    suspend fun deleteJob(id: String): Boolean

    /**
     * Apply for a job.
     * @return The created [JobApplication], or `null` on failure.
     */
    suspend fun applyForJob(
        jobId: String,
        coverLetter: String? = null,
        resumeUrl: String? = null,
    ): JobApplication?

    /**
     * Get the current user's job applications as a reactive stream.
     */
    fun getMyApplications(): Flow<List<JobApplication>>

    /**
     * Get all applications for a specific job (employer/admin only).
     */
    suspend fun getJobApplications(jobId: String): List<JobApplication>
}
